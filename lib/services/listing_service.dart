import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/listing.dart';

/// Reads and writes listings in the Firestore "listings" collection.
/// Screens never use Firestore directly; they go through ListingProvider,
/// which uses this class.
class ListingService {
  ListingService({FirebaseFirestore? firestore}) : _dbOverride = firestore;

  final FirebaseFirestore? _dbOverride;
  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _listings =>
      _db.collection('listings');

  /// Live list of all listings, newest first. Firestore pushes a new list
  /// whenever any listing is added, changed or deleted.
  Stream<List<Listing>> watchListings() {
    return _listings
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(Listing.fromDoc).toList());
  }

  /// Creates a new document and returns its generated id.
  Future<String> addListing(Listing listing) async {
    final ref = await _listings.add(listing.toMap());
    return ref.id;
  }

  Future<void> updateListing(Listing listing) =>
      _listings.doc(listing.id).update(listing.toMap());

  Future<void> setSold(String id, bool isSold) =>
      _listings.doc(id).update({'isSold': isSold});

  Future<void> deleteListing(String id) => _listings.doc(id).delete();

  /// Puts a deleted listing back with the same id (used by "Undo").
  Future<void> restoreListing(Listing listing) =>
      _listings.doc(listing.id).set(listing.toMap());
}
