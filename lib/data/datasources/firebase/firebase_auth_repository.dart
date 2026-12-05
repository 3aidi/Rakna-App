import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, kDebugMode, visibleForTesting;

import '../../../core/constants/firestore_constants.dart';
import '../../models/user_model.dart';
import '../../repositories/auth_repository.dart';

/// Minimal handle for a newly created Firebase Auth account.
@visibleForTesting
class CreatedAuthUser {
  const CreatedAuthUser({
    required this.uid,
    required this.email,
    required this.updateDisplayName,
  });

  final String uid;
  final String email;
  final Future<void> Function(String name) updateDisplayName;
}

/// Firebase-backed implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
    @visibleForTesting
    Future<CreatedAuthUser> Function({
      required String email,
      required String password,
    })?
    createAuthUser,
    @visibleForTesting
    Future<void> Function(UserModel profile)? saveUserProfile,
  }) : _authOverride = firebaseAuth,
       _firestoreOverride = firestore,
       _createAuthUserOverride = createAuthUser,
       _saveUserProfileOverride = saveUserProfile;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;
  final Future<CreatedAuthUser> Function({
    required String email,
    required String password,
  })?
  _createAuthUserOverride;
  final Future<void> Function(UserModel profile)? _saveUserProfileOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    late final CreatedAuthUser createdUser;
    try {
      createdUser = await _createAuthAccount(
        email: trimmedEmail,
        password: password,
      );
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthException(
        'Unable to create account right now. Please try again.',
      );
    }

    final now = DateTime.now().toUtc();
    final profile = UserModel(
      uid: createdUser.uid,
      displayName: trimmedName,
      email: createdUser.email,
      createdAt: now,
      updatedAt: now,
    );

    // Run non-critical Auth displayName update alongside Firestore users/{uid}
    // persistence without triggering a redundant user.reload() round-trip.
    final displayNameFuture = _updateDisplayNameBestEffort(
      createdUser,
      trimmedName,
    );

    try {
      await _persistUserProfile(profile);
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('Firestore profile save error [${e.code}]: ${e.message}');
      }
      await displayNameFuture;
      throw const AuthException(
        'Account created, but we could not save your user profile. Please sign in to continue.',
      );
    } catch (_) {
      await displayNameFuture;
      throw const AuthException(
        'Account created, but we could not save your user profile. Please sign in to continue.',
      );
    }

    await displayNameFuture;
  }

  Future<CreatedAuthUser> _createAuthAccount({
    required String email,
    required String password,
  }) async {
    final override = _createAuthUserOverride;
    if (override != null) {
      return override(email: email, password: password);
    }

    final credential = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final user = credential.user;
    if (user == null) {
      throw const AuthException(
        'Unable to create account right now. Please try again.',
      );
    }
    return CreatedAuthUser(
      uid: user.uid,
      email: user.email ?? email,
      updateDisplayName: user.updateDisplayName,
    );
  }

  Future<void> _updateDisplayNameBestEffort(
    CreatedAuthUser user,
    String displayName,
  ) async {
    try {
      await user.updateDisplayName(displayName);
    } catch (_) {
      // Non-critical Auth profile update: Firestore users/{uid} remains the
      // primary user profile record and successful Auth registration stands.
    }
  }

  Future<void> _persistUserProfile(UserModel profile) async {
    final override = _saveUserProfileOverride;
    if (override != null) {
      await override(profile);
      return;
    }

    // Keyed strictly by Firebase Auth UID so duplicate user documents cannot
    // be created for the same account.
    await _firestore
        .collection(FirestoreConstants.usersCollection)
        .doc(profile.uid)
        .set(profile.toMap());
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
    if (kDebugMode) {
      debugPrint('FirebaseAuthException [${e.code}]: ${e.message}');
    }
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
