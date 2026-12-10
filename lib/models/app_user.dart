import 'package:cloud_firestore/cloud_firestore.dart';

/// A SUPazar user. Stored in Firestore as users/{id}, where id is the
/// Firebase Auth uid. The contact info here is what buyers see on a listing.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.joinedAt,
  });

  final String id;
  final String name;
  final String email;
  final String? phone;
  final DateTime joinedAt;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    final first = parts.first;
    if (first.isEmpty) return '?';
    if (parts.length == 1) return first[0].toUpperCase();
    return (first[0] + parts.last[0]).toUpperCase();
  }

  /// Builds a user from a Firestore map. Missing fields get safe defaults
  /// so a half-filled document never crashes the app.
  factory AppUser.fromMap(String id, Map<String, dynamic>? map) {
    final data = map ?? const {};
    final phone = data['phone'];
    return AppUser(
      id: id,
      name: (data['name'] as String?)?.trim().isNotEmpty == true
          ? (data['name'] as String).trim()
          : 'SUPazar user',
      email: data['email'] as String? ?? '',
      phone: phone is String && phone.trim().isNotEmpty ? phone.trim() : null,
      joinedAt: parseDate(data['joinedAt']),
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'email': email,
    'phone': phone,
    'joinedAt': Timestamp.fromDate(joinedAt),
  };

  AppUser copyWith({String? name, String? phone}) => AppUser(
    id: id,
    name: name ?? this.name,
    email: email,
    phone: phone ?? this.phone,
    joinedAt: joinedAt,
  );

  /// Firestore gives Timestamps, but a date may also arrive as an ISO string
  /// or milliseconds (e.g. data added by hand in the console).
  static DateTime parseDate(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }
}
