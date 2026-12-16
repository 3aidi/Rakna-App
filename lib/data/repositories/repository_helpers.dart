// Shared plumbing for every repository: one timeout, one exception base
// class, Firestore error-code mapping, tolerant document parsing, and the
// guard wrapper that turns raw Firebase failures into user-readable
// messages. Keeps each repository focused on its own queries.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

/// Shared timeout for Firestore operations across repositories.
/// Firestore calls can hang for a long time on a dead connection instead
/// of failing, so every operation is capped at 10 seconds and the user
/// gets a "timed out, try again" message rather than an endless spinner.
/// Note a timeout does not cancel the underlying request; it only stops
/// the app waiting for it.
const Duration firestoreTimeout = Duration(seconds: 10);

/// Base class for repository exceptions carrying a user-readable message.
/// Concrete subclasses keep their existing names so UI `on XException`
/// catch clauses keep working unchanged.
/// The UI only ever shows [message], never raw Firebase error text, so
/// internal codes/details do not leak to the user.
class RepositoryException implements Exception {
  const RepositoryException(this.message);

  /// User-readable explanation, safe to show in a snackbar/dialog.
  final String message;

  @override
  /// Makes accidental `'$exception'` interpolation show the clean message.
  String toString() => message;
}

/// Maps a Firestore error [code] to a user-readable message. Callers pass
/// their exact per-repository wording; [extra] covers repository-specific
/// codes (e.g. `not-found`, `aborted`) checked before the common ones.
///
/// Translates machine codes into sentences: `unavailable` = backend or
/// network unreachable, `deadline-exceeded` = server-side timeout,
/// `permission-denied` = security rules rejected the request,
/// `unauthenticated` = no/expired sign-in. Unknown codes fall back to the
/// caller's generic message. Wording is passed in per repository so each
/// screen speaks about its own feature ("parking areas", "reservation").
String mapFirestoreError(
  String code, {
  required String unavailable,
  required String timeout,
  required String permission,
  required String unauthenticated,
  required String fallback,
  Map<String, String> extra = const <String, String>{},
}) {
  // Repository-specific codes win over the shared defaults.
  return extra[code] ??
      switch (code) {
        'unavailable' => unavailable,
        'deadline-exceeded' => timeout,
        'permission-denied' => permission,
        'unauthenticated' => unauthenticated,
        _ => fallback,
      };
}

/// Parses query [docs] with [parse], skipping malformed documents instead
/// of failing the whole load (existing behaviour in every repository).
/// [where] optionally filters parsed values (e.g. active areas only).
///
/// Resilience choice: one corrupt/legacy document must not blank a whole
/// list screen, so a document whose fields fail the model's strict casts
/// is skipped (and logged in debug builds) while the rest still load.
List<T> parseDocuments<T>(
  Iterable<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  T Function(QueryDocumentSnapshot<Map<String, dynamic>> doc) parse, {
  bool Function(T value)? where,
}) {
  final results = <T>[];
  for (final doc in docs) {
    try {
      final value = parse(doc);
      if (where == null || where(value)) results.add(value);
      // Malformed document: skip it, keep loading the others.
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Skipping malformed document ${doc.id}: $e');
      }
    }
  }
  return results;
}

/// Runs a Firestore [operation] with the shared timeout and the standard
/// error ladder every repository previously hand-wrote per method:
/// repository/argument errors rethrow, timeouts and Firebase errors map to
/// [wrap]ped messages, anything else becomes [fallbackMessage].
///
/// The catch order is the point: an already-friendly [RepositoryException]
/// (thrown deliberately by repository logic, e.g. a booking conflict) and
/// an [ArgumentError] (programmer/input error) pass through unwrapped so
/// their precise meaning survives; only infrastructure failures (timeout,
/// Firebase, anything unexpected) are converted via [wrap] into the
/// repository's own exception type. Raw errors are logged in debug only.
Future<T> guardFirestore<T>(
  Future<T> Function() operation, {
  required RepositoryException Function(String message) wrap,
  required String timeoutMessage,
  required String fallbackMessage,
  required String Function(String code) mapError,
  String? debugScope,
}) async {
  try {
    // Cap the wait; see [firestoreTimeout] for why this exists.
    return await operation().timeout(firestoreTimeout);
    // Already a user-readable repository error: do not re-wrap it.
  } on RepositoryException {
    rethrow;
    // Invalid input is a caller bug, not a backend failure: keep it exact.
  } on ArgumentError {
    rethrow;
  } on TimeoutException {
    throw wrap(timeoutMessage);
  } on FirebaseException catch (e) {
    if (kDebugMode) {
      debugPrint('Firestore $debugScope error [${e.code}]: ${e.message}');
    }
    throw wrap(mapError(e.code));
    // Unknown failure: show the generic message, hide internals.
  } catch (_) {
    throw wrap(fallbackMessage);
  }
}
