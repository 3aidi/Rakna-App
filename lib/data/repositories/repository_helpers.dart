import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

/// Shared timeout for Firestore operations across repositories.
const Duration firestoreTimeout = Duration(seconds: 10);

/// Base class for repository exceptions carrying a user-readable message.
/// Concrete subclasses keep their existing names so UI `on XException`
/// catch clauses keep working unchanged.
class RepositoryException implements Exception {
  const RepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Maps a Firestore error [code] to a user-readable message. Callers pass
/// their exact per-repository wording; [extra] covers repository-specific
/// codes (e.g. `not-found`, `aborted`) checked before the common ones.
String mapFirestoreError(
  String code, {
  required String unavailable,
  required String timeout,
  required String permission,
  required String unauthenticated,
  required String fallback,
  Map<String, String> extra = const <String, String>{},
}) {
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
Future<T> guardFirestore<T>(
  Future<T> Function() operation, {
  required RepositoryException Function(String message) wrap,
  required String timeoutMessage,
  required String fallbackMessage,
  required String Function(String code) mapError,
  String? debugScope,
}) async {
  try {
    return await operation().timeout(firestoreTimeout);
  } on RepositoryException {
    rethrow;
  } on ArgumentError {
    rethrow;
  } on TimeoutException {
    throw wrap(timeoutMessage);
  } on FirebaseException catch (e) {
    if (kDebugMode) {
      debugPrint('Firestore $debugScope error [${e.code}]: ${e.message}');
    }
    throw wrap(mapError(e.code));
  } catch (_) {
    throw wrap(fallbackMessage);
  }
}
