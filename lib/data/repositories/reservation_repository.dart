// The booking engine: availability lookup, concurrency-safe reservation
// creation, cancellation, and reservation history, over Firestore
// collections `reservations` and `parking_areas/{areaId}/space_locks`
// (plus reads of `parking_areas` and their `spaces`).
//
// Core idea: each space has ONE lock document, `space_locks/{spaceId}`,
// holding the array of its booked intervals. Booking runs in a Firestore
// transaction that reads that single document, checks overlap, and writes
// the reservation + updated lock atomically. Because every contender for
// a space touches the same document, transactions serialise on it and two
// drivers can never book overlapping times on the same space.
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/firestore_constants.dart';
import '../../core/utils/booking_utils.dart';
import '../models/area_model.dart';
import '../models/reservation_model.dart';
import '../models/space_model.dart';
import 'repository_helpers.dart';
import 'space_repository.dart';

/// Exception thrown by [ReservationRepository] with a user-readable message.
/// The booking UI catches this type and shows its message; raw Firebase
/// errors are translated before they can reach the screen.
class ReservationRepositoryException extends RepositoryException {
  const ReservationRepositoryException(super.message);
}

/// Exception thrown when another user reserves the same space for an
/// overlapping time window before this booking finishes committing.
/// A distinct subtype so the UI can react specifically (prompt to pick
/// another space/time) instead of treating it as a generic failure. It is
/// the expected outcome for the loser of a simultaneous-booking race, not
/// a bug: the transaction re-checks overlap against the winner's slot.
class ReservationConflictException extends ReservationRepositoryException {
  const ReservationConflictException([
    super.message = 'This space was just booked for an overlapping time. Please choose another space or time.',
  ]);
}

/// Availability breakdown for a parking area across a requested interval.
/// Immutable result of an availability query: every space in the area plus
/// the ids of those already booked for some part of [startTime]-[endTime].
/// It is a snapshot for display only — the booking transaction re-verifies
/// availability at commit time, because this data can go stale instantly.
class SpaceAvailabilitySnapshot {
  const SpaceAvailabilitySnapshot({
    required this.spaces,
    required this.takenSpaceIds,
    required this.startTime,
    required this.endTime,
  });

  /// All spaces in the area, in natural label order (A01, A02, A10...).
  final List<SpaceModel> spaces;
  /// Ids of spaces with a booked interval overlapping the request.
  final Set<String> takenSpaceIds;
  final DateTime startTime;
  final DateTime endTime;

  /// Spaces the driver may pick: present in [spaces], not in
  /// [takenSpaceIds], and with a real document id.
  List<SpaceModel> get availableSpaces => spaces
      .where((space) => space.id != null && !takenSpaceIds.contains(space.id))
      .toList(growable: false);

  /// Counts for "X of Y spaces free" style summaries.
  int get totalCount => spaces.length;
  int get availableCount => availableSpaces.length;
  bool get hasAvailableSpaces => availableCount > 0;
}

/// Repository handling availability lookup, concurrency-safe booking creation,
/// driver booking history, and cancellation in Cloud Firestore.
/// Availability and booking both derive occupancy from `space_locks`
/// alone; the `reservations` collection is the record/history, the lock
/// documents are the enforcement mechanism. All public methods throw
/// [ReservationRepositoryException] (or its conflict subtype) with
/// user-readable messages, and [ArgumentError] for invalid input.
class ReservationRepository {
  /// Grace period when checking "start time is not in the past", absorbing
  /// device clock skew and the seconds spent filling in the booking form,
  /// so a booking for "now" is not rejected while being submitted.
  static const Duration _submitPastTolerance = Duration(minutes: 2);

  final SpaceRepository _spaceRepository = SpaceRepository();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Reference builders for the four document kinds this repository
  /// touches, centralised so collection names/paths exist exactly once.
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

  /// The lock document deliberately reuses the space's id, giving exactly
  /// one lock per space — the single document all booking transactions
  /// for that space contend on, which is what makes overlap checks safe.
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
  ///
  /// Read-only and advisory: it powers the space-picker UI, but holding a
  /// free result guarantees nothing — another driver may book first, so
  /// [createReservation] re-checks inside its transaction. Spaces and lock
  /// documents are fetched in parallel; a space is taken if any of its
  /// locked intervals overlaps the requested half-open window (back-to-back
  /// bookings, 09:00-11:00 then 11:00-13:00, do not overlap). Throws
  /// [ArgumentError] for an out-of-range [durationHours].
  Future<SpaceAvailabilitySnapshot> getAvailabilityForArea({
    required String parkingAreaId,
    required DateTime startTime,
    required int durationHours,
  }) async {
    final normalizedAreaId = parkingAreaId.trim();
    final validHours = BookingUtils.validateDurationHours(durationHours);
    final startUtc = startTime.toUtc();
    final endUtc = BookingUtils.calculateEndTime(startUtc, validHours);

    return _runOperation(FirestoreConstants.spaceLocksSubcollection, () async {
      // Independent reads (spaces + all lock docs) run concurrently.
      final results = await Future.wait<Object>([
        _spaceRepository.getSpacesForArea(normalizedAreaId),
        _areaDocument(normalizedAreaId)
            .collection(FirestoreConstants.spaceLocksSubcollection)
            .get(),
      ]);
      final rawSpaces = results[0] as List<SpaceModel>;
      final lockSnapshot = results[1] as QuerySnapshot<Map<String, dynamic>>;

      final sortedSpaces = BookingUtils.sortSpacesByNumber(rawSpaces);
      // Index booked intervals by space id (= lock document id).
      final slotsBySpace =
          <String, List<({DateTime startTime, DateTime endTime})>>{};
      for (final doc in lockSnapshot.docs) {
        final slots = _parseActiveSlots(doc.data());
        slotsBySpace[doc.id] = slots
            .map((s) => (startTime: s.startTime, endTime: s.endTime))
            .toList(growable: false);
      }

      // A space is taken if any locked interval overlaps the request.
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
  ///
  /// Why a transaction on a lock document: Firestore cannot lock a query
  /// result, so "check no overlapping reservation exists, then insert"
  /// would race — two drivers could both pass the check. Instead every
  /// booking for a space reads and rewrites that space's single
  /// `space_locks/{spaceId}` document inside a transaction. Firestore
  /// transactions are optimistic: if the lock document changes while one
  /// runs, it retries with fresh data, so the loser re-reads the winner's
  /// slot, sees the overlap, and fails with [ReservationConflictException]
  /// instead of double-booking. The reservation document and the lock
  /// update commit together or not at all.
  ///
  /// The area is re-read inside the transaction, so the price comes from
  /// the live server-side rate (never a client-supplied amount) and an
  /// area deactivated mid-booking is rejected. Price is integer piastres:
  /// hourlyRateMinorUnits x durationHours, exact with no floating point.
  /// Expired slots are pruned from the lock on each write, keeping the
  /// document small without any cleanup job. The booking is stored
  /// directly as `confirmed` (no payment/approval step exists).
  Future<ReservationModel> createReservation({
    required String driverId,
    required String parkingAreaId,
    required String spaceId,
    required DateTime startTime,
    required int durationHours,
  }) async {
    final normalizedDriverId = driverId.trim();
    final normalizedAreaId = parkingAreaId.trim();
    final normalizedSpaceId = spaceId.trim();
    final nowUtc = DateTime.now().toUtc();
    // Validate duration and not-in-the-past before any backend work.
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
        // Re-read the area inside the transaction: live rate + still
        // active? Pricing must never trust a value sent by the client.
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

        // The chosen space must still exist at commit time.
        final spaceSnap = await tx.get(spaceRef);
        if (!spaceSnap.exists || spaceSnap.data() == null) {
          throw const ReservationRepositoryException(
            'Selected parking space was not found.',
          );
        }

        // The lock document: this space's booked intervals, and the
        // contention point that serialises simultaneous bookings.
        final lockSnap = await tx.get(lockRef);
        final lockData = lockSnap.data();
        final txNow = DateTime.now().toUtc();
        // Re-check the start time here too: time passes, and a contended
        // transaction may retry, between validation and commit.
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

        // Prune expired slots (ended at/before now) on every write, so
        // the lock only ever carries current/upcoming bookings and never
        // grows without bound. A slot still in progress is kept.
        final existingSlots = (!lockSnap.exists || lockData == null)
            ? const <_LockSlot>[]
            : _parseActiveSlots(lockData)
                  .where((slot) => slot.endTime.isAfter(txNow))
                  .toList(growable: false);

        // Overlap test against every surviving slot, half-open intervals:
        // existingStart < requestedEnd && existingEnd > requestedStart.
        // Touching endpoints (end == start) do not count as overlapping.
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

        // Pre-generate the reservation id so the lock slot written below
        // can reference it; cancellation later removes the slot by this id.
        final reservationRef = _firestore
            .collection(FirestoreConstants.reservationsCollection)
            .doc();
        final reservationId = reservationRef.id;
        // Integer piastres: rate x hours, exact, no floating-point money.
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
          currency: AreaModel.defaultCurrency,
          status: ReservationStatus.confirmed,
          createdAt: txNow,
          updatedAt: txNow,
        );

        // New lock contents: surviving slots plus this booking's slot.
        final updatedSlots = <_LockSlot>[
          ...existingSlots,
          _LockSlot(
            reservationId: reservationId,
            startTime: interval.startUtc,
            endTime: interval.endUtc,
          ),
        ];

        // Both writes commit atomically: no reservation without its lock
        // slot, and no lock slot without its reservation.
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
  ///
  /// Also a transaction, for the mirror-image reason: flipping the status
  /// to `cancelled` and removing the lock slot must happen together, or
  /// the space would stay blocked by a cancelled booking (or be freed
  /// while still looking confirmed). Only the owning driver may cancel,
  /// only while the booking still blocks availability (`pending` or
  /// `confirmed`), and only before its start time — once parking has
  /// begun it can no longer be cancelled. The reservation document is
  /// kept as history, never deleted. A missing lock document is tolerated
  /// (nothing to free) rather than failing the cancellation.
  Future<void> cancelReservation({
    required String reservationId,
    required String driverId,
  }) async {
    final normalizedReservationId = reservationId.trim();
    final normalizedDriverId = driverId.trim();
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
        // Ownership: a driver can only cancel their own reservation.
        if (existing.driverId != normalizedDriverId) {
          throw const ReservationRepositoryException(
            'You can only cancel your own reservations.',
          );
        }
        // Already cancelled/completed bookings cannot be cancelled again.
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

        // Too late once the start time has been reached.
        if (!existing.startTime.isAfter(txNow)) {
          throw const ReservationRepositoryException(
            'Reservations can only be cancelled before their scheduled start time.',
          );
        }

        // Status flip and lock release commit atomically (see doc above).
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

  /// Returns all reservations belonging to [driverId], ordered newest
  /// booked first (by `createdAt`, so a just-made booking tops the list
  /// regardless of its scheduled start time).
  ///
  /// The query orders by `startTime` descending (the composite index that
  /// exists for driverId + startTime), then the small per-driver list is
  /// re-sorted client-side by `createdAt`: ordering the query itself by
  /// `createdAt` would need another composite index for no real gain.
  /// Cancelled bookings stay in the list, in natural creation order.
  Future<List<ReservationModel>> getDriverReservations(String driverId) async {
    final normalizedDriverId = driverId.trim();

    return _runOperation(FirestoreConstants.reservationsCollection, () async {
      final snapshot = await _firestore
          .collection(FirestoreConstants.reservationsCollection)
          .where(
            FirestoreConstants.fieldDriverId,
            isEqualTo: normalizedDriverId,
          )
          .orderBy(FirestoreConstants.fieldStartTime, descending: true)
          .get();

      // Client-side sort by booking time: ordering the query by createdAt
      // would need a new composite index, and a driver's list is small.
      return _parseReservationDocs(snapshot.docs)
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    });
  }

  /// Returns reservations with `startTime` in `[startUtc, endUtc)` using a
  /// single-field range query on `startTime` (no composite index required).
  /// Half-open range, matching booking intervals: a reservation starting
  /// exactly at [endUtc] belongs to the next window. An empty/inverted
  /// range returns an empty list instead of querying or throwing. Used
  /// for time-window views such as the admin dashboard.
  Future<List<ReservationModel>> getReservationsInRange({
    required DateTime startUtc,
    required DateTime endUtc,
  }) async {
    final normalizedStart = startUtc.toUtc();
    final normalizedEnd = endUtc.toUtc();
    if (!normalizedEnd.isAfter(normalizedStart)) {
      return const <ReservationModel>[];
    }

    return _runOperation(FirestoreConstants.reservationsCollection, () async {
      final snapshot = await _firestore
          .collection(FirestoreConstants.reservationsCollection)
          .where(
            FirestoreConstants.fieldStartTime,
            isGreaterThanOrEqualTo: Timestamp.fromDate(normalizedStart),
          )
          .where(
            FirestoreConstants.fieldStartTime,
            isLessThan: Timestamp.fromDate(normalizedEnd),
          )
          .get();

      return _parseReservationDocs(snapshot.docs);
    });
  }

  /// Returns up to [limit] reservations across all parking areas ordered by
  /// `createdAt` descending, newest booked first (single-field index, no
  /// composite index needed).
  /// Admin-facing list across all drivers/areas. Ordering by `createdAt`
  /// (when booked) rather than `startTime` (when parking happens) keeps
  /// recent activity — including cancellations — at the top in the order
  /// it occurred. [limit] caps how many documents are read; a non-positive
  /// limit returns an empty list without querying.
  Future<List<ReservationModel>> getReservations({int limit = 200}) async {
    if (limit <= 0) return const <ReservationModel>[];

    return _runOperation(FirestoreConstants.reservationsCollection, () async {
      final snapshot = await _firestore
          .collection(FirestoreConstants.reservationsCollection)
          .orderBy(FirestoreConstants.fieldCreatedAt, descending: true)
          .limit(limit)
          .get();

      return _parseReservationDocs(snapshot.docs);
    });
  }

  /// Parses reservation documents, skipping malformed ones so a single
  /// bad record never blanks a bookings list.
  List<ReservationModel> _parseReservationDocs(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) => parseDocuments(
    docs,
    (doc) => ReservationModel.fromMap(doc.data(), id: doc.id),
  );

  /// Rewrites the lock without [reservationId]'s slot, inside the
  /// caller's transaction. Expired slots are pruned at the same time,
  /// exactly as when a booking is created, so locks stay small.
  void _releaseLockSlot({
    required Transaction tx,
    required DocumentReference<Map<String, dynamic>> lockRef,
    required Map<String, dynamic> lockData,
    required String areaId,
    required String spaceId,
    required String reservationId,
    required DateTime nowUtc,
  }) {
    // Keep other drivers' slots that have not ended yet; drop the
    // cancelled one and anything already expired.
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

  /// Defensively parses a lock document's `activeSlots` array. Malformed
  /// entries (wrong types, empty id, end not after start) are skipped
  /// rather than throwing: one corrupt slot must not block a space
  /// forever or break every booking attempt on it. Trade-off accepted:
  /// a skipped slot frees its interval, favouring availability.
  List<_LockSlot> _parseActiveSlots(Map<String, dynamic> data) {
    final rawSlots = data[FirestoreConstants.fieldActiveSlots];
    if (rawSlots is! List) return const <_LockSlot>[];

    final parsed = <_LockSlot>[];
    for (final entry in rawSlots) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final reservationId =
            (entry[FirestoreConstants.fieldReservationId] as String).trim();
        final startTime = (entry[FirestoreConstants.fieldStartTime] as Timestamp)
            .toDate()
            .toUtc();
        final endTime = (entry[FirestoreConstants.fieldEndTime] as Timestamp)
            .toDate()
            .toUtc();
        if (reservationId.isNotEmpty && endTime.isAfter(startTime)) {
          parsed.add(
            _LockSlot(
              reservationId: reservationId,
              startTime: startTime,
              endTime: endTime,
            ),
          );
        }
      } catch (_) {
        // Ignore malformed slot entry instead of blocking other bookings.
      }
    }
    return parsed;
  }

  /// This repository's error ladder (its own, rather than the shared
  /// guardFirestore, because booking has extra cases): deliberate
  /// repository errors — including booking conflicts — and [ArgumentError]
  /// pass through unwrapped; a [SpaceRepositoryException] from the nested
  /// space lookup is translated so callers handle one exception type;
  /// timeouts and Firebase errors become readable messages. [scope] only
  /// labels debug logs. Note the timeout stops the app waiting; it does
  /// not cancel a transaction that may still commit server-side.
  Future<T> _runOperation<T>(String scope, Future<T> Function() action) async {
    try {
      return await action().timeout(firestoreTimeout);
    } on ReservationRepositoryException {
      rethrow;
    } on ArgumentError {
      rethrow;
      // Translate the nested repository's error into this one's type.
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

  /// Booking-specific wording per Firestore error code. `aborted` means
  /// transaction contention retries were exhausted (the space was being
  /// booked concurrently); `failed-precondition` usually means a missing
  /// composite index, so the message names the index required.
  String _mapFirestoreError(String code) => mapFirestoreError(
    code,
    unavailable:
        'Cannot reach booking service right now. Check your connection and try again.',
    timeout: 'Reservation request timed out. Please try again.',
    permission: 'You do not have permission to access this reservation.',
    unauthenticated: 'Please sign in again to make a reservation.',
    fallback: 'Could not complete reservation request right now.',
    extra: const {
      'not-found': 'Requested reservation record was not found.',
      'aborted': 'This space was updated concurrently. Please try again.',
      'failed-precondition':
          'Reservation query requires a Firestore index on reservations (driverId, startTime).',
    },
  );
}

/// One booked interval inside a `space_locks/{spaceId}` document's
/// `activeSlots` array. [reservationId] links the slot back to its
/// reservation so cancellation can remove exactly this entry. Private:
/// nothing outside this file should know the lock's internal shape.
class _LockSlot {
  const _LockSlot({
    required this.reservationId,
    required this.startTime,
    required this.endTime,
  });

  final String reservationId;
  final DateTime startTime;
  final DateTime endTime;

  /// Serializes the slot for embedding in the lock document. Times are
  /// already UTC, so they are wrapped as [Timestamp]s directly.
  Map<String, dynamic> toMap() => <String, dynamic>{
    FirestoreConstants.fieldReservationId: reservationId,
    FirestoreConstants.fieldStartTime: Timestamp.fromDate(startTime),
    FirestoreConstants.fieldEndTime: Timestamp.fromDate(endTime),
  };
}
