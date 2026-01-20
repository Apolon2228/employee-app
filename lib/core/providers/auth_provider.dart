import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

// Firebase Auth instance
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

// Current Firebase user stream
final authStateChangesProvider = StreamProvider<User?>((ref) {
  return ref.watch(firebaseAuthProvider).authStateChanges();
});

// User profile from Firestore
final userProfileProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  
  return authState.when(
    data: (user) {
      if (user == null) return Stream.value(null);
      return FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots()
          .map((doc) => doc.exists ? {...doc.data()!, 'id': doc.id} : null);
    },
    loading: () => Stream.value(null),
    error: (_, __) => Stream.value(null),
  );
});

// Auth actions notifier
final authActionsProvider = Provider<AuthActions>((ref) {
  return AuthActions(ref);
});

class AuthActions {
  final Ref ref;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AuthActions(this.ref);

  User? get currentUser => _auth.currentUser;

  Future<void> login(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    
    // Check if user has an organization, create one if not
    await _ensureUserHasOrganization(credential.user!.uid);
  }
  
  Future<void> _ensureUserHasOrganization(String userId) async {
    // Check if user already has an organization
    final userDoc = await _firestore.collection('users').doc(userId).get();
    if (!userDoc.exists) return;
    
    final userData = userDoc.data();
    if (userData == null) return;
    
    // If user already has organizationId, skip
    if (userData['organizationId'] != null) return;
    
    // Check if user is member of any organization
    final orgQuery = await _firestore
        .collection('organizations')
        .where('memberIds', arrayContains: userId)
        .limit(1)
        .get();
    
    if (orgQuery.docs.isNotEmpty) {
      // User is in an organization, update their record
      await _firestore.collection('users').doc(userId).update({
        'organizationId': orgQuery.docs.first.id,
        'orgRole': orgQuery.docs.first.data()['ownerId'] == userId ? 'owner' : 'member',
      });
      return;
    }
    
    // Create new organization for the user
    final fullName = userData['fullName'] ?? 'User';
    final orgName = '${fullName.split(' ').first} Company';
    final orgInviteCode = _generateInviteCode();
    
    final orgRef = await _firestore.collection('organizations').add({
      'name': orgName,
      'ownerId': userId,
      'memberIds': [userId],
      'inviteCode': orgInviteCode,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('users').doc(userId).update({
      'organizationId': orgRef.id,
      'orgRole': 'owner',
    });
  }

  Future<void> register(String email, String password, String fullName, {String? inviteCode}) async {
    // Create Firebase Auth user
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    // Update display name
    await credential.user?.updateDisplayName(fullName);
    
    final userId = credential.user!.uid;

    // Create user profile in Firestore
    await _firestore.collection('users').doc(userId).set({
      'email': email,
      'fullName': fullName,
      'role': 'user',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    // If invite code provided, join that organization
    if (inviteCode != null && inviteCode.isNotEmpty) {
      try {
        final codeToSearch = inviteCode.trim().toUpperCase();
        final orgSnapshot = await _firestore
            .collection('organizations')
            .where('inviteCode', isEqualTo: codeToSearch)
            .limit(1)
            .get();

        if (orgSnapshot.docs.isNotEmpty) {
          final orgId = orgSnapshot.docs.first.id;
          await _firestore.collection('organizations').doc(orgId).update({
            'memberIds': FieldValue.arrayUnion([userId]),
          });
          await _firestore.collection('users').doc(userId).update({
            'organizationId': orgId,
            'orgRole': 'member',
          });
          return;
        }
        // If invite code not found, continue to create new org
      } catch (e) {
        // If error joining org, continue to create new org
        print('Error joining organization: $e');
      }
    }

    // Create new organization for the user
    final orgName = fullName.split(' ').first + ' Company';
    final orgInviteCode = _generateInviteCode();
    
    final orgRef = await _firestore.collection('organizations').add({
      'name': orgName,
      'ownerId': userId,
      'memberIds': [userId],
      'inviteCode': orgInviteCode,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _firestore.collection('users').doc(userId).update({
      'organizationId': orgRef.id,
      'orgRole': 'owner',
    });
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    return List.generate(8, (i) => chars[(random + i * 7) % chars.length]).join();
  }

  Future<void> logout() async {
    await _auth.signOut();
  }

  Future<void> resetPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email);
  }

  Future<void> signInWithGoogle() async {
    // Trigger Google Sign-In flow
    final GoogleSignIn googleSignIn = GoogleSignIn(
      scopes: ['email', 'profile'],
    );
    
    final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
    
    if (googleUser == null) {
      throw Exception('Google Sign-In отменён');
    }

    // Get auth details from Google
    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

    // Create Firebase credential
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    // Sign in to Firebase
    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user!;

    // Check if user already exists in Firestore
    final userDoc = await _firestore.collection('users').doc(user.uid).get();
    
    if (!userDoc.exists) {
      // Create new user profile
      await _firestore.collection('users').doc(user.uid).set({
        'email': user.email,
        'fullName': user.displayName ?? 'Google User',
        'photoUrl': user.photoURL,
        'role': 'user',
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      // Create organization for new user
      final orgName = '${(user.displayName ?? 'Google').split(' ').first} Company';
      final orgInviteCode = _generateInviteCode();
      
      final orgRef = await _firestore.collection('organizations').add({
        'name': orgName,
        'ownerId': user.uid,
        'memberIds': [user.uid],
        'inviteCode': orgInviteCode,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await _firestore.collection('users').doc(user.uid).update({
        'organizationId': orgRef.id,
        'orgRole': 'owner',
      });
    } else {
      // Existing user - ensure they have organization
      await _ensureUserHasOrganization(user.uid);
    }
  }

  Future<void> updateProfile({String? fullName, String? photoUrl}) async {
    final user = _auth.currentUser;
    if (user == null) return;

    if (fullName != null) {
      await user.updateDisplayName(fullName);
    }
    if (photoUrl != null) {
      await user.updatePhotoURL(photoUrl);
    }

    // Update Firestore
    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (fullName != null) updates['fullName'] = fullName;
    if (photoUrl != null) updates['photoUrl'] = photoUrl;

    await _firestore.collection('users').doc(user.uid).update(updates);
  }
}

// Helper to check if user is logged in
final isLoggedInProvider = Provider<bool>((ref) {
  final authState = ref.watch(authStateChangesProvider);
  return authState.valueOrNull != null;
});

// Helper to check if user is admin
final isAdminProvider = Provider<bool>((ref) {
  final profile = ref.watch(userProfileProvider);
  return profile.valueOrNull?['role'] == 'admin';
});
