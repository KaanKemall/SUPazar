// In-memory fakes of the services, so the widget tests can run the real
// providers and screens without Firebase or a network connection.
import 'dart:async';

import 'package:supazar/models/app_user.dart';
import 'package:supazar/models/category.dart';
import 'package:supazar/models/listing.dart';
import 'package:supazar/services/auth_service.dart';
import 'package:supazar/services/listing_service.dart';
import 'package:supazar/services/user_service.dart';

final testUser = AppUser(
  id: 'u1',
  name: 'Kaan Kemal Başkan',
  email: 'kaan@sabanciuniv.edu',
  phone: '05321112233',
  joinedAt: DateTime(2026, 10, 1),
);

final otherUser = AppUser(
  id: 'u2',
  name: 'Can Altay',
  email: 'can@sabanciuniv.edu',
  joinedAt: DateTime(2026, 10, 3),
);

List<Listing> seedListings() => [
  Listing(
    id: 'l1',
    title: 'Calculus textbook',
    description: "Thomas' Calculus, used for MATH101.",
    price: 250,
    category: ListingCategory.books,
    imageUrls: const ['assets/images/items/calculus_book.png'],
    seller: otherUser,
    createdAt: DateTime.now().subtract(const Duration(hours: 2)),
  ),
  Listing(
    id: 'l2',
    title: 'Mini fridge',
    description: 'Small fridge that fits under a dorm desk.',
    price: 1500,
    category: ListingCategory.dorm,
    imageUrls: const ['assets/images/items/mini_fridge.png'],
    seller: testUser,
    createdAt: DateTime.now().subtract(const Duration(days: 1)),
  ),
  Listing(
    id: 'l3',
    title: 'Scientific calculator',
    description: 'Casio fx-991.',
    price: 400,
    category: ListingCategory.electronics,
    imageUrls: const ['assets/images/items/calculator.png'],
    seller: testUser,
    createdAt: DateTime.now().subtract(const Duration(days: 3)),
    isSold: true,
  ),
];

class FakeAuthService implements AuthService {
  FakeAuthService({String? signedInUid}) : _uid = signedInUid;

  final _controller = StreamController<String?>.broadcast();
  final Map<String, String> passwords = {'kaan@sabanciuniv.edu': 'secret1'};
  String? _uid;
  String _email = 'kaan@sabanciuniv.edu';

  @override
  Stream<String?> uidChanges() async* {
    yield _uid;
    yield* _controller.stream;
  }

  @override
  String? get currentUid => _uid;

  @override
  String get currentEmail => _email;

  @override
  Future<String> signIn(String email, String password) async {
    if (passwords[email.trim()] != password) {
      throw AuthFailure(AuthService.messageFor('invalid-credential'));
    }
    _email = email.trim();
    _set('u1');
    return 'u1';
  }

  @override
  Future<String> signUp(String email, String password) async {
    if (passwords.containsKey(email.trim())) {
      throw AuthFailure(AuthService.messageFor('email-already-in-use'));
    }
    passwords[email.trim()] = password;
    _email = email.trim();
    _set('new-user');
    return 'new-user';
  }

  @override
  Future<void> signOut() async => _set(null);

  void _set(String? uid) {
    _uid = uid;
    _controller.add(uid);
  }
}

class FakeUserService implements UserService {
  final Map<String, AppUser> users = {'u1': testUser};

  @override
  Future<void> createProfile(AppUser user) async => users[user.id] = user;

  @override
  Future<AppUser?> getProfile(String uid) async => users[uid];

  @override
  Future<void> updateProfile(AppUser user) async => users[user.id] = user;
}

class FakeListingService implements ListingService {
  FakeListingService({List<Listing>? initial, this.failLoading = false})
    : listings = initial ?? seedListings();

  final List<Listing> listings;
  bool failLoading;
  final _controller = StreamController<List<Listing>>.broadcast();
  int _nextId = 100;

  List<Listing> get _sorted =>
      [...listings]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  void _emit() => _controller.add(_sorted);

  @override
  Stream<List<Listing>> watchListings() async* {
    if (failLoading) throw Exception('offline');
    yield _sorted;
    yield* _controller.stream;
  }

  @override
  Future<String> addListing(Listing listing) async {
    final id = 'l${_nextId++}';
    listings.add(listing.copyWith(id: id));
    _emit();
    return id;
  }

  @override
  Future<void> updateListing(Listing listing) async {
    final i = listings.indexWhere((l) => l.id == listing.id);
    if (i != -1) listings[i] = listing;
    _emit();
  }

  @override
  Future<void> setSold(String id, bool isSold) async {
    final i = listings.indexWhere((l) => l.id == id);
    if (i != -1) listings[i] = listings[i].copyWith(isSold: isSold);
    _emit();
  }

  @override
  Future<void> deleteListing(String id) async {
    listings.removeWhere((l) => l.id == id);
    _emit();
  }

  @override
  Future<void> restoreListing(Listing listing) async {
    listings.add(listing);
    _emit();
  }
}
