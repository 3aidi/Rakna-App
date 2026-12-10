import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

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

/// Repository handling availability lookup, concurrency-safe booking creation,
/// driver booking history, and cancellation in Cloud Firestore.
class ReservationRepository {
  ReservationRepository({
    FirebaseFirestore? firestore,
    SpaceRepository? spaceRepository,
  }) : _firestoreOverride = firestore,
       _spaceRepositoryOverride = spaceRepository;

  static const Duration _operationTimeout = Duration(seconds: 10);
  static const Duration _submitPastTolerance = Duration(minutes: 2);

  final FirebaseFirestore? _firestoreOverride;
  final SpaceRepository? _spaceRepositoryOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  SpaceRepository get _spaceRepository =>
      _spaceRepositoryOverride ?? SpaceRepository(firestore: _firestore);

  DocumentReference<Map<String, dynamic>> _areaDocument(String areaId) {
    return _firestore
        .collection(FirestoreConstants.parkingAreasCollection)
        .doc(areaId);
  }

  DocumentReference<Map<String, dynamic>> _spaceDocument(
    String areaId,
    String spaceId,
  ) {
    return _areaDocument(areaId)
        .collection(FirestoreConstants.spacesSubcollection)
        .doc(spaceId);
  }

  DocumentReference<Map<String, dynamic>> _spaceLockDocument(
    String areaId,
    String spaceId,
  ) {
    return _areaDocument(areaId)
        .collection(FirestoreConstants.spaceLocksSubcollection)
        .doc(spaceId);
  }

  DocumentReference<Map<String, dynamic>> _reservationDocument(
    String reservationId,
  ) {
    return _firestore
        .collection(FirestoreConstants.reservationsCollection)
        .doc(reservationId);
  }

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
        _areaDocument(normalizedAreaId)
            .collection(FirestoreConstants.spaceLocksSubcollection)
            .get(),
      ]);
      final rawSpaces = results[0] as List<SpaceModel>;
      final lockSnapshot = results[1] as QuerySnapshot<Map<String, dynamic>>;

      final sortedSpaces = BookingUtils.sortSpacesByNumber(rawSpaces);
      final slotsBySpace =
          <String, List<({DateTime startTime, DateTime endTime})>>{};
      for (final doc in lockSnapshot.docs) {
        final slots = _parseActiveSlots(doc.data());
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
    final nowUtc = DateTime.now().toUtc();
    final interval = BookingUtils.validateBookingInterval(
      startTime: startTime,
      durationHours: durationHours,
      now: nowUtc,
      pastTolerance: _submitPastTolerance,
    );

    final areaRef = _areaDocument(normalizedAreaId);
    final spaceRef = _spaceDocument(normalizedAreaId, normalizedSpaceId);
    final lockRef = _spaceLockDocument(normalizedAreaId, normalizedSpaceId);

    return _runOperation(FirestoreConstants.reservationsCollection, () async {
      return _firestore.runTransaction<ReservationModel>((tx) async {
        // Firestore transactions require all reads before any writes.
        final areaSnap = await tx.get(areaRef);
        final areaData = areaSnap.data();
        if (!areaSnap.exists || areaData == null) {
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

        final spaceSnap = await tx.get(spaceRef);
        if (!spaceSnap.exists || spaceSnap.data() == null) {
          throw const ReservationRepositoryException(
            'Selected parking space was not found.',
          );
        }

        final lockSnap = await tx.get(lockRef);
        final lockData = lockSnap.data();
        final txNow = DateTime.now().toUtc();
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

        final existingSlots = (!lockSnap.exists || lockData == null)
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

        final reservationRef = _firestore
            .collection(FirestoreConstants.reservationsCollection)
            .doc();
        final reservationId = reservationRef.id;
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

        tx.set(reservationRef, reservation.toMap());
        tx.set(lockRef, <String, dynamic>{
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
    final reservationRef = _reservationDocument(normalizedReservationId);

    await _runOperation(FirestoreConstants.reservationsCollection, () async {
      await _firestore.runTransaction<void>((tx) async {
        final reservationSnap = await tx.get(reservationRef);
        final reservationData = reservationSnap.data();
        if (!reservationSnap.exists || reservationData == null) {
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

        final lockRef = _spaceLockDocument(
          existing.parkingAreaId,
          existing.spaceId,
        );
        final lockSnap = await tx.get(lockRef);
        final lockData = lockSnap.data();
        final txNow = DateTime.now().toUtc();

        if (!existing.startTime.isAfter(txNow)) {
          throw const ReservationRepositoryException(
            'Reservations can only be cancelled before their scheduled start time.',
          );
        }

        tx.update(reservationRef, <String, dynamic>{
          FirestoreConstants.fieldStatus: ReservationStatus.cancelled.name,
          FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(txNow),
        });

        if (lockSnap.exists && lockData != null) {
          _releaseLockSlot(
            tx: tx,
            lockRef: lockRef,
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
    final reservationRef = _reservationDocument(normalizedReservationId);

    await _runOperation(FirestoreConstants.reservationsCollection, () async {
      await _firestore.runTransaction<void>((tx) async {
        final reservationSnap = await tx.get(reservationRef);
        final reservationData = reservationSnap.data();
        if (!reservationSnap.exists || reservationData == null) {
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

        final lockRef = _spaceLockDocument(
          existing.parkingAreaId,
          existing.spaceId,
        );
        final shouldReleaseLock = !BookingUtils.reservationBlocksAvailability(
          status,
        );
        final lockSnap = shouldReleaseLock ? await tx.get(lockRef) : null;
        final lockData = lockSnap?.data();
        final txNow = DateTime.now().toUtc();

        tx.update(reservationRef, <String, dynamic>{
          FirestoreConstants.fieldStatus: status.name,
          FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(txNow),
        });

        if (shouldReleaseLock &&
            lockSnap != null &&
            lockSnap.exists &&
            lockData != null) {
          _releaseLockSlot(
            tx: tx,
            lockRef: lockRef,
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
      final snapshot = await _firestore
          .collection(FirestoreConstants.reservationsCollection)
          .where(
            FirestoreConstants.fieldDriverId,
            isEqualTo: normalizedDriverId,
          )
          .orderBy(FirestoreConstants.fieldStartTime, descending: true)
          .get();

      final reservations = <ReservationModel>[];
      for (final doc in snapshot.docs) {
        try {
          reservations.add(ReservationModel.fromMap(doc.data(), id: doc.id));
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
    required Transaction tx,
    required DocumentReference<Map<String, dynamic>> lockRef,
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

    tx.set(lockRef, <String, dynamic>{
      FirestoreConstants.fieldParkingAreaId: areaId,
      FirestoreConstants.fieldSpaceId: spaceId,
      FirestoreConstants.fieldActiveSlots: remainingSlots
          .map((s) => s.toMap())
          .toList(growable: false),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(nowUtc),
    });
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
