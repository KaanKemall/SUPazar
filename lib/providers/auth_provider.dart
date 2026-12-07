import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

enum AuthStatus { unknown, signedOut, signedIn }

/// Shared login state. Listens to Firebase Auth and loads the signed-in
/// user's profile from Firestore. The AuthGate in main.dart shows the
/// login screen or the app depending on [status].
class AuthProvider extends ChangeNotifier {
  AuthProvider({required AuthService authService, UserService? userService})
    : _auth = authService,
      _users = userService ?? UserService() {
    _sub = _auth.uidChanges().listen(_onUidChanged);
  }

  final AuthService _auth;
  final UserService _users;
  StreamSubscription<String?>? _sub;
  bool _signingUp = false;

  AuthStatus _status = AuthStatus.unknown;
  AppUser? _user;
  bool _busy = false;

  AuthStatus get status => _status;
  AppUser? get user => _user;

  /// True while a login, sign up or profile save is running.
  bool get isBusy => _busy;

  Future<void> _onUidChanged(String? uid) async {
    if (uid == null) {
      _user = null;
      _status = AuthStatus.signedOut;
      notifyListeners();
      return;
    }
    // signUp() creates the profile and sets the user itself.
    if (_signingUp) return;
    _user = await _loadProfile(uid);
    _status = AuthStatus.signedIn;
    notifyListeners();
  }

  /// Loads users/{uid}. If the document is missing (e.g. the account was
  /// made in the Firebase console) a basic profile is created from the
  /// email. If Firestore can't be reached, the basic profile is used.
  Future<AppUser> _loadProfile(String uid) async {
    final email = _auth.currentEmail;
    final fallback = AppUser(
      id: uid,
      name: email.contains('@') ? email.split('@').first : 'SUPazar user',
      email: email,
      joinedAt: DateTime.now(),
    );
    try {
      final profile = await _users.getProfile(uid);
      if (profile != null) return profile;
      await _users.createProfile(fallback);
    } catch (e) {
      debugPrint('Could not load profile: $e');
    }
    return fallback;
  }

  /// Returns an error message, or null on success.
  Future<String?> signIn(String email, String password) {
    return _guard(() => _auth.signIn(email, password));
  }

  /// Creates the Firebase Auth account and the users/{uid} document.
  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    return _guard(() async {
      _signingUp = true;
      try {
        final uid = await _auth.signUp(email, password);
        final profile = AppUser(
          id: uid,
          name: name.trim(),
          email: email.trim(),
          phone: phone == null || phone.trim().isEmpty ? null : phone.trim(),
          joinedAt: DateTime.now(),
        );
        _user = profile;
        _status = AuthStatus.signedIn;
        try {
          await _users.createProfile(profile);
        } catch (e) {
          debugPrint('Could not save profile: $e');
        }
      } finally {
        _signingUp = false;
      }
    });
  }

  Future<void> signOut() => _auth.signOut();

  /// Saves a new name and phone to Firestore. Returns an error or null.
  Future<String?> updateProfile({required String name, String? phone}) {
    final current = _user;
    if (current == null) return Future.value('You are not signed in.');
    final updated = AppUser(
      id: current.id,
      name: name.trim(),
      email: current.email,
      phone: phone == null || phone.trim().isEmpty ? null : phone.trim(),
      joinedAt: current.joinedAt,
    );
    return _guard(() async {
      await _users.updateProfile(updated).timeout(const Duration(seconds: 10));
      _user = updated;
    }, fallbackMessage: 'Could not save your profile. Please try again.');
  }

  Future<String?> _guard(
    Future<void> Function() action, {
    String fallbackMessage = 'Something went wrong. Please try again.',
  }) async {
    _busy = true;
    notifyListeners();
    try {
      await action();
      return null;
    } on AuthFailure catch (e) {
      return e.message;
    } on TimeoutException {
      return 'The request took too long. Check your connection.';
    } catch (e) {
      debugPrint('$e');
      return fallbackMessage;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
