import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, kDebugMode, visibleForTesting;

import '../../core/constants/firestore_constants.dart';
import '../../core/utils/booking_utils.dart';
import '../models/area_model.dart';
import '../models/model_parsing.dart';
import '../models/reservation_model.dart';
import '../models/space_model.dart';
import 'space_repository.dart';

/// Exception thrown by [ReservationRepository] with a user-readable message.
class ReservationRepositoryException implements Exception {
  const ReservationRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Exception thrown when another user reserves the same space for an
/// overlapping time window before this booking finishes committing.
class ReservationConflictException extends ReservationRepositoryException {
  const ReservationConflictException([
    super.message = 'This space was just booked for an overlapping time. Please choose another space or time.',
  ]);
}

/// Raw document payload returned by a Firestore query before model parsing.
@visibleForTesting
typedef RawReservationDocument = ({String id, Map<String, dynamic> data});

/// Availability breakdown for a parking area across a requested interval.
class SpaceAvailabilitySnapshot {
  const SpaceAvailabilitySnapshot({
    required this.spaces,
    required this.takenSpaceIds,
    required this.startTime,
    required this.endTime,
  });

  final List<SpaceModel> spaces;
  final Set<String> takenSpaceIds;
  final DateTime startTime;
  final DateTime endTime;

  List<SpaceModel> get availableSpaces => spaces
      .where((space) => space.id != null && !takenSpaceIds.contains(space.id))
      .toList(growable: false);

  int get totalCount => spaces.length;
  int get availableCount => availableSpaces.length;
  bool get hasAvailableSpaces => availableCount > 0;
}

/// Minimal transaction abstraction so production Firestore transactions and
/// deterministic concurrency tests execute the exact same booking algorithm.
@visibleForTesting
abstract class ReservationTransaction {
  Future<Map<String, dynamic>?> get(String docPath);
  void set(String docPath, Map<String, dynamic> data);
  void update(String docPath, Map<String, dynamic> data);
}

@visibleForTesting
typedef ReservationTransactionRunner = Future<T> Function<T>(
  Future<T> Function(ReservationTransaction tx) handler,
);

class _FirestoreReservationTransaction implements ReservationTransaction {
  _FirestoreReservationTransaction(this._tx, this._firestore);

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
  void set(String docPath, Map<String, dynamic> data) {
    _tx.set(_firestore.doc(docPath), data);
  }

  @override
  void update(String docPath, Map<String, dynamic> data) {
    _tx.update(_firestore.doc(docPath), data);
  }
}

/// Repository handling availability lookup, concurrency-safe booking creation,
/// driver booking history, and cancellation in Cloud Firestore.
class ReservationRepository {
  ReservationRepository({
    FirebaseFirestore? firestore,
    SpaceRepository? spaceRepository,
    @visibleForTesting DateTime Function()? now,
    @visibleForTesting String Function()? generateReservationId,
    @visibleForTesting
    Future<List<RawReservationDocument>> Function(String lockCollectionPath)?
    querySpaceLocks,
    @visibleForTesting
    Future<List<RawReservationDocument>> Function(String driverId)?
    queryDriverReservations,
    @visibleForTesting ReservationTransactionRunner? runTransaction,
  }) : _firestoreOverride = firestore,
       _spaceRepositoryOverride = spaceRepository,
       _nowOverride = now,
       _generateIdOverride = generateReservationId,
       _querySpaceLocksOverride = querySpaceLocks,
       _queryDriverReservationsOverride = queryDriverReservations,
       _runTransactionOverride = runTransaction;

  static const Duration _operationTimeout = Duration(seconds: 10);
  static const Duration _submitPastTolerance = Duration(minutes: 2);

  final FirebaseFirestore? _firestoreOverride;
  final SpaceRepository? _spaceRepositoryOverride;
  final DateTime Function()? _nowOverride;
  final String Function()? _generateIdOverride;
  final Future<List<RawReservationDocument>> Function(
    String lockCollectionPath,
  )?
  _querySpaceLocksOverride;
  final Future<List<RawReservationDocument>> Function(String driverId)?
  _queryDriverReservationsOverride;
  final ReservationTransactionRunner? _runTransactionOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  SpaceRepository get _spaceRepository =>
      _spaceRepositoryOverride ?? SpaceRepository(firestore: _firestore);

  DateTime _currentUtcTime() =>
      (_nowOverride?.call() ?? DateTime.now()).toUtc();

  String _nextReservationId() {
    final override = _generateIdOverride;
    if (override != null) {
      return override();
    }
    return _firestore
        .collection(FirestoreConstants.reservationsCollection)
        .doc()
        .id;
  }

  /// Returns `parking_areas/{areaId}`.
  @visibleForTesting
  static String areaDocumentPath(String areaId) =>
      '${FirestoreConstants.parkingAreasCollection}/$areaId';

  /// Returns `parking_areas/{areaId}/space_locks`.
  @visibleForTesting
  static String spaceLocksCollectionPath(String areaId) =>
      '${FirestoreConstants.parkingAreasCollection}/$areaId/${FirestoreConstants.spaceLocksSubcollection}';

  /// Returns `parking_areas/{areaId}/space_locks/{spaceId}`.
  @visibleForTesting
  static String spaceLockDocumentPath(String areaId, String spaceId) =>
      '${spaceLocksCollectionPath(areaId)}/$spaceId';

  /// Returns `reservations/{reservationId}`.
  @visibleForTesting
  static String reservationDocumentPath(String reservationId) =>
      '${FirestoreConstants.reservationsCollection}/$reservationId';

  /// Computes which spaces in [parkingAreaId] are free or taken across
  /// `[startTime, startTime + durationHours)` using `space_locks` as the single
  /// source of truth for booking availability (ignoring `spaces/{spaceId}.status`).
  Future<SpaceAvailabilitySnapshot> getAvailabilityForArea({
    required String parkingAreaId,
    required DateTime startTime,
    required int durationHours,
  }) async {
    final normalizedAreaId = ModelParsing.validateNonEmpty(
      parkingAreaId,
      FirestoreConstants.fieldParkingAreaId,
    );
    final validHours = BookingUtils.validateDurationHours(durationHours);
    final startUtc = startTime.toUtc();
    final endUtc = BookingUtils.calculateEndTime(startUtc, validHours);

    return _runOperation(FirestoreConstants.spaceLocksSubcollection, () async {
      final results = await Future.wait<Object>([
        _spaceRepository.getSpacesForArea(normalizedAreaId),
        _fetchSpaceLocks(normalizedAreaId),
      ]);
      final rawSpaces = results[0] as List<SpaceModel>;
      final lockDocs = results[1] as List<RawReservationDocument>;

      final sortedSpaces = BookingUtils.sortSpacesByNumber(rawSpaces);
      final slotsBySpace =
          <String, List<({DateTime startTime, DateTime endTime})>>{};
      for (final doc in lockDocs) {
        final slots = _parseActiveSlots(doc.data);
        slotsBySpace[doc.id] = slots
            .map((s) => (startTime: s.startTime, endTime: s.endTime))
            .toList(growable: false);
      }

      final takenSpaceIds = <String>{};
      for (final space in sortedSpaces) {
        final spaceId = space.id;
        if (spaceId == null) continue;
        final booked = slotsBySpace[spaceId] ?? const [];
        if (!BookingUtils.isSpaceFreeForInterval(
          spaceId: spaceId,
          bookedIntervals: booked,
          requestedStart: startUtc,
          requestedEnd: endUtc,
        )) {
          takenSpaceIds.add(spaceId);
        }
      }

      return SpaceAvailabilitySnapshot(
        spaces: sortedSpaces,
        takenSpaceIds: takenSpaceIds,
        startTime: startUtc,
        endTime: endUtc,
      );
    });
  }

  /// Atomically verifies availability, computes pricing from the live parking
  /// area rate, writes the lock slot, and persists the confirmed
  /// [ReservationModel].
  Future<ReservationModel> createReservation({
    required String driverId,
    required String parkingAreaId,
    required String spaceId,
    required DateTime startTime,
    required int durationHours,
  }) async {
    final normalizedDriverId = ModelParsing.validateNonEmpty(
      driverId,
      FirestoreConstants.fieldDriverId,
    );
    final normalizedAreaId = ModelParsing.validateNonEmpty(
      parkingAreaId,
      FirestoreConstants.fieldParkingAreaId,
    );
    final normalizedSpaceId = ModelParsing.validateNonEmpty(
      spaceId,
      FirestoreConstants.fieldSpaceId,
    );
    final nowUtc = _currentUtcTime();
    final interval = BookingUtils.validateBookingInterval(
      startTime: startTime,
      durationHours: durationHours,
      now: nowUtc,
      pastTolerance: _submitPastTolerance,
    );

    final areaPath = areaDocumentPath(normalizedAreaId);
    final spacePath = SpaceRepository.spaceDocumentPath(
      normalizedAreaId,
      normalizedSpaceId,
    );
    final lockPath = spaceLockDocumentPath(normalizedAreaId, normalizedSpaceId);

    return _runOperation(FirestoreConstants.reservationsCollection, () async {
      return _executeTransaction<ReservationModel>((tx) async {
        // Firestore transactions require all reads before any writes.
        final areaData = await tx.get(areaPath);
        if (areaData == null) {
          throw const ReservationRepositoryException(
            'Selected parking area was not found.',
          );
        }
        final area = AreaModel.fromMap(areaData, id: normalizedAreaId);
        if (area.status != ParkingAreaStatus.active) {
          throw const ReservationRepositoryException(
            'Selected parking area is currently inactive.',
          );
        }

        final spaceData = await tx.get(spacePath);
        if (spaceData == null) {
          throw const ReservationRepositoryException(
            'Selected parking space was not found.',
          );
        }

        final lockData = await tx.get(lockPath);
        final txNow = _currentUtcTime();
        if (BookingUtils.isStartTimeInPast(
          interval.startUtc,
          now: txNow,
          pastTolerance: _submitPastTolerance,
        )) {
          throw ArgumentError.value(
            startTime,
            'startTime',
            'Start time cannot be in the past.',
          );
        }

        final existingSlots = lockData == null
            ? const <_LockSlot>[]
            : _parseActiveSlots(lockData)
                  .where((slot) => slot.endTime.isAfter(txNow))
                  .toList(growable: false);

        for (final slot in existingSlots) {
          if (BookingUtils.intervalsOverlap(
            existingStart: slot.startTime,
            existingEnd: slot.endTime,
            requestedStart: interval.startUtc,
            requestedEnd: interval.endUtc,
          )) {
            throw const ReservationConflictException();
          }
        }

        final reservationId = _nextReservationId();
        final totalPriceMinorUnits = BookingUtils.calculateTotalPriceMinorUnits(
          hourlyRateMinorUnits: area.hourlyRateMinorUnits,
          durationHours: durationHours,
        );

        final reservation = ReservationModel(
          id: reservationId,
          driverId: normalizedDriverId,
          parkingAreaId: normalizedAreaId,
          spaceId: normalizedSpaceId,
          startTime: interval.startUtc,
          endTime: interval.endUtc,
          totalPriceMinorUnits: totalPriceMinorUnits,
          currency: kDefaultCurrency,
          status: ReservationStatus.confirmed,
          createdAt: txNow,
          updatedAt: txNow,
        );

        final updatedSlots = <_LockSlot>[
          ...existingSlots,
          _LockSlot(
            reservationId: reservationId,
            startTime: interval.startUtc,
            endTime: interval.endUtc,
          ),
        ];

        tx.set(reservationDocumentPath(reservationId), reservation.toMap());
        tx.set(lockPath, <String, dynamic>{
          FirestoreConstants.fieldParkingAreaId: normalizedAreaId,
          FirestoreConstants.fieldSpaceId: normalizedSpaceId,
          FirestoreConstants.fieldActiveSlots: updatedSlots
              .map((s) => s.toMap())
              .toList(growable: false),
          FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(txNow),
        });

        return reservation;
      });
    });
  }

  /// Atomically cancels an active (`pending` or `confirmed`) reservation owned
  /// by [driverId] and frees its interval in `space_locks`.
  Future<void> cancelReservation({
    required String reservationId,
    required String driverId,
  }) async {
    final normalizedReservationId = ModelParsing.validateNonEmpty(
      reservationId,
      FirestoreConstants.fieldReservationId,
    );
    final normalizedDriverId = ModelParsing.validateNonEmpty(
      driverId,
      FirestoreConstants.fieldDriverId,
    );
    final reservationPath = reservationDocumentPath(normalizedReservationId);

    await _runOperation(FirestoreConstants.reservationsCollection, () async {
      await _executeTransaction<void>((tx) async {
        final reservationData = await tx.get(reservationPath);
        if (reservationData == null) {
          throw const ReservationRepositoryException(
            'Reservation was not found.',
          );
        }

        final existing = ReservationModel.fromMap(
          reservationData,
          id: normalizedReservationId,
        );
        if (existing.driverId != normalizedDriverId) {
          throw const ReservationRepositoryException(
            'You can only cancel your own reservations.',
          );
        }
        if (!BookingUtils.reservationBlocksAvailability(existing.status)) {
          throw const ReservationRepositoryException(
            'This reservation can no longer be cancelled.',
          );
        }

        final lockPath = spaceLockDocumentPath(
          existing.parkingAreaId,
          existing.spaceId,
        );
        final lockData = await tx.get(lockPath);
        final txNow = _currentUtcTime();

        if (!existing.startTime.isAfter(txNow)) {
          throw const ReservationRepositoryException(
            'Reservations can only be cancelled before their scheduled start time.',
          );
        }

        tx.update(reservationPath, <String, dynamic>{
          FirestoreConstants.fieldStatus: ReservationStatus.cancelled.name,
          FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(txNow),
        });

        if (lockData != null) {
          _releaseLockSlot(
            tx: tx,
            lockPath: lockPath,
            lockData: lockData,
            areaId: existing.parkingAreaId,
            spaceId: existing.spaceId,
            reservationId: normalizedReservationId,
            nowUtc: txNow,
          );
        }
      });
    });
  }

  /// Updates [reservationId] to [status], clearing its lock slot if [status]
  /// does not block availability (`cancelled` or `completed`).
  ///
  /// Terminal statuses (`cancelled`, `completed`) cannot be reactivated or
  /// modified, and confirmed reservations cannot revert to `pending`.
  Future<void> updateReservationStatus({
    required String reservationId,
    required ReservationStatus status,
  }) async {
    final normalizedReservationId = ModelParsing.validateNonEmpty(
      reservationId,
      FirestoreConstants.fieldReservationId,
    );
    final reservationPath = reservationDocumentPath(normalizedReservationId);

    await _runOperation(FirestoreConstants.reservationsCollection, () async {
      await _executeTransaction<void>((tx) async {
        final reservationData = await tx.get(reservationPath);
        if (reservationData == null) {
          throw const ReservationRepositoryException(
            'Reservation was not found.',
          );
        }
        final existing = ReservationModel.fromMap(
          reservationData,
          id: normalizedReservationId,
        );
        if (!_isAllowedStatusTransition(existing.status, status)) {
          throw ReservationRepositoryException(
            'Invalid reservation status transition from ${existing.status.name} to ${status.name}.',
          );
        }

        final lockPath = spaceLockDocumentPath(
          existing.parkingAreaId,
          existing.spaceId,
        );
        final shouldReleaseLock = !BookingUtils.reservationBlocksAvailability(
          status,
        );
        final lockData = shouldReleaseLock ? await tx.get(lockPath) : null;
        final txNow = _currentUtcTime();

        tx.update(reservationPath, <String, dynamic>{
          FirestoreConstants.fieldStatus: status.name,
          FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(txNow),
        });

        if (shouldReleaseLock && lockData != null) {
          _releaseLockSlot(
            tx: tx,
            lockPath: lockPath,
            lockData: lockData,
            areaId: existing.parkingAreaId,
            spaceId: existing.spaceId,
            reservationId: normalizedReservationId,
            nowUtc: txNow,
          );
        }
      });
    });
  }

  /// Returns all reservations belonging to [driverId], ordered newest first.
  Future<List<ReservationModel>> getDriverReservations(String driverId) async {
    final normalizedDriverId = ModelParsing.validateNonEmpty(
      driverId,
      FirestoreConstants.fieldDriverId,
    );

    return _runOperation(FirestoreConstants.reservationsCollection, () async {
      final docs = await _fetchDriverReservations(normalizedDriverId);
      final reservations = <ReservationModel>[];
      for (final doc in docs) {
        try {
          reservations.add(ReservationModel.fromMap(doc.data, id: doc.id));
        } on FormatException catch (e) {
          if (kDebugMode) {
            debugPrint('Skipping malformed reservation ${doc.id}: $e');
          }
        }
      }
      return reservations;
    });
  }

  void _releaseLockSlot({
    required ReservationTransaction tx,
    required String lockPath,
    required Map<String, dynamic> lockData,
    required String areaId,
    required String spaceId,
    required String reservationId,
    required DateTime nowUtc,
  }) {
    final remainingSlots = _parseActiveSlots(lockData)
        .where(
          (slot) =>
              slot.reservationId != reservationId &&
              slot.endTime.isAfter(nowUtc),
        )
        .toList(growable: false);

    tx.set(lockPath, <String, dynamic>{
      FirestoreConstants.fieldParkingAreaId: areaId,
      FirestoreConstants.fieldSpaceId: spaceId,
      FirestoreConstants.fieldActiveSlots: remainingSlots
          .map((s) => s.toMap())
          .toList(growable: false),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(nowUtc),
    });
  }

  Future<T> _executeTransaction<T>(
    Future<T> Function(ReservationTransaction tx) handler,
  ) {
    final override = _runTransactionOverride;
    if (override != null) {
      return override<T>(handler);
    }
    return _firestore.runTransaction<T>(
      (tx) => handler(_FirestoreReservationTransaction(tx, _firestore)),
    );
  }

  Future<List<RawReservationDocument>> _fetchSpaceLocks(String areaId) async {
    final path = spaceLocksCollectionPath(areaId);
    final override = _querySpaceLocksOverride;
    if (override != null) {
      return override(path);
    }

    final snapshot = await _firestore
        .collection(FirestoreConstants.parkingAreasCollection)
        .doc(areaId)
        .collection(FirestoreConstants.spaceLocksSubcollection)
        .get();

    return snapshot.docs
        .map((doc) => (id: doc.id, data: doc.data()))
        .toList(growable: false);
  }

  Future<List<RawReservationDocument>> _fetchDriverReservations(
    String driverId,
  ) async {
    final override = _queryDriverReservationsOverride;
    if (override != null) {
      return override(driverId);
    }

    final snapshot = await _firestore
        .collection(FirestoreConstants.reservationsCollection)
        .where(FirestoreConstants.fieldDriverId, isEqualTo: driverId)
        .orderBy(FirestoreConstants.fieldStartTime, descending: true)
        .get();

    return snapshot.docs
        .map((doc) => (id: doc.id, data: doc.data()))
        .toList(growable: false);
  }

  List<_LockSlot> _parseActiveSlots(Map<String, dynamic> data) {
    final rawSlots = data[FirestoreConstants.fieldActiveSlots];
    if (rawSlots is! List) return const <_LockSlot>[];

    final parsed = <_LockSlot>[];
    for (final entry in rawSlots) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final reservationId = ModelParsing.requireString(
          entry,
          FirestoreConstants.fieldReservationId,
        );
        final startTime = ModelParsing.requireTimestamp(
          entry,
          FirestoreConstants.fieldStartTime,
        );
        final endTime = ModelParsing.requireTimestamp(
          entry,
          FirestoreConstants.fieldEndTime,
        );
        if (endTime.isAfter(startTime)) {
          parsed.add(
            _LockSlot(
              reservationId: reservationId,
              startTime: startTime,
              endTime: endTime,
            ),
          );
        }
      } on FormatException {
        // Ignore malformed slot entry instead of blocking other bookings.
      }
    }
    return parsed;
  }

  bool _isAllowedStatusTransition(
    ReservationStatus from,
    ReservationStatus to,
  ) {
    switch (from) {
      case ReservationStatus.pending:
        return to == ReservationStatus.confirmed ||
            to == ReservationStatus.cancelled ||
            to == ReservationStatus.completed;
      case ReservationStatus.confirmed:
        return to == ReservationStatus.cancelled ||
            to == ReservationStatus.completed;
      case ReservationStatus.cancelled:
      case ReservationStatus.completed:
        return false;
    }
  }

  Future<T> _runOperation<T>(String scope, Future<T> Function() action) async {
    try {
      return await action().timeout(_operationTimeout);
    } on ReservationRepositoryException {
      rethrow;
    } on ArgumentError {
      rethrow;
    } on SpaceRepositoryException catch (e) {
      throw ReservationRepositoryException(e.message);
    } on TimeoutException {
      throw const ReservationRepositoryException(
        'Reservation request timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint('Firestore $scope error [${e.code}]: ${e.message}');
      }
      throw ReservationRepositoryException(_mapFirestoreError(e.code));
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('Unexpected error in $scope repository operation: $e');
        debugPrint(stackTrace.toString());
      }
      throw const ReservationRepositoryException(
        'Could not complete reservation request right now.',
      );
    }
  }

  String _mapFirestoreError(String code) {
    switch (code) {
      case 'unavailable':
        return 'Cannot reach booking service right now. Check your connection and try again.';
      case 'deadline-exceeded':
        return 'Reservation request timed out. Please try again.';
      case 'permission-denied':
        return 'You do not have permission to access this reservation.';
      case 'unauthenticated':
        return 'Please sign in again to make a reservation.';
      case 'not-found':
        return 'Requested reservation record was not found.';
      case 'aborted':
        return 'This space was updated concurrently. Please try again.';
      case 'failed-precondition':
        return 'Reservation query requires a Firestore index on reservations (driverId, startTime).';
      default:
        return 'Could not complete reservation request right now.';
    }
  }
}

class _LockSlot {
  const _LockSlot({
    required this.reservationId,
    required this.startTime,
    required this.endTime,
  });

  final String reservationId;
  final DateTime startTime;
  final DateTime endTime;

  Map<String, dynamic> toMap() => <String, dynamic>{
    FirestoreConstants.fieldReservationId: reservationId,
    FirestoreConstants.fieldStartTime: Timestamp.fromDate(startTime),
    FirestoreConstants.fieldEndTime: Timestamp.fromDate(endTime),
  };
}
