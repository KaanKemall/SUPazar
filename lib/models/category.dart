import 'package:flutter/material.dart';

/// Listing categories from the Step 1 proposal. These are fixed content,
/// so they stay in code; Firestore stores only the [name] (e.g. "books").
enum ListingCategory {
  books('Books', Icons.menu_book),
  electronics('Electronics', Icons.headphones),
  dorm('Dorm Stuff', Icons.bed),
  clothes('Clothes', Icons.checkroom),
  other('Other', Icons.category);

  const ListingCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  /// Unknown or missing values fall back to [other] instead of crashing.
  static ListingCategory fromName(Object? name) {
    for (final c in values) {
      if (c.name == name) return c;
    }
    return other;
  }
}
