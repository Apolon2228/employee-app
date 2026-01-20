import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/organization_provider.dart';
import '../models/department_model.dart';

final departmentRepositoryProvider = Provider<DepartmentRepository>((ref) {
  final orgId = ref.watch(currentOrgIdProvider);
  return DepartmentRepository(organizationId: orgId);
});

final departmentsProvider = StreamProvider<List<DepartmentModel>>((ref) {
  return ref.watch(departmentRepositoryProvider).watchDepartments();
});

final positionsProvider = StreamProvider<List<PositionModel>>((ref) {
  return ref.watch(departmentRepositoryProvider).watchPositions();
});

class DepartmentRepository {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String? organizationId;

  DepartmentRepository({this.organizationId});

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

  // Departments
  Stream<List<DepartmentModel>> watchDepartments() {
    if (organizationId == null) return Stream.value([]);
    
    return _departments
        .where('organizationId', isEqualTo: organizationId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map((doc) {
            final data = doc.data();
            return DepartmentModel(
              id: doc.id,
              name: data['name'] ?? '',
              code: data['code'] ?? '',
              description: data['description'],
              managerId: data['managerId'],
              createdAt: data['createdAt'] != null 
                  ? (data['createdAt'] as Timestamp).toDate() 
                  : DateTime.now(),
            );
          }).toList();
          list.sort((a, b) => a.name.compareTo(b.name));
          return list;
        });
  }

  Future<List<DepartmentModel>> getDepartments() async {
    if (organizationId == null) return [];
    
    final snapshot = await _departments
        .where('organizationId', isEqualTo: organizationId)
        .get();
    final list = snapshot.docs.map((doc) {
      final data = doc.data();
      return DepartmentModel(
        id: doc.id,
        name: data['name'] ?? '',
        code: data['code'] ?? '',
        description: data['description'],
        managerId: data['managerId'],
        createdAt: data['createdAt'] != null 
            ? (data['createdAt'] as Timestamp).toDate() 
            : DateTime.now(),
      );
    }).toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  Future<DepartmentModel> createDepartment(Map<String, dynamic> data) async {
    String? orgId = organizationId;
    
    // If no organization, create one automatically
    if (orgId == null) {
      orgId = await _createOrganizationForCurrentUser();
      if (orgId == null) throw Exception('Не удалось создать организацию');
    }
    
    data['organizationId'] = orgId;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    
    final docRef = await _departments.add(data);
    final doc = await docRef.get();
    final docData = doc.data()!;
    
    return DepartmentModel(
      id: doc.id,
      name: docData['name'] ?? '',
      code: docData['code'] ?? '',
      description: docData['description'],
      managerId: docData['managerId'],
      createdAt: DateTime.now(),
    );
  }

  Future<void> updateDepartment(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _departments.doc(id).update(data);
  }

  Future<void> deleteDepartment(String id) async {
    await _departments.doc(id).delete();
  }

  // Positions
  Stream<List<PositionModel>> watchPositions() {
    if (organizationId == null) return Stream.value([]);
    
    return _positions
        .where('organizationId', isEqualTo: organizationId)
        .snapshots()
        .map((snapshot) {
          final list = snapshot.docs.map((doc) {
            final data = doc.data();
            return PositionModel(
              id: doc.id,
              title: data['title'] ?? '',
              departmentId: data['departmentId'],
              description: data['description'],
              minSalary: data['minSalary']?.toDouble(),
              maxSalary: data['maxSalary']?.toDouble(),
              createdAt: data['createdAt'] != null 
                  ? (data['createdAt'] as Timestamp).toDate() 
                  : DateTime.now(),
            );
          }).toList();
          list.sort((a, b) => a.title.compareTo(b.title));
          return list;
        });
  }

  Future<List<PositionModel>> getPositions() async {
    if (organizationId == null) return [];
    
    final snapshot = await _positions
        .where('organizationId', isEqualTo: organizationId)
        .get();
    final list = snapshot.docs.map((doc) {
      final data = doc.data();
      return PositionModel(
        id: doc.id,
        title: data['title'] ?? '',
        departmentId: data['departmentId'],
        description: data['description'],
        minSalary: data['minSalary']?.toDouble(),
        maxSalary: data['maxSalary']?.toDouble(),
        createdAt: data['createdAt'] != null 
            ? (data['createdAt'] as Timestamp).toDate() 
            : DateTime.now(),
      );
    }).toList();
    list.sort((a, b) => a.title.compareTo(b.title));
    return list;
  }

  Future<PositionModel> createPosition(Map<String, dynamic> data) async {
    String? orgId = organizationId;
    
    if (orgId == null) {
      orgId = await _createOrganizationForCurrentUser();
      if (orgId == null) throw Exception('Не удалось создать организацию');
    }
    
    data['organizationId'] = orgId;
    data['createdAt'] = FieldValue.serverTimestamp();
    data['updatedAt'] = FieldValue.serverTimestamp();
    
    final docRef = await _positions.add(data);
    final doc = await docRef.get();
    final docData = doc.data()!;
    
    return PositionModel(
      id: doc.id,
      title: docData['title'] ?? '',
      departmentId: docData['departmentId'],
      description: docData['description'],
      minSalary: docData['minSalary']?.toDouble(),
      maxSalary: docData['maxSalary']?.toDouble(),
      createdAt: DateTime.now(),
    );
  }

  Future<void> updatePosition(String id, Map<String, dynamic> data) async {
    data['updatedAt'] = FieldValue.serverTimestamp();
    await _positions.doc(id).update(data);
  }

  Future<void> deletePosition(String id) async {
    await _positions.doc(id).delete();
  }
}
