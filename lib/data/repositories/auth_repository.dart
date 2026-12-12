import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/firestore_constants.dart';
import '../models/user_model.dart';

/// Exception thrown by [AuthRepository] with a user-friendly error message.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository handling Firebase Authentication and user profile persistence.
class AuthRepository {
  AuthRepository({FirebaseAuth? firebaseAuth, FirebaseFirestore? firestore})
    : _authOverride = firebaseAuth,
      _firestoreOverride = firestore;

  final FirebaseAuth? _authOverride;
  final FirebaseFirestore? _firestoreOverride;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;
  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  /// Registers a new user with [email] and [password], then sets their
  /// display name to [name] and saves their Firestore profile.
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    late final User user;
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: trimmedEmail,
        password: password,
      );
      final created = credential.user;
      if (created == null) {
        throw const AuthException(
          'Unable to create account right now. Please try again.',
        );
      }
      user = created;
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
      uid: user.uid,
      displayName: trimmedName,
      email: user.email ?? trimmedEmail,
      createdAt: now,
      updatedAt: now,
    );

    // Run non-critical Auth displayName update alongside Firestore users/{uid}
    // persistence without triggering a redundant user.reload() round-trip.
    final displayNameFuture = _updateDisplayNameBestEffort(user, trimmedName);

    try {
      // Keyed strictly by Firebase Auth UID so duplicate user documents cannot
      // be created for the same account.
      await _firestore
          .collection(FirestoreConstants.usersCollection)
          .doc(profile.uid)
          .set(profile.toMap());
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

  /// Signs in an existing user with [email] and [password].
  Future<void> signIn({required String email, required String password}) {
    return _executeAuthAction(
      () => _auth.signInWithEmailAndPassword(email: email, password: password),
      fallbackMessage: 'Unable to sign in right now. Please try again.',
    );
  }

  /// Sends a password reset email to [email].
  Future<void> sendPasswordReset({required String email}) {
    return _executeAuthAction(
      () => _auth.sendPasswordResetEmail(email: email),
      fallbackMessage:
          'Unable to send password reset email right now. Please try again.',
    );
  }

  /// Signs out the currently authenticated Firebase user.
  Future<void> signOut() {
    return _executeAuthAction(
      () => _auth.signOut(),
      fallbackMessage: 'Unable to log out right now. Please try again.',
    );
  }

  /// Returns `true` when an admin authorization document exists at
  /// `admins/{uid}` in Cloud Firestore.
  Future<bool> isAdmin(String uid) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) return false;
    try {
      final doc = await _firestore
          .collection(FirestoreConstants.adminsCollection)
          .doc(trimmedUid)
          .get();
      return doc.exists;
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.adminsCollection}/$trimmedUid '
          'error [${e.code}]: ${e.message}',
        );
      }
      throw const AuthException(
        'Could not verify admin permissions right now. Please try again.',
      );
    } catch (_) {
      throw const AuthException(
        'Could not verify admin permissions right now. Please try again.',
      );
    }
  }

  /// Updates the signed-in user's full name in Firestore `users/{uid}` and
  /// syncs the Firebase Auth display name best-effort.
  Future<String> updateDisplayName(String displayName) async {
    final trimmedName = displayName.trim();
    if (trimmedName.isEmpty) {
      throw const AuthException('Please enter your full name.');
    }
    if (trimmedName.length > 80) {
      throw const AuthException('Full name must be 80 characters or fewer.');
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in again to update your profile.');
    }

    final userDoc = _firestore
        .collection(FirestoreConstants.usersCollection)
        .doc(user.uid);

    try {
      final snap = await userDoc.get();
      if (kDebugMode) {
        debugPrint('exists=${snap.exists} data=${snap.data()}');
      }

      if (!snap.exists) {
        final email = user.email?.trim() ?? '';
        if (email.isEmpty) {
          throw const AuthException(
            'Could not update your name right now. Please try again.',
          );
        }
        final now = DateTime.now().toUtc();
        final profile = UserModel(
          uid: user.uid,
          displayName: trimmedName,
          email: email,
          createdAt: now,
          updatedAt: now,
        );
        await userDoc.set(profile.toMap());
      } else {
        await userDoc.update(<String, dynamic>{
          FirestoreConstants.fieldDisplayName: trimmedName,
          FirestoreConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
        });
      }
    } on AuthException {
      rethrow;
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('Firestore profile update error [${e.code}]: ${e.message}');
      }
      throw const AuthException(
        'Could not update your name right now. Please try again.',
      );
    } catch (_) {
      throw const AuthException(
        'Could not update your name right now. Please try again.',
      );
    }

    try {
      await user.updateDisplayName(trimmedName);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Auth displayName sync failed (ignored): $e');
      }
    }

    return trimmedName;
  }

  /// Fetches the user's saved `displayName` from `users/{uid}`, returning
  /// `null` if unavailable.
  Future<String?> getUserDisplayName(String uid) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) return null;
    try {
      final doc = await _firestore
          .collection(FirestoreConstants.usersCollection)
          .doc(trimmedUid)
          .get();
      final raw = doc.data()?[FirestoreConstants.fieldDisplayName];
      return raw is String ? raw : null;
    } catch (_) {
      return null;
    }
  }

  /// Fetches `users/{uid}` profiles for each unique ID in [uids], skipping any
  /// missing or unreadable documents.
  Future<Map<String, UserModel>> getUserProfilesByIds(
    Iterable<String> uids,
  ) async {
    final uniqueIds = uids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    if (uniqueIds.isEmpty) {
      return const <String, UserModel>{};
    }

    final profiles = <String, UserModel>{};
    await Future.wait(
      uniqueIds.map((uid) async {
        try {
          final doc = await _firestore
              .collection(FirestoreConstants.usersCollection)
              .doc(uid)
              .get();
          final data = doc.data();
          if (!doc.exists || data == null) return;
          profiles[uid] = UserModel.fromMap(data);
        } catch (_) {
          // Best-effort lookup; caller falls back when a profile is unavailable.
        }
      }),
    );
    return profiles;
  }

  Future<void> _updateDisplayNameBestEffort(
    User user,
    String displayName,
  ) async {
    try {
      await user.updateDisplayName(displayName);
    } catch (_) {
      // Non-critical Auth profile update: Firestore users/{uid} remains the
      // primary user profile record and successful Auth registration stands.
    }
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
