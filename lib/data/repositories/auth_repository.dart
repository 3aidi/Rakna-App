// All identity operations for both apps: Firebase Auth (register, sign in,
// password reset, email verification, sign out) plus the matching profile
// documents in Firestore `users/{uid}` and the admin check against
// `admins/{uid}`. Screens never call FirebaseAuth/Firestore directly.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/firestore_constants.dart';
import '../models/user_model.dart';
import 'repository_helpers.dart';

/// Exception thrown by [AuthRepository] with a user-friendly error message.
/// Every failure leaves this repository as an [AuthException] whose message
/// is safe to show; raw Firebase codes are translated, never displayed.
class AuthException extends RepositoryException {
  const AuthException(super.message);
}

/// Repository handling Firebase Authentication and user profile persistence.
/// Two systems are involved and they are not transactional with each
/// other: Firebase Auth owns the account (email, password, verified flag),
/// Firestore holds the display profile. Methods below are explicit about
/// which side is authoritative and what happens if only one succeeds.
class AuthRepository {
  /// Firestore `whereIn` accepts at most 30 values per query, so bulk
  /// profile lookups are chunked to this size.
  static const int _maxWhereInIds = 30;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Registers a new user with [email] and [password], then sets their
  /// display name to [name] and saves their Firestore profile.
  ///
  /// Order matters: the Auth account is created first, then the
  /// `users/{uid}` profile. If the profile write fails the account still
  /// exists, so the error message tells the user to sign in rather than
  /// register again (re-registering would hit "email already in use").
  /// The Auth display-name sync is best-effort and runs alongside the
  /// profile write; Firestore is the profile source of truth. Sending the
  /// verification email is a separate step driven by the caller, and
  /// booking (not sign-in or browsing) is gated on a verified email.
  Future<void> registerWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    late final User user;
    try {
      // Step 1: create the Auth account (email + password live in Auth).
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
  /// Thin wrapper: shared timeout and error translation via
  /// [_executeAuthAction]. A successful sign-in does not require a
  /// verified email; verification only gates booking.
  Future<void> signIn({required String email, required String password}) {
    return _executeAuthAction(
      () => _auth.signInWithEmailAndPassword(email: email, password: password),
      timeoutMessage: 'Sign in timed out. Check your connection and try again.',
      fallbackMessage: 'Unable to sign in right now. Please try again.',
    );
  }

  /// Sends a password reset email to [email].
  /// Firebase sends the email and hosts the reset page; the app never
  /// sees or handles the new password.
  Future<void> sendPasswordReset({required String email}) {
    return _executeAuthAction(
      () => _auth.sendPasswordResetEmail(email: email),
      timeoutMessage: 'Password reset request timed out. Check your connection and try again.',
      fallbackMessage:
          'Unable to send password reset email right now. Please try again.',
    );
  }

  /// Email of the currently signed-in user, if any.
  /// Synchronous read of the locally cached Auth user; null when signed
  /// out. Used to show which address a verification email went to.
  String? get currentUserEmail => _auth.currentUser?.email;

  /// Sends a verification email to the currently signed-in user.
  /// Firebase emails a link; clicking it flips `emailVerified` on the
  /// Auth account server-side. Throws [AuthException] if nobody is
  /// signed in, since there is no account to verify.
  Future<void> sendEmailVerification() {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Please sign in again to verify your email.',
      );
    }
    return _executeAuthAction(
      () => user.sendEmailVerification(),
      timeoutMessage:
          'Sending the verification email timed out. Check your connection and try again.',
      fallbackMessage:
          'Unable to send the verification email right now. Please try again.',
    );
  }

  /// Reloads the currently signed-in user and returns whether their email
  /// address is now verified.
  ///
  /// The cached local user still shows the old `emailVerified` value
  /// after the user clicks the link in their inbox, so [User.reload]
  /// re-fetches the account from Firebase before reading the flag. This
  /// is the check behind the booking gate: unverified users may browse
  /// and sign in, but must verify before they can reserve a space.
  Future<bool> reloadAndCheckEmailVerified() async {
    final user = _auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Please sign in again to verify your email.',
      );
    }
    await _executeAuthAction(
      () => user.reload(),
      timeoutMessage:
          'Checking your verification timed out. Check your connection and try again.',
      fallbackMessage:
          'Unable to check your verification right now. Please try again.',
    );
    // Re-read currentUser after reload: it now holds the fresh flag.
    return _auth.currentUser?.emailVerified ?? false;
  }

  /// Signs out the currently authenticated Firebase user.
  /// [timeout] is overridable so app-startup/session flows can fail faster
  /// than the shared default if they need to.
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
  ///
  /// Admin rights are granted by creating that document (done manually in
  /// the Firebase console), never by a field on the user's own profile,
  /// so users cannot promote themselves. Mere existence counts; the
  /// document needs no contents.
  ///
  /// Crucial distinction: `false` means definitively not an admin (empty
  /// uid, or the document does not exist), while a timeout/network/
  /// permission failure THROWS. Callers must not treat "could not check"
  /// as "not admin" — that would log a real admin out on a flaky
  /// connection — nor as "is admin", which would be a security hole.
  Future<bool> isAdmin(
    String uid, {
    Duration timeout = firestoreTimeout,
  }) async {
    final trimmedUid = uid.trim();
    // No uid can never be an admin: a definitive false, no query needed.
    if (trimmedUid.isEmpty) return false;
    try {
      final doc = await _firestore
          .collection(FirestoreConstants.adminsCollection)
          .doc(trimmedUid)
          .get()
          .timeout(timeout);
      return doc.exists;
      // Transient failure: throw, do NOT return false (see doc above).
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
  ///
  /// Firestore is written first and is authoritative; the Auth copy is
  /// synced afterwards and its failure is ignored. If the profile
  /// document is missing (e.g. registration's profile write failed), it
  /// is recreated here, so editing the name also self-heals the profile.
  /// Returns the trimmed name actually saved. Validates non-empty and at
  /// most 80 characters before touching the backend.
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

      // Missing profile: recreate the full document instead of updating.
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
        // Existing profile: patch only name + updatedAt (server clock, so
        // device clock skew cannot corrupt the timestamp).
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

    // Best-effort Auth sync; Firestore already saved, so ignore failure.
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
  ///
  /// Display-only helper, so every failure (missing doc, offline, bad
  /// data) quietly returns null and the caller falls back to a generic
  /// greeting instead of showing an error for a cosmetic detail.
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
  ///
  /// Used to resolve driver names for lists of reservations without one
  /// query per row: ids are de-duplicated, split into `whereIn` chunks of
  /// at most [_maxWhereInIds] (Firestore's limit), and fetched in
  /// parallel. Best-effort per chunk — a failed chunk just leaves those
  /// profiles missing from the returned map, keyed by uid.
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

    // Split into whereIn-sized chunks (Firestore caps whereIn at 30).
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

  /// Syncs the Auth display name, swallowing all failures: the Firestore
  /// profile is authoritative and registration must not fail over this.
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

  /// Shared runner for Auth calls: applies the timeout and translates
  /// [FirebaseAuthException] codes into readable [AuthException]s, so
  /// each public method only supplies its own wording.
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

  /// Translates Firebase Auth error codes into sentences a user can act
  /// on. Note `invalid-credential` deliberately does not reveal whether
  /// the email or the password was wrong, so accounts cannot be probed.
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
