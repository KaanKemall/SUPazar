import 'package:cloud_firestore/cloud_firestore.dart';

import 'app_user.dart';
import 'category.dart';

/// One item for sale. Stored in Firestore as listings/{id}.
/// [imageUrls] can hold local asset paths (starting with "assets/")
/// or network URLs, max 3 photos.
///
/// The seller's uid is saved as `sellerId`, so every listing is linked to
/// the user who created it. The seller's name and contact info are copied
/// next to it so the Home screen can show them without extra reads.
class Listing {
  const Listing({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.category,
    required this.imageUrls,
    required this.seller,
    required this.createdAt,
    this.isSold = false,
  });

  static const int maxPhotos = 3;

  final String id;
  final String title;
  final String description;
  final int price;
  final ListingCategory category;
  final List<String> imageUrls;
  final AppUser seller;
  final DateTime createdAt;
  final bool isSold;

  String? get coverImage => imageUrls.isEmpty ? null : imageUrls.first;

  /// Builds a listing from a Firestore document. Every field has a default,
  /// so a missing or wrongly typed value never crashes the app.
  factory Listing.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const {};
    final rawImages = data['imageUrls'];
    final price = data['price'];
    return Listing(
      id: id,
      title: data['title'] as String? ?? 'Untitled',
      description: data['description'] as String? ?? '',
      price: price is num ? price.round() : int.tryParse('$price') ?? 0,
      category: ListingCategory.fromName(data['category']),
      imageUrls: rawImages is List
          ? rawImages.whereType<String>().take(maxPhotos).toList()
          : const [],
      seller: AppUser(
        id: data['sellerId'] as String? ?? '',
        name: data['sellerName'] as String? ?? 'SUPazar user',
        email: data['sellerEmail'] as String? ?? '',
        phone: data['sellerPhone'] as String?,
        joinedAt: AppUser.parseDate(data['sellerJoinedAt']),
      ),
      createdAt: AppUser.parseDate(data['createdAt']),
      isSold: data['isSold'] as bool? ?? false,
    );
  }

  factory Listing.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      Listing.fromMap(doc.id, doc.data());

  Map<String, dynamic> toMap() => {
    'title': title,
    'description': description,
    'price': price,
    'category': category.name,
    'imageUrls': imageUrls,
    'sellerId': seller.id,
    'sellerName': seller.name,
    'sellerEmail': seller.email,
    'sellerPhone': seller.phone,
    'sellerJoinedAt': Timestamp.fromDate(seller.joinedAt),
    'createdAt': Timestamp.fromDate(createdAt),
    'isSold': isSold,
  };

  Listing copyWith({
    String? id,
    String? title,
    String? description,
    int? price,
    ListingCategory? category,
    List<String>? imageUrls,
    AppUser? seller,
    bool? isSold,
  }) {
    return Listing(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      price: price ?? this.price,
      category: category ?? this.category,
      imageUrls: imageUrls ?? this.imageUrls,
      seller: seller ?? this.seller,
      createdAt: createdAt,
      isSold: isSold ?? this.isSold,
    );
  }
}
