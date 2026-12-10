import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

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

  DocumentReference<Map<String, dynamic>> _spaceLockDocument(
    String areaId,
    String spaceId,
  ) {
    return _areaDocument(areaId)
        .collection(FirestoreConstants.spaceLocksSubcollection)
        .doc(spaceId);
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

  /// Creates a single [SpaceModel] with [SpaceStatus.free] under [areaId].
  Future<SpaceModel> createSpace({
    required String areaId,
    required String spaceNumber,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    final now = DateTime.now().toUtc();
    final draft = SpaceModel(
      spaceNumber: spaceNumber,
      status: SpaceStatus.free,
      createdAt: now,
      updatedAt: now,
    );

    return _runOperation(normalizedAreaId, () async {
      final docRef = _spacesCollection(normalizedAreaId).doc();
      final batch = _firestore.batch()
        ..set(docRef, draft.toMap())
        ..update(_areaDocument(normalizedAreaId), <String, dynamic>{
          'totalSpaces': FieldValue.increment(1),
          FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(now),
        });
      await batch.commit();
      return draft.copyWith(id: docRef.id);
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

    final now = DateTime.now().toUtc();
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

    return _runOperation(normalizedAreaId, () async {
      final collection = _spacesCollection(normalizedAreaId);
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

  /// Updates the operational [status] of [spaceId] under [areaId].
  Future<void> updateSpaceStatus({
    required String areaId,
    required String spaceId,
    required SpaceStatus status,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    final normalizedSpaceId = ModelParsing.validateNonEmpty(spaceId, 'spaceId');
    final now = DateTime.now().toUtc();

    await _runOperation(normalizedAreaId, () {
      return _spacesCollection(normalizedAreaId)
          .doc(normalizedSpaceId)
          .update(<String, dynamic>{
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
    final now = DateTime.now().toUtc();

    await _runOperation(normalizedAreaId, () {
      return _spacesCollection(normalizedAreaId)
          .doc(normalizedSpaceId)
          .update(<String, dynamic>{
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
    final spaceRef = _spacesCollection(normalizedAreaId).doc(normalizedSpaceId);
    final lockRef = _spaceLockDocument(normalizedAreaId, normalizedSpaceId);
    final areaRef = _areaDocument(normalizedAreaId);

    await _runOperation(normalizedAreaId, () async {
      final candidateReservations = await _firestore
          .collection(FirestoreConstants.reservationsCollection)
          .where(FirestoreConstants.fieldSpaceId, isEqualTo: normalizedSpaceId)
          .get();

      await _firestore.runTransaction<void>((tx) async {
        // Firestore transactions require all reads before any writes.
        final spaceSnap = await tx.get(spaceRef);
        final spaceData = spaceSnap.data();
        if (!spaceSnap.exists || spaceData == null) {
          return;
        }
        if (spaceData[FirestoreConstants.fieldStatus] ==
            SpaceStatus.reserved.name) {
          throw const SpaceRepositoryException(
            'Cannot delete a reserved parking space.',
          );
        }

        final txNow = DateTime.now().toUtc();
        final lockSnap = await tx.get(lockRef);
        final lockData = lockSnap.data();
        if (lockSnap.exists &&
            lockData != null &&
            _hasActiveLockSlot(lockData, txNow)) {
          throw const SpaceRepositoryException(
            'Cannot delete a parking space with active bookings or locks.',
          );
        }

        for (final candidate in candidateReservations.docs) {
          final reservationSnap = await tx.get(candidate.reference);
          final reservationData = reservationSnap.data();
          if (reservationSnap.exists &&
              reservationData != null &&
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

        final areaSnap = await tx.get(areaRef);
        final areaData = areaSnap.data();

        tx.delete(spaceRef);
        if (areaSnap.exists && areaData != null) {
          final currentTotal = areaData['totalSpaces'];
          final nextTotal = currentTotal is int && currentTotal > 0
              ? currentTotal - 1
              : 0;
          tx.update(areaRef, <String, dynamic>{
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
