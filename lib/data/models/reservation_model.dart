import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import 'area_model.dart';

/// Lifecycle status of a reservation in `reservations/{reservationId}`.
enum ReservationStatus { pending, confirmed, cancelled, completed }

/// Parking reservation document stored in `reservations/{reservationId}`.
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

  final String? id;
  final String driverId;
  final String parkingAreaId;
  final String spaceId;
  final DateTime startTime;
  final DateTime endTime;

  /// Total price in minor currency units (for EGP, 100 piastres = 1 EGP).
  final int totalPriceMinorUnits;
  final String currency;
  final ReservationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Returns the effective display status at [now] (UTC) without mutating the
  /// stored Firestore [status].
  ReservationStatus effectiveStatus({DateTime? now}) {
    final referenceUtc = (now ?? DateTime.now()).toUtc();
    if (status == ReservationStatus.confirmed &&
        !endTime.isAfter(referenceUtc)) {
      return ReservationStatus.completed;
    }
    return status;
  }

  /// Serializes this reservation to a Firestore-compatible map.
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
