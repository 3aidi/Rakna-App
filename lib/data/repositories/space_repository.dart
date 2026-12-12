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

/// Repository for managing parking space records in Cloud Firestore under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
class SpaceRepository {
  SpaceRepository({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  static const Duration _operationTimeout = Duration(seconds: 10);
  // Reserve 1 operation per WriteBatch for syncing parking_areas.totalSpaces.
  static const int _maxBatchSize = 499;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> _spacesCollection(String areaId) {
    return _firestore
        .collection(FirestoreConstants.parkingAreasCollection)
        .doc(areaId)
        .collection(FirestoreConstants.spacesSubcollection);
  }

  DocumentReference<Map<String, dynamic>> _areaDocument(String areaId) {
    return _firestore
        .collection(FirestoreConstants.parkingAreasCollection)
        .doc(areaId);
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

  /// Creates multiple [SpaceModel] documents with [SpaceStatus.free] under
  /// [areaId] using batched writes.
  ///
  /// Rejects the entire batch before writing anything if [spaceNumbers]
  /// contains case-insensitive duplicates or collides with any existing space
  /// number under [areaId].
  Future<List<SpaceModel>> createSpacesBatch({
    required String areaId,
    required List<String> spaceNumbers,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    if (spaceNumbers.isEmpty) {
      return const <SpaceModel>[];
    }

    final normalizedNumbers = <String>[];
    final seenInBatch = <String>{};
    final batchDuplicates = <String>[];
    for (final rawNumber in spaceNumbers) {
      final normalized = ModelParsing.validateNonEmpty(
        rawNumber,
        FirestoreConstants.fieldSpaceNumber,
      );
      if (!seenInBatch.add(normalized.toLowerCase())) {
        batchDuplicates.add(normalized);
      }
      normalizedNumbers.add(normalized);
    }

    if (batchDuplicates.isNotEmpty) {
      final preview = batchDuplicates.toSet().take(5).join(', ');
      throw SpaceRepositoryException(
        'Batch contains duplicate space numbers: $preview.',
      );
    }

    final now = DateTime.now().toUtc();
    final drafts = normalizedNumbers
        .map(
          (number) => SpaceModel(
            spaceNumber: number,
            status: SpaceStatus.free,
            createdAt: now,
            updatedAt: now,
          ),
        )
        .toList(growable: false);
    final entries = drafts
        .map((space) => space.toMap())
        .toList(growable: false);

    return _runOperation(normalizedAreaId, () async {
      final collection = _spacesCollection(normalizedAreaId);
      final existingSnapshot = await collection.get();
      final existingKeys = <String>{};
      for (final doc in existingSnapshot.docs) {
        final existingNumber = doc.data()[FirestoreConstants.fieldSpaceNumber];
        if (existingNumber is String && existingNumber.trim().isNotEmpty) {
          existingKeys.add(existingNumber.trim().toLowerCase());
        }
      }

      final conflicts = normalizedNumbers
          .where((number) => existingKeys.contains(number.toLowerCase()))
          .toList(growable: false);
      if (conflicts.isNotEmpty) {
        final preview = conflicts.length <= 5
            ? conflicts.join(', ')
            : '${conflicts.take(5).join(', ')} (+${conflicts.length - 5} more)';
        throw SpaceRepositoryException(
          'Space numbers already exist in this area: $preview.',
        );
      }

      final areaRef = _areaDocument(normalizedAreaId);
      final createdIds = <String>[];

      for (var start = 0; start < entries.length; start += _maxBatchSize) {
        final end = (start + _maxBatchSize > entries.length)
            ? entries.length
            : start + _maxBatchSize;
        final chunkCount = end - start;
        final batch = _firestore.batch();
        for (var i = start; i < end; i++) {
          final docRef = collection.doc();
          createdIds.add(docRef.id);
          batch.set(docRef, entries[i]);
        }
        batch.update(areaRef, <String, dynamic>{
          'totalSpaces': FieldValue.increment(chunkCount),
          FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(now),
        });
        await batch.commit();
      }

      return List<SpaceModel>.generate(
        drafts.length,
        (index) => drafts[index].copyWith(id: createdIds[index]),
        growable: false,
      );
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
