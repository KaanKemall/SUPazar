import 'package:firebase_auth/firebase_auth.dart';

/// Thrown by [AuthService] with a message that can be shown to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// All Firebase Authentication calls go through this class,
/// so no widget talks to FirebaseAuth directly.
class AuthService {
  AuthService({FirebaseAuth? auth}) : _authOverride = auth;

  final FirebaseAuth? _authOverride;
  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  /// Emits the signed-in user's uid, or null after logout.
  /// Firebase keeps the session on the device, so a user who reopens the
  /// app gets their uid here again without logging in.
  Stream<String?> uidChanges() => _auth.authStateChanges().map((u) => u?.uid);

  String? get currentUid => _auth.currentUser?.uid;

  String get currentEmail => _auth.currentUser?.email ?? '';

  Future<String> signIn(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return result.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e.code));
    } catch (_) {
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  Future<String> signUp(String email, String password) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return result.user!.uid;
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(messageFor(e.code));
    } catch (_) {
      throw const AuthFailure('Something went wrong. Please try again.');
    }
  }

  Future<void> signOut() => _auth.signOut();

  /// Turns Firebase error codes into messages a user understands.
  static String messageFor(String code) {
    switch (code) {
      case 'invalid-email':
        return 'That email address is not valid.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
        return 'Wrong password. Please try again.';
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'Wrong email or password. Please try again.';
      case 'email-already-in-use':
        return 'An account already exists with this email.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      case 'network-request-failed':
        return 'No internet connection. Check your connection and try again.';
      case 'operation-not-allowed':
        return 'Email sign in is not enabled in Firebase.';
      default:
        return 'Could not sign in ($code). Please try again.';
    }
  }
}
