import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/category.dart';
import '../models/listing.dart';
import '../services/listing_service.dart';

enum LoadStatus { loading, ready, error }

/// Shared listing state for all screens. It keeps a live Firestore
/// subscription, so a listing added, edited or deleted on one screen
/// shows up on every other screen without a manual refresh.
class ListingProvider extends ChangeNotifier {
  ListingProvider({ListingService? service})
    : _service = service ?? ListingService();

  final ListingService _service;
  StreamSubscription<List<Listing>>? _sub;

  AppUser? _user;
  List<Listing> _listings = const [];
  LoadStatus _status = LoadStatus.loading;
  String? _error;

  LoadStatus get status => _status;
  String? get errorMessage => _error;
  AppUser? get currentUser => _user;

  /// Called by the ProxyProvider in main.dart whenever the signed-in user
  /// changes. Starts listening after login and stops after logout.
  void setUser(AppUser? user) {
    final changed = user?.id != _user?.id;
    _user = user;
    if (!changed) return;
    _sub?.cancel();
    _sub = null;
    _listings = const [];
    if (user != null) _listen();
  }

  void _listen() {
    _status = LoadStatus.loading;
    _error = null;
    _sub = _service.watchListings().listen(
      (data) {
        _listings = data;
        _status = LoadStatus.ready;
        _error = null;
        notifyListeners();
      },
      onError: (Object e) {
        debugPrint('Listing stream error: $e');
        _status = LoadStatus.error;
        _error = 'Could not load listings. Check your connection.';
        notifyListeners();
      },
    );
  }

  /// Used by the "Try again" button on the error state.
  void retry() {
    _sub?.cancel();
    _listen();
    notifyListeners();
  }

  bool isMine(Listing listing) => listing.seller.id == _user?.id;

  /// Unsold listings for the Home screen, newest first,
  /// filtered by title and category.
  List<Listing> activeListings({String query = '', ListingCategory? category}) {
    final q = query.trim().toLowerCase();
    return _listings.where((l) {
      if (l.isSold) return false;
      if (category != null && l.category != category) return false;
      if (q.isNotEmpty && !l.title.toLowerCase().contains(q)) return false;
      return true;
    }).toList();
  }

  /// The signed-in user's own listings (linked by sellerId = uid).
  List<Listing> myListings({required bool sold}) {
    return _listings.where((l) => isMine(l) && l.isSold == sold).toList();
  }

  Listing? findById(String id) {
    for (final l in _listings) {
      if (l.id == id) return l;
    }
    return null;
  }

  // ---- Writes. Each returns an error message, or null on success. ----

  Future<String?> add({
    required String title,
    required String description,
    required int price,
    required ListingCategory category,
    required List<String> imageUrls,
  }) {
    final seller = _user;
    if (seller == null) return Future.value('You are not signed in.');
    final listing = Listing(
      id: '',
      title: title,
      description: description,
      price: price,
      category: category,
      imageUrls: imageUrls,
      seller: seller,
      createdAt: DateTime.now(),
    );
    return _write(() => _service.addListing(listing), 'publish the listing');
  }

  Future<String?> update(Listing listing) =>
      _write(() => _service.updateListing(listing), 'save your changes');

  Future<String?> toggleSold(Listing listing) => _write(
    () => _service.setSold(listing.id, !listing.isSold),
    'update the listing',
  );

  Future<String?> delete(Listing listing) =>
      _write(() => _service.deleteListing(listing.id), 'delete the listing');

  Future<String?> restore(Listing listing) =>
      _write(() => _service.restoreListing(listing), 'restore the listing');

  Future<String?> _write(Future<void> Function() action, String what) async {
    try {
      await action().timeout(const Duration(seconds: 10));
      return null;
    } on TimeoutException {
      return 'Could not $what: the request took too long.';
    } catch (e) {
      debugPrint('Write failed: $e');
      return 'Could not $what. Please try again.';
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
