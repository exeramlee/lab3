import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import 'user_profile_repository.dart';

/// Профіль у Cloud Firestore: документ `users/{uid}`.
class FirestoreUserProfileRepository implements UserProfileRepository {
  final FirebaseFirestore _firestore;

  FirestoreUserProfileRepository(this._firestore);

  DocumentReference<Map<String, dynamic>> _doc(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Future<void> ensureProfile(AppUser user) async {
    final doc = _doc(user.uid);
    final snapshot = await doc.get();
    if (!snapshot.exists) {
      await doc.set({
        'firstName': user.firstName,
        'lastName': user.lastName,
        'email': user.email,
        'photoUrl': user.photoUrl,
        'createdAt': FieldValue.serverTimestamp(),
        'lastLoginAt': FieldValue.serverTimestamp(),
      });
      return;
    }
    await doc.update({'lastLoginAt': FieldValue.serverTimestamp()});
  }

  @override
  Future<void> updatePhoto({required String uid, required String? photoUrl}) {
    return _doc(uid).set({'photoUrl': photoUrl}, SetOptions(merge: true));
  }

  @override
  Future<void> updateName({
    required String uid,
    required String fullName,
  }) {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    return _doc(uid).set({
      'firstName': parts.first,
      'lastName': parts.skip(1).join(' '),
    }, SetOptions(merge: true));
  }
}
