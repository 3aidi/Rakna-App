// Data model for one booking, mirroring a Firestore document in the
// top-level `reservations/{reservationId}` collection. Written by the
// driver booking flow, read by My Bookings and the admin dashboard.
// Occupancy enforcement itself lives in `space_locks`, not here.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import 'area_model.dart';

/// Lifecycle status of a reservation in `reservations/{reservationId}`.
/// New bookings are written directly as `confirmed` (there is no payment
/// or approval step); `pending` is still treated as blocking availability
/// for safety. `cancelled` is set by the cancel transaction. `completed`
/// is normally derived at read time by [ReservationModel.effectiveStatus]
/// rather than written back. Stored as the enum name string.
enum ReservationStatus { pending, confirmed, cancelled, completed }

/// Parking reservation document stored in `reservations/{reservationId}`.
/// A snapshot of one driver's claim on one space for [startTime]-[endTime].
/// The price is frozen into the document at booking time, so a later admin
/// rate change never alters what an existing booking cost.
class ReservationModel {
  const ReservationModel({
    this.id,
    required this.driverId,
    required this.parkingAreaId,
    required this.spaceId,
    required this.startTime,
    required this.endTime,
    required this.totalPriceMinorUnits,
    this.currency = AreaModel.defaultCurrency,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [ReservationModel] from a Firestore document map.
  /// [id] is the Firestore document id, passed in separately because it is
  /// not stored in the document body. Parsing is strict (bad field types
  /// throw) and list loaders skip malformed documents; every timestamp is
  /// normalised to UTC so comparisons never depend on device timezone.
  factory ReservationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return ReservationModel(
      id: id,
      driverId: (map[FirestoreConstants.fieldDriverId] as String).trim(),
      parkingAreaId:
          (map[FirestoreConstants.fieldParkingAreaId] as String).trim(),
      spaceId: (map[FirestoreConstants.fieldSpaceId] as String).trim(),
      startTime: (map[FirestoreConstants.fieldStartTime] as Timestamp)
          .toDate()
          .toUtc(),
      endTime: (map[FirestoreConstants.fieldEndTime] as Timestamp)
          .toDate()
          .toUtc(),
      totalPriceMinorUnits:
          (map[FirestoreConstants.fieldTotalPriceMinorUnits] as num).toInt(),
      currency:
          (map[FirestoreConstants.fieldCurrency] as String?)?.trim() ??
          AreaModel.defaultCurrency,
      status: ReservationStatus.values.byName(
        map[FirestoreConstants.fieldStatus] as String,
      ),
      createdAt: (map[FirestoreConstants.fieldCreatedAt] as Timestamp)
          .toDate()
          .toUtc(),
      updatedAt: (map[FirestoreConstants.fieldUpdatedAt] as Timestamp)
          .toDate()
          .toUtc(),
    );
  }

  /// Firestore document id; null only for a not-yet-persisted instance.
  final String? id;
  /// Firebase Auth UID of the driver who owns this booking. Cancellation
  /// checks this against the caller so drivers only cancel their own.
  final String driverId;
  /// Id of the `parking_areas` document, and [spaceId] the id of the space
  /// document inside it. Together they locate the `space_locks` document
  /// that must be freed when this reservation is cancelled.
  final String parkingAreaId;
  final String spaceId;
  /// Booked interval, half-open: [startTime, endTime). A booking ending at
  /// 11:00 and another starting at 11:00 on the same space do not clash.
  final DateTime startTime;
  final DateTime endTime;

  /// Total price in minor currency units (for EGP, 100 piastres = 1 EGP).
  /// Integer piastres, computed inside the booking transaction as
  /// hourly rate x duration hours. Integer money avoids floating-point
  /// rounding; the UI divides by 100 only for display.
  final int totalPriceMinorUnits;
  /// Currency [totalPriceMinorUnits] is denominated in, e.g. `'EGP'`.
  final String currency;
  /// The status as stored in Firestore. For display, prefer
  /// [effectiveStatus], which also accounts for time having passed.
  final ReservationStatus status;
  /// When the booking was made / last changed (UTC). Lists order by
  /// [createdAt] so the most recently made booking appears first,
  /// regardless of when the parking itself is scheduled.
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Returns the effective display status at [now] (UTC) without mutating the
  /// stored Firestore [status].
  ///
  /// Stored vs derived: Firestore keeps `confirmed` forever unless the
  /// booking is cancelled; nobody runs a background job to flip finished
  /// bookings to `completed`. Instead the status is derived here at read
  /// time from the clock, so it is always correct with zero extra writes.
  ///
  /// Boundaries: a `confirmed` booking whose [endTime] is at or before
  /// [now] reads as `completed` (the exact end instant already counts as
  /// finished, matching the half-open interval). Before [endTime] it stays
  /// `confirmed` — screens label a started-but-not-ended one "Active".
  /// `pending`, `cancelled` and `completed` pass through unchanged, so a
  /// cancelled booking never turns into `completed` after its end time.
  /// [now] is injectable so this logic is unit-testable without waiting.
  ReservationStatus effectiveStatus({DateTime? now}) {
    // Compare in UTC so the result is identical in every timezone.
    final referenceUtc = (now ?? DateTime.now()).toUtc();
    if (status == ReservationStatus.confirmed &&
        !endTime.isAfter(referenceUtc)) {
      return ReservationStatus.completed;
    }
    return status;
  }

  /// Serializes this reservation to a Firestore-compatible map.
  /// Omits [id] (it is the document id, not a body field); writes the
  /// status as its name string and all dates as UTC [Timestamp]s.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      FirestoreConstants.fieldDriverId: driverId,
      FirestoreConstants.fieldParkingAreaId: parkingAreaId,
      FirestoreConstants.fieldSpaceId: spaceId,
      FirestoreConstants.fieldStartTime: Timestamp.fromDate(startTime.toUtc()),
      FirestoreConstants.fieldEndTime: Timestamp.fromDate(endTime.toUtc()),
      FirestoreConstants.fieldTotalPriceMinorUnits: totalPriceMinorUnits,
      FirestoreConstants.fieldCurrency: currency,
      FirestoreConstants.fieldStatus: status.name,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt.toUtc()),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt.toUtc()),
    };
  }
}
