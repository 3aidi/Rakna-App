import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import 'model_parsing.dart';

/// Lifecycle status of a reservation in `reservations/{reservationId}`.
enum ReservationStatus {
  pending,
  confirmed,
  cancelled,
  completed;

  static ReservationStatus fromValue(Object? raw) =>
      ModelParsing.parseEnum(values, raw, 'status');
}

/// Parking reservation document stored in the `reservations/{reservationId}`
/// Firestore collection.
class ReservationModel {
  ReservationModel({
    String? id,
    required String driverId,
    required String parkingAreaId,
    required String spaceId,
    required DateTime startTime,
    required DateTime endTime,
    required int totalPriceMinorUnits,
    String currency = defaultCurrency,
    required this.status,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : id = id == null ? null : ModelParsing.validateNonEmpty(id, 'id'),
       driverId = ModelParsing.validateNonEmpty(driverId, 'driverId'),
       parkingAreaId = ModelParsing.validateNonEmpty(
         parkingAreaId,
         'parkingAreaId',
       ),
       spaceId = ModelParsing.validateNonEmpty(spaceId, 'spaceId'),
       startTime = ModelParsing.normalizeDateTime(startTime),
       endTime = ModelParsing.normalizeDateTime(endTime),
       totalPriceMinorUnits = ModelParsing.validateNonNegative(
         totalPriceMinorUnits,
         'totalPriceMinorUnits',
       ),
       currency = _validateSupportedCurrency(currency),
       createdAt = ModelParsing.normalizeDateTime(createdAt),
       updatedAt = ModelParsing.normalizeDateTime(updatedAt) {
    if (!this.endTime.isAfter(this.startTime)) {
      throw ArgumentError.value(
        endTime,
        'endTime',
        'must be strictly after startTime',
      );
    }
  }

  /// Creates a [ReservationModel] from a Firestore document map.
  factory ReservationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final startTime = ModelParsing.requireTimestamp(
      map,
      FirestoreConstants.fieldStartTime,
    );
    final endTime = ModelParsing.requireTimestamp(
      map,
      FirestoreConstants.fieldEndTime,
    );
    if (!endTime.isAfter(startTime)) {
      throw const FormatException(
        'Field "endTime" must be strictly after "startTime".',
      );
    }

    final rawCurrency = map[FirestoreConstants.fieldCurrency];
    if (rawCurrency != null) {
      final parsedCurrency = ModelParsing.parseCurrency(
        map,
        key: FirestoreConstants.fieldCurrency,
      );
      if (parsedCurrency != defaultCurrency) {
        throw FormatException(
          'Unsupported currency "$parsedCurrency". Only $defaultCurrency is supported.',
        );
      }
    }

    return ReservationModel(
      id: id,
      driverId: ModelParsing.requireString(
        map,
        FirestoreConstants.fieldDriverId,
      ),
      parkingAreaId: ModelParsing.requireString(
        map,
        FirestoreConstants.fieldParkingAreaId,
      ),
      spaceId: ModelParsing.requireString(map, FirestoreConstants.fieldSpaceId),
      startTime: startTime,
      endTime: endTime,
      totalPriceMinorUnits: ModelParsing.requireNonNegativeInt(
        map,
        FirestoreConstants.fieldTotalPriceMinorUnits,
      ),
      currency: defaultCurrency,
      status: ReservationStatus.fromValue(map[FirestoreConstants.fieldStatus]),
      createdAt: ModelParsing.requireTimestamp(
        map,
        FirestoreConstants.fieldCreatedAt,
      ),
      updatedAt: ModelParsing.requireTimestamp(
        map,
        FirestoreConstants.fieldUpdatedAt,
      ),
    );
  }

  static const String defaultCurrency = kDefaultCurrency;

  static String _validateSupportedCurrency(String value) {
    final trimmed = ModelParsing.validateNonEmpty(value, 'currency');
    if (trimmed != defaultCurrency) {
      throw ArgumentError.value(value, 'currency', 'must be $defaultCurrency');
    }
    return trimmed;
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
  ///
  /// Only `confirmed` reservations whose [endTime] is at or before [now]
  /// resolve to [ReservationStatus.completed]; `pending`, `cancelled`, and
  /// `completed` remain unchanged.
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
      FirestoreConstants.fieldStartTime: Timestamp.fromDate(startTime),
      FirestoreConstants.fieldEndTime: Timestamp.fromDate(endTime),
      FirestoreConstants.fieldTotalPriceMinorUnits: totalPriceMinorUnits,
      FirestoreConstants.fieldCurrency: currency,
      FirestoreConstants.fieldStatus: status.name,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt),
    };
  }

  ReservationModel copyWith({
    String? id,
    String? driverId,
    String? parkingAreaId,
    String? spaceId,
    DateTime? startTime,
    DateTime? endTime,
    int? totalPriceMinorUnits,
    String? currency,
    ReservationStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ReservationModel(
      id: id ?? this.id,
      driverId: driverId ?? this.driverId,
      parkingAreaId: parkingAreaId ?? this.parkingAreaId,
      spaceId: spaceId ?? this.spaceId,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      totalPriceMinorUnits: totalPriceMinorUnits ?? this.totalPriceMinorUnits,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ReservationModel &&
            id == other.id &&
            driverId == other.driverId &&
            parkingAreaId == other.parkingAreaId &&
            spaceId == other.spaceId &&
            startTime == other.startTime &&
            endTime == other.endTime &&
            totalPriceMinorUnits == other.totalPriceMinorUnits &&
            currency == other.currency &&
            status == other.status &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    driverId,
    parkingAreaId,
    spaceId,
    startTime,
    endTime,
    totalPriceMinorUnits,
    currency,
    status,
    createdAt,
    updatedAt,
  );
}
