import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

/// Shared timeout for every repository operation.
const Duration repositoryTimeout = Duration(seconds: 10);

/// Maps a Firestore error [code] to a user-readable message.
///
/// Each repository passes its own wording so messages stay exactly as they
/// were before this helper existed; codes without a specific message fall
/// back to [fallback].
String mapFirestoreError(
  String code, {
  required String unavailable,
  required String permissionDenied,
  required String unauthenticated,
  required String fallback,
  String? deadlineExceeded,
  String? notFound,
  String? failedPrecondition,
  String? aborted,
}) {
  switch (code) {
    case 'unavailable':
      return unavailable;
    case 'deadline-exceeded':
      return deadlineExceeded ?? fallback;
    case 'permission-denied':
      return permissionDenied;
    case 'unauthenticated':
      return unauthenticated;
    case 'not-found':
      return notFound ?? fallback;
    case 'failed-precondition':
      return failedPrecondition ?? fallback;
    case 'aborted':
      return aborted ?? fallback;
    default:
      return fallback;
  }
}

/// Extracts typed models from [docs], skipping malformed documents instead
/// of failing the whole query.
///
/// With `withConverter`, a malformed document throws when [QueryDocumentSnapshot.data]
/// is called, so the try/catch here preserves the previous skip-malformed
/// behaviour of the hand-written parse loops.
List<T> parseDocsSkippingMalformed<T>(
  Iterable<QueryDocumentSnapshot<T>> docs, {
  String? debugLabel,
}) {
  final results = <T>[];
  for (final doc in docs) {
    try {
      results.add(doc.data());
    } catch (e) {
      if (kDebugMode && debugLabel != null) {
        debugPrint('Skipping malformed $debugLabel ${doc.id}: $e');
      }
    }
  }
  return results;
}

/// Logs a Firestore error in debug mode, matching the previous per-repository
/// debug output shape.
void debugLogFirestoreError(String scope, FirebaseException e) {
  if (kDebugMode) {
    debugPrint('Firestore $scope error [${e.code}]: ${e.message}');
  }
}
