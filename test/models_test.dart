// Checks that the models convert to and from Firestore maps and that
// missing or wrong fields don't crash the app. Run with: flutter test
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supazar/models/app_user.dart';
import 'package:supazar/models/category.dart';
import 'package:supazar/models/listing.dart';

import 'fakes.dart';

void main() {
  test('Listing survives a toMap / fromMap round trip', () {
    final original = seedListings().first;
    final copy = Listing.fromMap(original.id, original.toMap());
    expect(copy.title, original.title);
    expect(copy.price, original.price);
    expect(copy.category, original.category);
    expect(copy.imageUrls, original.imageUrls);
    expect(copy.seller.id, original.seller.id);
    expect(copy.seller.name, original.seller.name);
    expect(copy.isSold, original.isSold);
    expect(
      copy.createdAt.millisecondsSinceEpoch,
      original.createdAt.millisecondsSinceEpoch,
    );
  });

  test('Listing.fromMap uses defaults for missing or wrong fields', () {
    final listing = Listing.fromMap('x', {
      'price': '120',
      'category': 'spaceships',
      'imageUrls': ['a.png', 42, null],
    });
    expect(listing.title, 'Untitled');
    expect(listing.description, '');
    expect(listing.price, 120);
    expect(listing.category, ListingCategory.other);
    expect(listing.imageUrls, ['a.png']);
    expect(listing.isSold, isFalse);
    expect(Listing.fromMap('y', null).title, 'Untitled');
  });

  test('AppUser round trip and defaults', () {
    final copy = AppUser.fromMap(testUser.id, testUser.toMap());
    expect(copy.name, testUser.name);
    expect(copy.phone, testUser.phone);
    expect(copy.joinedAt, testUser.joinedAt);

    final empty = AppUser.fromMap('u9', {'joinedAt': Timestamp.now()});
    expect(empty.name, 'SUPazar user');
    expect(empty.phone, isNull);
    expect(empty.initials, 'SU');
  });
}
