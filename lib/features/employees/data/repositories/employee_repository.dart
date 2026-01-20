import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/organization_provider.dart';
import '../models/employee_model.dart';

final employeeRepositoryProvider = Provider<EmployeeRepository>((ref) {
  final orgId = ref.watch(currentOrgIdProvider);
  return EmployeeRepository(organizationId: orgId);
});

class EmployeeFilter {
  final String? departmentId;
  final String? positionId;
  final String? employmentStatus;
  final String? employmentType;
  final DateTime? hireDateFrom;
  final DateTime? hireDateTo;
  final String? search;

  EmployeeFilter({
    this.departmentId,
    this.positionId,
    this.employmentStatus,
    this.employmentType,
    this.hireDateFrom,
    this.hireDateTo,
    this.search,
  });
}

class EmployeeRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? organizationId;

  EmployeeRepository({this.organizationId});

  CollectionReference<Map<String, dynamic>> get _employees =>
      _firestore.collection('employees');
  CollectionReference<Map<String, dynamic>> get _departments =>
      _firestore.collection('departments');
  CollectionReference<Map<String, dynamic>> get _positions =>
      _firestore.collection('positions');

  // Helper to create organization for current user if they don't have one
  Future<String?> _createOrganizationForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    
    // Check if user already has an organization
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    if (userDoc.exists && userDoc.data()?['organizationId'] != null) {
      organizationId = userDoc.data()!['organizationId'];
      return organizationId;
    }
    
    // Check if user is member of any organization
    final orgQuery = await _firestore
        .collection('organizations')
        .where('memberIds', arrayContains: user.uid)
        .limit(1)
        .get();
    
    if (orgQuery.docs.isNotEmpty) {
      final orgId = orgQuery.docs.first.id;
      await _firestore.collection('users').doc(user.uid).update({
        'organizationId': orgId,
      });
      organizationId = orgId;
      return orgId;
    }
    
    // Create new organization
    final displayName = user.displayName ?? user.email?.split('@').first ?? 'User';
    final inviteCode = DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase().substring(0, 8);
    
    final orgRef = await _firestore.collection('organizations').add({
      'name': '$displayName Company',
      'ownerId': user.uid,
      'memberIds': [user.uid],
      'inviteCode': inviteCode,
      'createdAt': FieldValue.serverTimestamp(),
    });
    
    await _firestore.collection('users').doc(user.uid).update({
      'organizationId': orgRef.id,
      'orgRole': 'owner',
    });
    
    organizationId = orgRef.id;
    return orgRef.id;
  }

  Future<EmployeeListResponse> getEmployees({
    int page = 1,
    int perPage = 20,
    EmployeeFilter? filter,
  }) async {
    if (organizationId == null) {
      return EmployeeListResponse(items: [], total: 0, page: 1, perPage: perPage, pages: 1);
    }
    
    try {
      // Filter by organization
      final snapshot = await _employees
          .where('organizationId', isEqualTo: organizationId)
          .get();
      
      var items = await Future.wait(
        snapshot.docs.map((doc) => _docToEmployee(doc)).toList(),
      );

      // Apply filters in memory
      if (filter?.departmentId != null) {
        items = items.where((e) => e.department.id == filter!.departmentId).toList();
      }
      if (filter?.employmentStatus != null) {
        items = items.where((e) => e.employmentStatus.value == filter!.employmentStatus).toList();
      }
      if (filter?.employmentType != null) {
        items = items.where((e) => e.employmentType.value == filter!.employmentType).toList();
      }
      if (filter?.search != null && filter!.search!.isNotEmpty) {
        final searchLower = filter.search!.toLowerCase();
        items = items.where((e) => 
          e.fullName.toLowerCase().contains(searchLower) ||
          e.email.toLowerCase().contains(searchLower)
        ).toList();
      }

      // Sort by creation date
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));

      final total = items.length;
      
      // Pagination
      final startIndex = (page - 1) * perPage;
      final endIndex = startIndex + perPage;
      final paginatedItems = items.length > startIndex 
          ? items.sublist(startIndex, endIndex > items.length ? items.length : endIndex)
          : <EmployeeModel>[];

      return EmployeeListResponse(
        items: paginatedItems,
        total: total,
        page: page,
        perPage: perPage,
        pages: total > 0 ? (total / perPage).ceil() : 1,
      );
    } catch (e) {
      print('Error getting employees: $e');
      // Return empty list on error
      return EmployeeListResponse(
        items: [],
        total: 0,
        page: 1,
        perPage: perPage,
        pages: 1,
      );
    }
  }

  Future<EmployeeModel> _docToEmployee(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    final data = doc.data()!;
    
    // Get department
    DepartmentInfo? department;
    if (data['departmentId'] != null) {
      final deptDoc = await _departments.doc(data['departmentId']).get();
      if (deptDoc.exists) {
        department = DepartmentInfo(
          id: deptDoc.id,
          name: deptDoc.data()!['name'] ?? '',
          code: deptDoc.data()!['code'] ?? '',
        );
      }
    }
    department ??= DepartmentInfo(id: '', name: 'Не указан', code: '');

    // Get position
    PositionInfo? position;
    if (data['positionId'] != null) {
      final posDoc = await _positions.doc(data['positionId']).get();
      if (posDoc.exists) {
        position = PositionInfo(
          id: posDoc.id,
          title: posDoc.data()!['title'] ?? '',
        );
      }
    }
    position ??= PositionInfo(id: '', title: 'Не указана');

    return EmployeeModel(
      id: doc.id,
      visibleId: data['visibleId'] ?? doc.id.substring(0, 6).toUpperCase(),
      firstName: data['firstName'] ?? '',
      lastName: data['lastName'] ?? '',
      middleName: data['middleName'],
      fullName: '${data['lastName'] ?? ''} ${data['firstName'] ?? ''} ${data['middleName'] ?? ''}'.trim(),
      email: data['email'] ?? '',
      phone: data['phone'],
      dateOfBirth: data['dateOfBirth'] != null 
          ? (data['dateOfBirth'] as Timestamp).toDate() 
          : null,
      address: data['address'],
      photoUrl: data['photoUrl'],
      department: department,
      position: position,
      hireDate: data['hireDate'] != null 
          ? (data['hireDate'] as Timestamp).toDate() 
          : DateTime.now(),
      terminationDate: data['terminationDate'] != null 
          ? (data['terminationDate'] as Timestamp).toDate() 
          : null,
      salary: data['salary']?.toDouble(),
      employmentStatus: EmploymentStatus.fromString(data['employmentStatus'] ?? 'active'),
      employmentType: EmploymentType.fromString(data['employmentType'] ?? 'full_time'),
      managerId: data['managerId'],
      notes: data['notes'],
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
      updatedAt: data['updatedAt'] != null 
          ? (data['updatedAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }

  Future<EmployeeModel> getEmployee(String id) async {
    try {
      final doc = await _employees.doc(id).get();
      if (!doc.exists) {
        throw Exception('Сотрудник не найден');
      }
      return _docToEmployee(doc);
    } catch (e) {
      print('Error getting employee $id: $e');
      rethrow;
    }
  }

  Future<EmployeeModel> createEmployee(Map<String, dynamic> data) async {
    String? orgId = organizationId;
    
    if (orgId == null) {
      orgId = await _createOrganizationForCurrentUser();
      if (orgId == null) throw Exception('Не удалось создать организацию');
    }
    
    // Convert dates to Timestamps
    if (data['hireDate'] != null && data['hireDate'] is DateTime) {
      data['hireDate'] = Timestamp.fromDate(data['hireDate']);
    }
    if (data['dateOfBirth'] != null && data['dateOfBirth'] is DateTime) {
      data['dateOfBirth'] = Timestamp.fromDate(data['dateOfBirth']);
    }
    
    data['organizationId'] = orgId;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    
    final docRef = await _employees.add(data);
    final doc = await docRef.get();
    return _docToEmployee(doc);
  }

  Future<EmployeeModel> updateEmployee(String id, Map<String, dynamic> data) async {
    // Convert dates to Timestamps
    if (data['hireDate'] != null && data['hireDate'] is DateTime) {
      data['hireDate'] = Timestamp.fromDate(data['hireDate']);
    }
    if (data['dateOfBirth'] != null && data['dateOfBirth'] is DateTime) {
      data['dateOfBirth'] = Timestamp.fromDate(data['dateOfBirth']);
    }
    
    data['updatedAt'] = FieldValue.serverTimestamp();
    
    await _employees.doc(id).update(data);
    return getEmployee(id);
  }

  Future<void> deleteEmployee(String id) async {
    await _employees.doc(id).delete();
  }

  Future<EmployeeStats> getStats() async {
    if (organizationId == null) {
      return EmployeeStats(
        totalEmployees: 0, activeEmployees: 0, onLeave: 0, onProbation: 0,
        terminated: 0, departmentsCount: 0, positionsCount: 0,
        hiredThisMonth: 0, hiredThisYear: 0,
      );
    }
    
    try {
      final snapshot = await _employees
          .where('organizationId', isEqualTo: organizationId)
          .get();
      final docs = snapshot.docs;
      
      int active = 0, onLeave = 0, onProbation = 0, terminated = 0;
      int hiredThisMonth = 0, hiredThisYear = 0;
      
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final startOfYear = DateTime(now.year, 1, 1);
      
      for (final doc in docs) {
        final data = doc.data();
        final status = data['employmentStatus'] ?? 'active';
        
        switch (status) {
          case 'active': active++; break;
          case 'on_leave': onLeave++; break;
          case 'probation': onProbation++; break;
          case 'terminated': terminated++; break;
        }
        
        if (data['hireDate'] != null) {
          final hireDate = (data['hireDate'] as Timestamp).toDate();
          if (hireDate.isAfter(startOfMonth)) hiredThisMonth++;
          if (hireDate.isAfter(startOfYear)) hiredThisYear++;
        }
      }
      
      int deptCount = 0;
      int posCount = 0;
      
      try {
        final deptSnapshot = await _departments
            .where('organizationId', isEqualTo: organizationId)
            .get();
        deptCount = deptSnapshot.docs.length;
      } catch (_) {}
      
      try {
        final posSnapshot = await _positions
            .where('organizationId', isEqualTo: organizationId)
            .get();
        posCount = posSnapshot.docs.length;
      } catch (_) {}
      
      return EmployeeStats(
        totalEmployees: docs.length,
        activeEmployees: active,
        onLeave: onLeave,
        onProbation: onProbation,
        terminated: terminated,
        departmentsCount: deptCount,
        positionsCount: posCount,
        hiredThisMonth: hiredThisMonth,
        hiredThisYear: hiredThisYear,
      );
    } catch (e) {
      print('Error getting stats: $e');
      return EmployeeStats(
        totalEmployees: 0,
        activeEmployees: 0,
        onLeave: 0,
        onProbation: 0,
        terminated: 0,
        departmentsCount: 0,
        positionsCount: 0,
        hiredThisMonth: 0,
        hiredThisYear: 0,
      );
    }
  }
}
