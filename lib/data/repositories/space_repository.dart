import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, kDebugMode, visibleForTesting;

import '../../core/constants/firestore_constants.dart';
import '../../core/utils/booking_utils.dart';
import '../models/model_parsing.dart';
import '../models/reservation_model.dart';
import '../models/space_model.dart';

/// Exception thrown by [SpaceRepository] with a user-readable error message.
class SpaceRepositoryException implements Exception {
  const SpaceRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Raw document payload returned by a Firestore query before model parsing.
@visibleForTesting
typedef RawSpaceDocument = ({String id, Map<String, dynamic> data});

/// Minimal transaction abstraction so production Firestore transactions and
/// deterministic tests execute the exact same deletion guard algorithm.
@visibleForTesting
abstract class SpaceTransaction {
  Future<Map<String, dynamic>?> get(String docPath);
  void delete(String docPath);
  void update(String docPath, Map<String, dynamic> data);
}

@visibleForTesting
typedef SpaceTransactionRunner = Future<T> Function<T>(
  Future<T> Function(SpaceTransaction tx) handler,
);

class _FirestoreSpaceTransaction implements SpaceTransaction {
  _FirestoreSpaceTransaction(this._tx, this._firestore);

  final Transaction _tx;
  final FirebaseFirestore _firestore;

  @override
  Future<Map<String, dynamic>?> get(String docPath) async {
    final snapshot = await _tx.get(_firestore.doc(docPath));
    final data = snapshot.data();
    if (!snapshot.exists || data == null) return null;
    return data;
  }

  @override
  void delete(String docPath) {
    _tx.delete(_firestore.doc(docPath));
  }

  @override
  void update(String docPath, Map<String, dynamic> data) {
    _tx.update(_firestore.doc(docPath), data);
  }
}

/// Repository for managing parking space records in Cloud Firestore under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
class SpaceRepository {
  SpaceRepository({
    FirebaseFirestore? firestore,
    @visibleForTesting DateTime Function()? now,
    @visibleForTesting
    Future<List<RawSpaceDocument>> Function(String collectionPath)? querySpaces,
    @visibleForTesting
    Future<String> Function(String collectionPath, Map<String, dynamic> data)?
    insertSpace,
    @visibleForTesting
    Future<List<String>> Function(
      String collectionPath,
      List<Map<String, dynamic>> entries,
    )?
    insertSpacesBatch,
    @visibleForTesting
    Future<void> Function(String docPath, Map<String, dynamic> updates)?
    updateSpace,
    @visibleForTesting
    Future<List<RawSpaceDocument>> Function(String areaId, String spaceId)?
    queryReservationsForSpace,
    @visibleForTesting SpaceTransactionRunner? runTransaction,
  }) : _firestoreOverride = firestore,
       _nowOverride = now,
       _querySpacesOverride = querySpaces,
       _insertSpaceOverride = insertSpace,
       _insertSpacesBatchOverride = insertSpacesBatch,
       _updateSpaceOverride = updateSpace,
       _queryReservationsForSpaceOverride = queryReservationsForSpace,
       _runTransactionOverride = runTransaction;

  static const Duration _operationTimeout = Duration(seconds: 10);
  // Reserve 1 operation per WriteBatch for syncing parking_areas.totalSpaces.
  static const int _maxBatchSize = 499;

  final FirebaseFirestore? _firestoreOverride;
  final DateTime Function()? _nowOverride;
  final Future<List<RawSpaceDocument>> Function(String collectionPath)?
  _querySpacesOverride;
  final Future<String> Function(
    String collectionPath,
    Map<String, dynamic> data,
  )?
  _insertSpaceOverride;
  final Future<List<String>> Function(
    String collectionPath,
    List<Map<String, dynamic>> entries,
  )?
  _insertSpacesBatchOverride;
  final Future<void> Function(String docPath, Map<String, dynamic> updates)?
  _updateSpaceOverride;
  final Future<List<RawSpaceDocument>> Function(String areaId, String spaceId)?
  _queryReservationsForSpaceOverride;
  final SpaceTransactionRunner? _runTransactionOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  DateTime _currentUtcTime() =>
      (_nowOverride?.call() ?? DateTime.now()).toUtc();

  /// Returns the Firestore subcollection path `parking_areas/{areaId}/spaces`.
  @visibleForTesting
  static String spacesCollectionPath(String areaId) =>
      '${FirestoreConstants.parkingAreasCollection}/$areaId/${FirestoreConstants.spacesSubcollection}';

  /// Returns the Firestore document path
  /// `parking_areas/{areaId}/spaces/{spaceId}`.
  static String spaceDocumentPath(String areaId, String spaceId) =>
      '${spacesCollectionPath(areaId)}/$spaceId';

  /// Returns `parking_areas/{areaId}/space_locks/{spaceId}`.
  @visibleForTesting
  static String spaceLockDocumentPath(String areaId, String spaceId) =>
      '${FirestoreConstants.parkingAreasCollection}/$areaId/${FirestoreConstants.spaceLocksSubcollection}/$spaceId';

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
    final collectionPath = spacesCollectionPath(normalizedAreaId);

    return _runOperation(normalizedAreaId, () async {
      final docs = await _fetchSpaces(normalizedAreaId, collectionPath);
      final spaces = <SpaceModel>[];
      for (final doc in docs) {
        try {
          spaces.add(SpaceModel.fromMap(doc.data, id: doc.id));
        } on FormatException catch (e) {
          if (kDebugMode) {
            debugPrint(
              'Skipping invalid space document $collectionPath/${doc.id}: $e',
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
    final collectionPath = spacesCollectionPath(normalizedAreaId);

    return _runOperation(normalizedAreaId, () async {
      final override = _querySpacesOverride;
      if (override != null) {
        final docs = await override(collectionPath);
        return docs.length;
      }

      final aggregate = await _spacesCollection(normalizedAreaId).count().get();
      return aggregate.count ?? 0;
    });
  }

  /// Creates a single [SpaceModel] with [SpaceStatus.free] under [areaId].
  Future<SpaceModel> createSpace({
    required String areaId,
    required String spaceNumber,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    final now = _currentUtcTime();
    final draft = SpaceModel(
      spaceNumber: spaceNumber,
      status: SpaceStatus.free,
      createdAt: now,
      updatedAt: now,
    );
    final collectionPath = spacesCollectionPath(normalizedAreaId);

    return _runOperation(normalizedAreaId, () async {
      final createdId = await _insertSingleSpace(
        normalizedAreaId,
        collectionPath,
        draft.toMap(),
        now,
      );
      return draft.copyWith(id: createdId);
    });
  }

  /// Creates multiple [SpaceModel] documents with [SpaceStatus.free] under
  /// [areaId] using batched writes.
  Future<List<SpaceModel>> createSpacesBatch({
    required String areaId,
    required List<String> spaceNumbers,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    if (spaceNumbers.isEmpty) {
      return const <SpaceModel>[];
    }

    final now = _currentUtcTime();
    final drafts = spaceNumbers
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
    final collectionPath = spacesCollectionPath(normalizedAreaId);

    return _runOperation(normalizedAreaId, () async {
      final createdIds = await _insertBatchSpaces(
        normalizedAreaId,
        collectionPath,
        entries,
        now,
      );
      if (createdIds.length != drafts.length) {
        throw const SpaceRepositoryException(
          'Created space count did not match batch input.',
        );
      }
      return List<SpaceModel>.generate(
        drafts.length,
        (index) => drafts[index].copyWith(id: createdIds[index]),
        growable: false,
      );
    });
  }

  /// Updates the operational [status] of [spaceId] under [areaId].
  Future<void> updateSpaceStatus({
    required String areaId,
    required String spaceId,
    required SpaceStatus status,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    final normalizedSpaceId = ModelParsing.validateNonEmpty(spaceId, 'spaceId');
    final now = _currentUtcTime();

    await _runOperation(normalizedAreaId, () {
      return _patchSpace(normalizedAreaId, normalizedSpaceId, <String, dynamic>{
        FirestoreConstants.fieldStatus: status.name,
        FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(now),
      });
    });
  }

  /// Updates the display [spaceNumber] of [spaceId] under [areaId].
  Future<void> updateSpaceNumber({
    required String areaId,
    required String spaceId,
    required String spaceNumber,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    final normalizedSpaceId = ModelParsing.validateNonEmpty(spaceId, 'spaceId');
    final normalizedNumber = ModelParsing.validateNonEmpty(
      spaceNumber,
      FirestoreConstants.fieldSpaceNumber,
    );
    final now = _currentUtcTime();

    await _runOperation(normalizedAreaId, () {
      return _patchSpace(normalizedAreaId, normalizedSpaceId, <String, dynamic>{
        FirestoreConstants.fieldSpaceNumber: normalizedNumber,
        FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(now),
      });
    });
  }

  /// Deletes [spaceId] under [areaId] when safe to remove, verifying inside
  /// a transaction that no active lock slots or non-terminal reservations exist
  /// and decrementing `parking_areas/{areaId}.totalSpaces` atomically.
  Future<void> deleteSpace({
    required String areaId,
    required String spaceId,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    final normalizedSpaceId = ModelParsing.validateNonEmpty(spaceId, 'spaceId');
    final spacePath = spaceDocumentPath(normalizedAreaId, normalizedSpaceId);
    final lockPath = spaceLockDocumentPath(normalizedAreaId, normalizedSpaceId);
    final areaPath =
        '${FirestoreConstants.parkingAreasCollection}/$normalizedAreaId';

    await _runOperation(normalizedAreaId, () async {
      final candidateReservations = await _fetchReservationsForSpace(
        normalizedAreaId,
        normalizedSpaceId,
      );

      await _executeTransaction<void>((tx) async {
        // Firestore transactions require all reads before any writes.
        final spaceData = await tx.get(spacePath);
        if (spaceData == null) {
          return;
        }
        if (spaceData[FirestoreConstants.fieldStatus] ==
            SpaceStatus.reserved.name) {
          throw const SpaceRepositoryException(
            'Cannot delete a reserved parking space.',
          );
        }

        final txNow = _currentUtcTime();
        final lockData = await tx.get(lockPath);
        if (lockData != null && _hasActiveLockSlot(lockData, txNow)) {
          throw const SpaceRepositoryException(
            'Cannot delete a parking space with active bookings or locks.',
          );
        }

        for (final candidate in candidateReservations) {
          final reservationPath =
              '${FirestoreConstants.reservationsCollection}/${candidate.id}';
          final reservationData = await tx.get(reservationPath);
          if (reservationData != null &&
              _isBlockingReservationForSpace(
                reservationData,
                areaId: normalizedAreaId,
                spaceId: normalizedSpaceId,
              )) {
            throw const SpaceRepositoryException(
              'Cannot delete a parking space with active bookings or locks.',
            );
          }
        }

        final areaData = await tx.get(areaPath);

        tx.delete(spacePath);
        if (areaData != null) {
          final currentTotal = areaData['totalSpaces'];
          final nextTotal = currentTotal is int && currentTotal > 0
              ? currentTotal - 1
              : 0;
          tx.update(areaPath, <String, dynamic>{
            'totalSpaces': nextTotal,
            FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(txNow),
          });
        }
      });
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
          'Firestore ${spacesCollectionPath(areaId)} '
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

  Future<List<RawSpaceDocument>> _fetchSpaces(
    String areaId,
    String collectionPath,
  ) async {
    final override = _querySpacesOverride;
    if (override != null) {
      return override(collectionPath);
    }

    final snapshot = await _spacesCollection(areaId)
        .orderBy(FirestoreConstants.fieldSpaceNumber)
        .get();

    return snapshot.docs
        .map((doc) => (id: doc.id, data: doc.data()))
        .toList(growable: false);
  }

  Future<String> _insertSingleSpace(
    String areaId,
    String collectionPath,
    Map<String, dynamic> data,
    DateTime now,
  ) async {
    final override = _insertSpaceOverride;
    if (override != null) {
      return override(collectionPath, data);
    }

    final docRef = _spacesCollection(areaId).doc();
    final batch = _firestore.batch()
      ..set(docRef, data)
      ..update(_areaDocument(areaId), <String, dynamic>{
        'totalSpaces': FieldValue.increment(1),
        FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(now),
      });
    await batch.commit();
    return docRef.id;
  }

  Future<List<String>> _insertBatchSpaces(
    String areaId,
    String collectionPath,
    List<Map<String, dynamic>> entries,
    DateTime now,
  ) async {
    final override = _insertSpacesBatchOverride;
    if (override != null) {
      return override(collectionPath, entries);
    }

    final collection = _spacesCollection(areaId);
    final areaRef = _areaDocument(areaId);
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

    return createdIds;
  }

  Future<void> _patchSpace(
    String areaId,
    String spaceId,
    Map<String, dynamic> updates,
  ) async {
    final override = _updateSpaceOverride;
    if (override != null) {
      return override(spaceDocumentPath(areaId, spaceId), updates);
    }

    await _spacesCollection(areaId).doc(spaceId).update(updates);
  }

  Future<T> _executeTransaction<T>(
    Future<T> Function(SpaceTransaction tx) handler,
  ) {
    final override = _runTransactionOverride;
    if (override != null) {
      return override<T>(handler);
    }
    return _firestore.runTransaction<T>(
      (tx) => handler(_FirestoreSpaceTransaction(tx, _firestore)),
    );
  }

  Future<List<RawSpaceDocument>> _fetchReservationsForSpace(
    String areaId,
    String spaceId,
  ) async {
    final override = _queryReservationsForSpaceOverride;
    if (override != null) {
      return override(areaId, spaceId);
    }

    final snapshot = await _firestore
        .collection(FirestoreConstants.reservationsCollection)
        .where(FirestoreConstants.fieldSpaceId, isEqualTo: spaceId)
        .get();

    return snapshot.docs
        .map((doc) => (id: doc.id, data: doc.data()))
        .toList(growable: false);
  }

  bool _hasActiveLockSlot(Map<String, dynamic> lockData, DateTime now) {
    final rawSlots = lockData[FirestoreConstants.fieldActiveSlots];
    if (rawSlots is! List) return false;
    for (final entry in rawSlots) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final startTime = ModelParsing.requireTimestamp(
          entry,
          FirestoreConstants.fieldStartTime,
        );
        final endTime = ModelParsing.requireTimestamp(
          entry,
          FirestoreConstants.fieldEndTime,
        );
        if (endTime.isAfter(startTime) && endTime.isAfter(now)) {
          return true;
        }
      } on FormatException {
        // Ignore malformed lock entries instead of permanently locking deletion.
      }
    }
    return false;
  }

  bool _isBlockingReservationForSpace(
    Map<String, dynamic> data, {
    required String areaId,
    required String spaceId,
  }) {
    if (data[FirestoreConstants.fieldParkingAreaId] != areaId ||
        data[FirestoreConstants.fieldSpaceId] != spaceId) {
      return false;
    }
    try {
      final status = ReservationStatus.fromValue(
        data[FirestoreConstants.fieldStatus],
      );
      return BookingUtils.reservationBlocksAvailability(status);
    } on FormatException {
      return false;
    }
  }
}
