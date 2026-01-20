import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'auth_provider.dart';

// Member roles enum
enum MemberRole {
  owner('owner', 'Владелец', 'Полный доступ ко всему'),
  admin('admin', 'Администратор', 'Управление сотрудниками, отделами и участниками'),
  editor('editor', 'Редактор', 'Создание и редактирование сотрудников и отделов'),
  viewer('viewer', 'Наблюдатель', 'Только просмотр данных');

  final String value;
  final String label;
  final String description;

  const MemberRole(this.value, this.label, this.description);

  static MemberRole fromString(String value) {
    return MemberRole.values.firstWhere(
      (role) => role.value == value,
      orElse: () => MemberRole.viewer,
    );
  }
}

// Permissions class
class MemberPermissions {
  final bool canManageOrganization; // edit org settings, invite code
  final bool canManageMembers;      // add/remove members, change roles (except owner)
  final bool canManageEmployees;    // CRUD employees
  final bool canManageDepartments;  // CRUD departments & positions
  final bool canViewData;           // view all data

  const MemberPermissions({
    this.canManageOrganization = false,
    this.canManageMembers = false,
    this.canManageEmployees = false,
    this.canManageDepartments = false,
    this.canViewData = true,
  });

  factory MemberPermissions.forRole(MemberRole role) {
    switch (role) {
      case MemberRole.owner:
        return const MemberPermissions(
          canManageOrganization: true,
          canManageMembers: true,
          canManageEmployees: true,
          canManageDepartments: true,
          canViewData: true,
        );
      case MemberRole.admin:
        return const MemberPermissions(
          canManageOrganization: false,
          canManageMembers: true,
          canManageEmployees: true,
          canManageDepartments: true,
          canViewData: true,
        );
      case MemberRole.editor:
        return const MemberPermissions(
          canManageOrganization: false,
          canManageMembers: false,
          canManageEmployees: true,
          canManageDepartments: true,
          canViewData: true,
        );
      case MemberRole.viewer:
        return const MemberPermissions(
          canManageOrganization: false,
          canManageMembers: false,
          canManageEmployees: false,
          canManageDepartments: false,
          canViewData: true,
        );
    }
  }
}

// Organization model
class Organization {
  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final Map<String, String> memberRoles; // userId -> role
  final String inviteCode;
  final DateTime createdAt;

  Organization({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.memberRoles,
    required this.inviteCode,
    required this.createdAt,
  });

  bool get isOwner => ownerId == memberIds.firstOrNull;

  MemberRole getRoleForMember(String memberId) {
    if (memberId == ownerId) return MemberRole.owner;
    final roleStr = memberRoles[memberId] ?? 'viewer';
    return MemberRole.fromString(roleStr);
  }
  
  factory Organization.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return Organization(
      id: doc.id,
      name: data['name'] ?? 'Моя организация',
      ownerId: data['ownerId'] ?? '',
      memberIds: List<String>.from(data['memberIds'] ?? []),
      memberRoles: Map<String, String>.from(data['memberRoles'] ?? {}),
      inviteCode: data['inviteCode'] ?? '',
      createdAt: data['createdAt'] != null 
          ? (data['createdAt'] as Timestamp).toDate() 
          : DateTime.now(),
    );
  }
}

// Organization member
class OrganizationMember {
  final String id;
  final String email;
  final String fullName;
  final MemberRole role;
  final bool isOwner;
  final MemberPermissions permissions;

  OrganizationMember({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    required this.isOwner,
  }) : permissions = MemberPermissions.forRole(role);
}

// Current user's organization
final currentOrganizationProvider = StreamProvider<Organization?>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  
  return authState.when(
    data: (user) {
      if (user == null) return Stream.value(null);
      
      // Find organization where user is a member
      return FirebaseFirestore.instance
          .collection('organizations')
          .where('memberIds', arrayContains: user.uid)
          .limit(1)
          .snapshots()
          .map((snapshot) {
            if (snapshot.docs.isEmpty) return null;
            return Organization.fromFirestore(snapshot.docs.first);
          });
    },
    loading: () => Stream.value(null),
    error: (_, __) => Stream.value(null),
  );
});

// Organization members list
final organizationMembersProvider = StreamProvider<List<OrganizationMember>>((ref) {
  final orgAsync = ref.watch(currentOrganizationProvider);
  
  return orgAsync.when(
    data: (org) {
      if (org == null) return Stream.value([]);
      
      return FirebaseFirestore.instance
          .collection('users')
          .where(FieldPath.documentId, whereIn: org.memberIds.isEmpty ? ['_'] : org.memberIds)
          .snapshots()
          .map((snapshot) {
            return snapshot.docs.map((doc) {
              final data = doc.data();
              final isOwner = doc.id == org.ownerId;
              final role = isOwner 
                  ? MemberRole.owner 
                  : org.getRoleForMember(doc.id);
              return OrganizationMember(
                id: doc.id,
                email: data['email'] ?? '',
                fullName: data['fullName'] ?? '',
                role: role,
                isOwner: isOwner,
              );
            }).toList()
              // Sort: owner first, then by role priority
              ..sort((a, b) {
                if (a.isOwner) return -1;
                if (b.isOwner) return 1;
                return a.role.index.compareTo(b.role.index);
              });
          });
    },
    loading: () => Stream.value([]),
    error: (_, __) => Stream.value([]),
  );
});

// Organization actions
final organizationActionsProvider = Provider<OrganizationActions>((ref) {
  return OrganizationActions(ref);
});

class OrganizationActions {
  final Ref ref;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  OrganizationActions(this.ref);

  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = Random();
    return List.generate(8, (_) => chars[random.nextInt(chars.length)]).join();
  }

  // Create new organization
  Future<Organization> createOrganization(String name, String userId) async {
    final inviteCode = _generateInviteCode();
    
    final docRef = await _firestore.collection('organizations').add({
      'name': name,
      'ownerId': userId,
      'memberIds': [userId],
      'memberRoles': {userId: MemberRole.owner.value},
      'inviteCode': inviteCode,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Update user's organizationId
    await _firestore.collection('users').doc(userId).update({
      'organizationId': docRef.id,
      'orgRole': MemberRole.owner.value,
    });

    final doc = await docRef.get();
    return Organization.fromFirestore(doc);
  }

  // Join organization by invite code
  Future<bool> joinOrganization(String inviteCode) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return false;

    // Find organization by invite code
    final snapshot = await _firestore
        .collection('organizations')
        .where('inviteCode', isEqualTo: inviteCode.toUpperCase())
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) {
      throw Exception('Организация с таким кодом не найдена');
    }

    final orgDoc = snapshot.docs.first;
    final orgId = orgDoc.id;
    final memberIds = List<String>.from(orgDoc.data()['memberIds'] ?? []);

    if (memberIds.contains(user.uid)) {
      throw Exception('Вы уже состоите в этой организации');
    }

    // Leave current organization first
    await leaveCurrentOrganization();

    // Add user to organization with default role (viewer)
    await _firestore.collection('organizations').doc(orgId).update({
      'memberIds': FieldValue.arrayUnion([user.uid]),
      'memberRoles.${user.uid}': MemberRole.viewer.value,
    });

    // Update user's organizationId
    await _firestore.collection('users').doc(user.uid).update({
      'organizationId': orgId,
      'orgRole': MemberRole.viewer.value,
    });

    return true;
  }

  // Leave current organization
  Future<void> leaveCurrentOrganization() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user == null) return;

    final org = ref.read(currentOrganizationProvider).valueOrNull;
    if (org == null) return;

    if (org.ownerId == user.uid) {
      throw Exception('Владелец не может покинуть организацию. Передайте права или удалите её.');
    }

    await _firestore.collection('organizations').doc(org.id).update({
      'memberIds': FieldValue.arrayRemove([user.uid]),
    });

    await _firestore.collection('users').doc(user.uid).update({
      'organizationId': FieldValue.delete(),
      'orgRole': FieldValue.delete(),
    });
  }

  // Remove member from organization
  Future<void> removeMember(String memberId) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    final org = ref.read(currentOrganizationProvider).valueOrNull;
    
    if (user == null || org == null) return;
    
    final currentUserRole = org.getRoleForMember(user.uid);
    final currentUserPerms = MemberPermissions.forRole(currentUserRole);
    
    if (!currentUserPerms.canManageMembers) {
      throw Exception('У вас нет прав для удаления участников');
    }
    if (memberId == org.ownerId) {
      throw Exception('Нельзя удалить владельца');
    }

    // Remove from organization (main action)
    await _firestore.collection('organizations').doc(org.id).update({
      'memberIds': FieldValue.arrayRemove([memberId]),
      'memberRoles.$memberId': FieldValue.delete(),
    });

    // Try to update user's profile (may fail due to permissions, that's ok)
    try {
      await _firestore.collection('users').doc(memberId).update({
        'organizationId': FieldValue.delete(),
        'orgRole': FieldValue.delete(),
      });
    } catch (e) {
      // Ignore permission errors - the member is already removed from org
      print('Could not update removed member profile: $e');
    }
  }

  // Change member's role
  Future<void> changeMemberRole(String memberId, MemberRole newRole) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    final org = ref.read(currentOrganizationProvider).valueOrNull;
    
    if (user == null || org == null) return;
    
    // Only owner can change roles
    if (org.ownerId != user.uid) {
      throw Exception('Только владелец может менять роли участников');
    }
    
    if (memberId == org.ownerId) {
      throw Exception('Нельзя изменить роль владельца');
    }
    
    if (newRole == MemberRole.owner) {
      throw Exception('Нельзя назначить другого владельца');
    }

    // Update role in organization
    await _firestore.collection('organizations').doc(org.id).update({
      'memberRoles.$memberId': newRole.value,
    });

    // Try to update user's profile
    try {
      await _firestore.collection('users').doc(memberId).update({
        'orgRole': newRole.value,
      });
    } catch (e) {
      print('Could not update member profile: $e');
    }
  }

  // Regenerate invite code
  Future<String> regenerateInviteCode() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    final org = ref.read(currentOrganizationProvider).valueOrNull;
    
    if (user == null || org == null) throw Exception('Нет доступа');
    
    final currentUserRole = org.getRoleForMember(user.uid);
    final currentUserPerms = MemberPermissions.forRole(currentUserRole);
    
    if (!currentUserPerms.canManageOrganization) {
      throw Exception('У вас нет прав для обновления кода приглашения');
    }

    final newCode = _generateInviteCode();
    
    await _firestore.collection('organizations').doc(org.id).update({
      'inviteCode': newCode,
    });

    return newCode;
  }

  // Update organization name
  Future<void> updateName(String name) async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    final org = ref.read(currentOrganizationProvider).valueOrNull;
    
    if (user == null || org == null) return;
    
    final currentUserRole = org.getRoleForMember(user.uid);
    final currentUserPerms = MemberPermissions.forRole(currentUserRole);
    
    if (!currentUserPerms.canManageOrganization) {
      throw Exception('У вас нет прав для изменения названия');
    }

    await _firestore.collection('organizations').doc(org.id).update({
      'name': name,
    });
  }

  // Delete organization (owner only)
  Future<void> deleteOrganization() async {
    final user = ref.read(firebaseAuthProvider).currentUser;
    final org = ref.read(currentOrganizationProvider).valueOrNull;
    
    if (user == null || org == null) return;
    if (org.ownerId != user.uid) {
      throw Exception('Только владелец может удалить организацию');
    }

    // Remove organization reference from all members
    for (final memberId in org.memberIds) {
      await _firestore.collection('users').doc(memberId).update({
        'organizationId': FieldValue.delete(),
        'orgRole': FieldValue.delete(),
      });
    }

    // Delete all organization data
    final batch = _firestore.batch();
    
    // Delete employees
    final employees = await _firestore
        .collection('employees')
        .where('organizationId', isEqualTo: org.id)
        .get();
    for (final doc in employees.docs) {
      batch.delete(doc.reference);
    }
    
    // Delete departments
    final departments = await _firestore
        .collection('departments')
        .where('organizationId', isEqualTo: org.id)
        .get();
    for (final doc in departments.docs) {
      batch.delete(doc.reference);
    }
    
    // Delete positions
    final positions = await _firestore
        .collection('positions')
        .where('organizationId', isEqualTo: org.id)
        .get();
    for (final doc in positions.docs) {
      batch.delete(doc.reference);
    }

    await batch.commit();

    // Delete organization
    await _firestore.collection('organizations').doc(org.id).delete();
  }
}

// Helper to get current organization ID
final currentOrgIdProvider = Provider<String?>((ref) {
  return ref.watch(currentOrganizationProvider).valueOrNull?.id;
});

// Check if user is organization owner
final isOrgOwnerProvider = Provider<bool>((ref) {
  final org = ref.watch(currentOrganizationProvider).valueOrNull;
  final user = ref.watch(authStateChangesProvider).valueOrNull;
  if (org == null || user == null) return false;
  return org.ownerId == user.uid;
});

// Current user's role in organization
final currentUserRoleProvider = Provider<MemberRole>((ref) {
  final org = ref.watch(currentOrganizationProvider).valueOrNull;
  final user = ref.watch(authStateChangesProvider).valueOrNull;
  if (org == null || user == null) return MemberRole.viewer;
  return org.getRoleForMember(user.uid);
});

// Current user's permissions
final currentUserPermissionsProvider = Provider<MemberPermissions>((ref) {
  final role = ref.watch(currentUserRoleProvider);
  return MemberPermissions.forRole(role);
});
