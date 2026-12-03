import 'package:firebase_auth/firebase_auth.dart';

import '../../repositories/auth_repository.dart';

/// Firebase-backed implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? firebaseAuth})
    : _authOverride = firebaseAuth;

  final FirebaseAuth? _authOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  @override
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) {
    return _executeAuthAction(
      () async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await credential.user?.updateDisplayName(name);
        await credential.user?.reload();
      },
      fallbackMessage: 'Unable to create account right now. Please try again.',
    );
  }

  @override
  Future<void> signIn({required String email, required String password}) {
    return _executeAuthAction(
      () => _auth.signInWithEmailAndPassword(email: email, password: password),
      fallbackMessage: 'Unable to sign in right now. Please try again.',
    );
  }

  @override
  Future<void> sendPasswordReset({required String email}) {
    return _executeAuthAction(
      () => _auth.sendPasswordResetEmail(email: email),
      fallbackMessage:
          'Unable to send password reset email right now. Please try again.',
    );
  }

  Future<void> _executeAuthAction(
    Future<void> Function() action, {
    required String fallbackMessage,
  }) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e));
    } catch (_) {
      throw AuthException(fallbackMessage);
    }
  }

  String _mapFirebaseAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'An account already exists with that email address.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'The password is too weak. Please choose a stronger password.';
      case 'operation-not-allowed':
        return 'Email and password authentication is currently disabled.';
      case 'user-not-found':
        return 'No account found with that email address.';
      case 'wrong-password':
        return 'Incorrect password. Please try again.';
      case 'invalid-credential':
        return 'Invalid email or password. Please try again.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
