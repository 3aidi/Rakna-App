import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/firestore_constants.dart';
import '../models/user_model.dart';
import 'repository_helpers.dart';

/// Exception thrown by [AuthRepository] with a user-friendly error message.
class AuthException extends RepositoryException {
  const AuthException(super.message);
}

/// Repository handling Firebase Authentication and user profile persistence.
class AuthRepository {
  static const int _maxWhereInIds = 30;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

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
      final credential = await _auth
          .createUserWithEmailAndPassword(
            email: trimmedEmail,
            password: password,
          )
          .timeout(firestoreTimeout);
      final created = credential.user;
      if (created == null) {
        throw const AuthException(
          'Unable to create account right now. Please try again.',
        );
      }
      user = created;
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException(
        'Account creation timed out. Check your connection and try again.',
      );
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
          .set(profile.toMap())
          .timeout(firestoreTimeout);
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
      timeoutMessage: 'Sign in timed out. Check your connection and try again.',
      fallbackMessage: 'Unable to sign in right now. Please try again.',
    );
  }

  /// Sends a password reset email to [email].
  ///
  /// [continueUrl] is where the browser lands after the reset is finished; it
  /// must be a domain authorized in Firebase Authentication.
  Future<void> sendPasswordReset({required String email, String? continueUrl}) {
    return _executeAuthAction(
      () => _auth.sendPasswordResetEmail(
        email: email,
        actionCodeSettings: continueUrl == null
            ? null
            : ActionCodeSettings(url: continueUrl),
      ),
      timeoutMessage:
          'Password reset request timed out. Check your connection and try again.',
      fallbackMessage:
          'Unable to send password reset email right now. Please try again.',
    );
  }

  /// Sends the email-verification message for the signed-in user.
  ///
  /// [continueUrl] is where the browser lands once the address is confirmed.
  Future<void> sendVerificationEmail({String? continueUrl}) async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Please sign in again to verify your email address.',
      );
    }
    try {
      await user
          .sendEmailVerification(
            continueUrl == null ? null : ActionCodeSettings(url: continueUrl),
          )
          .timeout(firestoreTimeout);
    } on TimeoutException {
      throw const AuthException(
        'Sending the verification email timed out. Check your connection and try again.',
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthException(
        'Could not send the verification email right now. Please try again.',
      );
    }
  }

  /// Checks a password reset code from an email link and returns the email
  /// address it belongs to.
  Future<String> verifyPasswordResetCode(String code) async {
    try {
      return await _auth
          .verifyPasswordResetCode(code)
          .timeout(firestoreTimeout);
    } on TimeoutException {
      throw const AuthException(
        'Checking your reset link timed out. Check your connection and try again.',
      );
    } on FirebaseAuthException catch (e) {
      throw AuthException(_mapFirebaseAuthError(e));
    } catch (_) {
      throw const AuthException(
        'This reset link is no longer valid. Request a new one.',
      );
    }
  }

  /// Saves the new password for the code taken from the reset email.
  Future<void> confirmPasswordReset({
    required String code,
    required String newPassword,
  }) {
    return _executeAuthAction(
      () => _auth.confirmPasswordReset(code: code, newPassword: newPassword),
      timeoutMessage:
          'Saving your new password timed out. Check your connection and try again.',
      fallbackMessage:
          'Could not update your password. Request a new reset link and try again.',
    );
  }

  /// Applies an email verification or email recovery code from an email link.
  Future<void> applyActionCode(String code) {
    return _executeAuthAction(
      () => _auth.applyActionCode(code),
      timeoutMessage:
          'Confirming your email timed out. Check your connection and try again.',
      fallbackMessage:
          'This link is no longer valid. Request a new email and try again.',
    );
  }

  /// The signed-in user's email address, or null when nobody is signed in.
  String? get currentUserEmail => _auth.currentUser?.email?.trim();

  /// Reloads the signed-in user and reports whether their email is verified.
  ///
  /// A failed reload falls back to the cached flag rather than throwing, so a
  /// flaky connection never blocks a driver who has already verified.
  Future<bool> refreshEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException('Please sign in again to verify your email.');
    }
    try {
      await user.reload().timeout(firestoreTimeout);
    } catch (_) {
      // Fall through to the cached flag below.
    }
    return _auth.currentUser?.emailVerified ?? user.emailVerified;
  }

  /// Signs out the currently authenticated Firebase user.
  Future<void> signOut({Duration timeout = firestoreTimeout}) {
    return _executeAuthAction(
      () => _auth.signOut(),
      timeout: timeout,
      timeoutMessage:
          'Logging out timed out. Check your connection and try again.',
      fallbackMessage: 'Unable to log out right now. Please try again.',
    );
  }

  /// Returns `true` when an admin authorization document exists at
  /// `admins/{uid}` in Cloud Firestore.
  Future<bool> isAdmin(
    String uid, {
    Duration timeout = firestoreTimeout,
  }) async {
    final trimmedUid = uid.trim();
    if (trimmedUid.isEmpty) return false;
    try {
      final doc = await _firestore
          .collection(FirestoreConstants.adminsCollection)
          .doc(trimmedUid)
          .get()
          .timeout(timeout);
      return doc.exists;
    } on TimeoutException {
      throw const AuthException(
        'Verifying admin permissions timed out. Check your connection and try again.',
      );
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
      final snap = await userDoc.get().timeout(firestoreTimeout);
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
        await userDoc.set(profile.toMap()).timeout(firestoreTimeout);
      } else {
        await userDoc
            .update(<String, dynamic>{
              FirestoreConstants.fieldDisplayName: trimmedName,
              FirestoreConstants.fieldUpdatedAt: FieldValue.serverTimestamp(),
            })
            .timeout(firestoreTimeout);
      }
    } on AuthException {
      rethrow;
    } on TimeoutException {
      throw const AuthException(
        'Updating your name timed out. Check your connection and try again.',
      );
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
      await user.updateDisplayName(trimmedName).timeout(firestoreTimeout);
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
          .get()
          .timeout(firestoreTimeout);
      final raw = doc.data()?[FirestoreConstants.fieldDisplayName];
      return raw is String ? raw : null;
    } catch (_) {
      return null;
    }
  }

  /// Fetches `users/{uid}` profiles for each unique ID in [uids] using batched
  /// Firestore `whereIn` queries (up to 30 IDs per query), skipping any missing
  /// or unreadable documents.
  Future<Map<String, UserModel>> getUserProfilesByIds(
    Iterable<String> uids,
  ) async {
    final uniqueIds = uids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList(growable: false);
    if (uniqueIds.isEmpty) {
      return const <String, UserModel>{};
    }

    final chunks = <List<String>>[
      for (var start = 0; start < uniqueIds.length; start += _maxWhereInIds)
        uniqueIds.sublist(
          start,
          start + _maxWhereInIds > uniqueIds.length
              ? uniqueIds.length
              : start + _maxWhereInIds,
        ),
    ];

    final profiles = <String, UserModel>{};
    await Future.wait(
      chunks.map((chunk) async {
        try {
          final snapshot = await _firestore
              .collection(FirestoreConstants.usersCollection)
              .where(FieldPath.documentId, whereIn: chunk)
              .get()
              .timeout(firestoreTimeout);
          profiles.addEntries(
            parseDocuments(
              snapshot.docs,
              (doc) => MapEntry(doc.id, UserModel.fromMap(doc.data())),
            ),
          );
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
      await user.updateDisplayName(displayName).timeout(firestoreTimeout);
    } catch (_) {
      // Non-critical Auth profile update: Firestore users/{uid} remains the
      // primary user profile record and successful Auth registration stands.
    }
  }

  Future<void> _executeAuthAction(
    Future<void> Function() action, {
    required String timeoutMessage,
    required String fallbackMessage,
    Duration timeout = firestoreTimeout,
  }) async {
    try {
      await action().timeout(timeout);
    } on TimeoutException {
      throw AuthException(timeoutMessage);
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
      case 'expired-action-code':
        return 'This link has expired. Request a new email and try again.';
      case 'invalid-action-code':
        return 'This link is not valid. Request a new email and try again.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
