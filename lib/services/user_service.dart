import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

/// Reads and writes user profiles in the Firestore "users" collection.
/// Each document id is the user's Firebase Auth uid.
class UserService {
  UserService({FirebaseFirestore? firestore}) : _dbOverride = firestore;

  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  Future<void> createProfile(AppUser user) =>
      _users.doc(user.id).set(user.toMap());

  /// Returns null if the user has no profile document yet.
  Future<AppUser?> getProfile(String uid) async {
    final doc = await _users.doc(uid).get();
    if (!doc.exists) return null;
    return AppUser.fromMap(doc.id, doc.data());
  }

  /// Saves the new name and phone, and copies them to the user's listings
  /// so buyers see the updated contact info, in one batch write.
  Future<void> updateProfile(AppUser user) async {
    final batch = _db.batch();
    batch.update(_users.doc(user.id), {'name': user.name, 'phone': user.phone});
    final listings = await _db
        .collection('listings')
        .where('sellerId', isEqualTo: user.id)
        .get();
    for (final doc in listings.docs) {
      batch.update(doc.reference, {
        'sellerName': user.name,
        'sellerPhone': user.phone,
      });
    }
    await batch.commit();
  }
}
