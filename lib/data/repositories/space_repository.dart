import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/firestore_constants.dart';
import '../models/model_parsing.dart';
import '../models/space_model.dart';

/// Exception thrown by [SpaceRepository] with a user-readable error message.
class SpaceRepositoryException implements Exception {
  const SpaceRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository for reading parking space records in Cloud Firestore under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
class SpaceRepository {
  SpaceRepository({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  static const Duration _operationTimeout = Duration(seconds: 10);

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _spacesCollection(String areaId) {
    return _firestore
        .collection(FirestoreConstants.parkingAreasCollection)
        .doc(areaId)
        .collection(FirestoreConstants.spacesSubcollection);
  }

  /// Returns all [SpaceModel] records belonging to [areaId].
  Future<List<SpaceModel>> getSpacesForArea(String areaId) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');

    return _runOperation(normalizedAreaId, () async {
      final snapshot = await _spacesCollection(normalizedAreaId)
          .orderBy(FirestoreConstants.fieldSpaceNumber)
          .get();

      final spaces = <SpaceModel>[];
      for (final doc in snapshot.docs) {
        try {
          spaces.add(SpaceModel.fromMap(doc.data(), id: doc.id));
        } on FormatException catch (e) {
          if (kDebugMode) {
            debugPrint(
              'Skipping invalid space document '
              '${FirestoreConstants.parkingAreasCollection}/$normalizedAreaId/'
              '${FirestoreConstants.spacesSubcollection}/${doc.id}: $e',
            );
          }
        }
      }
      return spaces;
    });
  }

  /// Returns the current count of space documents under [areaId] using a
  /// lightweight Firestore `count()` aggregation query.
  Future<int> getSpaceCountForArea(String areaId) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');

    return _runOperation(normalizedAreaId, () async {
      final aggregate = await _spacesCollection(normalizedAreaId).count().get();
      return aggregate.count ?? 0;
    });
  }

  Future<T> _runOperation<T>(String areaId, Future<T> Function() action) async {
    try {
      return await action().timeout(_operationTimeout);
    } on SpaceRepositoryException {
      rethrow;
    } on TimeoutException {
      throw const SpaceRepositoryException(
        'Parking space request timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.parkingAreasCollection}/$areaId/'
          '${FirestoreConstants.spacesSubcollection} '
          'error [${e.code}]: ${e.message}',
        );
      }
      throw SpaceRepositoryException(_mapFirestoreError(e.code));
    } catch (_) {
      throw const SpaceRepositoryException(
        'Could not complete the parking space operation right now.',
      );
    }
  }

  String _mapFirestoreError(String code) {
    switch (code) {
      case 'unavailable':
        return 'Cannot reach parking service right now. Check your connection and try again.';
      case 'deadline-exceeded':
        return 'Parking space request timed out. Please try again.';
      case 'permission-denied':
        return 'You do not have permission to manage parking spaces.';
      case 'unauthenticated':
        return 'Please sign in again to manage parking spaces.';
      case 'not-found':
        return 'Parking space was not found.';
      case 'failed-precondition':
        return 'Parking space operation could not be completed due to a database precondition.';
      default:
        return 'Could not complete the parking space operation right now.';
    }
  }
}
