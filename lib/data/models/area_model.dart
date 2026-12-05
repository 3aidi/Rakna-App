import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import 'model_parsing.dart';

/// Lifecycle status of a parking area in `parking_areas/{areaId}`.
enum ParkingAreaStatus {
  active,
  inactive;

  static ParkingAreaStatus fromValue(Object? raw) =>
      ModelParsing.parseEnum(values, raw, 'status');
}

/// Parking facility document stored in the `parking_areas/{areaId}`
/// Firestore collection.
///
/// Does not store `availableSpaces`: availability is computed from space
/// records and non-overlapping reservations for a requested time interval.
class AreaModel {
  AreaModel({
    this.id,
    required String name,
    required String address,
    required this.latitude,
    required this.longitude,
    required String geohash,
    required int totalSpaces,
    required int hourlyRateMinorUnits,
    String currency = defaultCurrency,
    required this.status,
    required String ownerAdminId,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : name = ModelParsing.validateNonEmpty(name, 'name'),
       address = ModelParsing.validateNonEmpty(address, 'address'),
       geohash = ModelParsing.validateNonEmpty(geohash, 'geohash'),
       totalSpaces = ModelParsing.validateNonNegative(
         totalSpaces,
         'totalSpaces',
       ),
       hourlyRateMinorUnits = ModelParsing.validateNonNegative(
         hourlyRateMinorUnits,
         'hourlyRateMinorUnits',
       ),
       currency = ModelParsing.validateNonEmpty(currency, 'currency'),
       ownerAdminId = ModelParsing.validateNonEmpty(
         ownerAdminId,
         'ownerAdminId',
       ),
       createdAt = ModelParsing.normalizeDateTime(createdAt),
       updatedAt = ModelParsing.normalizeDateTime(updatedAt) {
    ModelParsing.validateCoordinates(latitude: latitude, longitude: longitude);
  }

  /// Creates an [AreaModel] from a Firestore document map.
  factory AreaModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final latitude = ModelParsing.requireFiniteDouble(map, 'latitude');
    final longitude = ModelParsing.requireFiniteDouble(map, 'longitude');
    try {
      ModelParsing.validateCoordinates(
        latitude: latitude,
        longitude: longitude,
      );
    } on ArgumentError catch (e) {
      throw FormatException(e.message?.toString() ?? 'Invalid coordinates.');
    }

    return AreaModel(
      id: id,
      name: ModelParsing.requireString(map, 'name'),
      address: ModelParsing.requireString(map, 'address'),
      latitude: latitude,
      longitude: longitude,
      geohash: ModelParsing.requireString(map, FirestoreConstants.fieldGeohash),
      totalSpaces: ModelParsing.requireNonNegativeInt(map, 'totalSpaces'),
      hourlyRateMinorUnits: ModelParsing.requireNonNegativeInt(
        map,
        'hourlyRateMinorUnits',
      ),
      currency: ModelParsing.parseCurrency(map),
      status: ParkingAreaStatus.fromValue(map[FirestoreConstants.fieldStatus]),
      ownerAdminId: ModelParsing.requireString(map, 'ownerAdminId'),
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

  final String? id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
  final String geohash;
  final int totalSpaces;

  /// Hourly parking rate in minor currency units (for EGP, 100 piastres = 1 EGP).
  final int hourlyRateMinorUnits;
  final String currency;
  final ParkingAreaStatus status;
  final String ownerAdminId;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this parking area to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'name': name,
      'address': address,
      'latitude': latitude,
      'longitude': longitude,
      FirestoreConstants.fieldGeohash: geohash,
      'totalSpaces': totalSpaces,
      'hourlyRateMinorUnits': hourlyRateMinorUnits,
      'currency': currency,
      FirestoreConstants.fieldStatus: status.name,
      'ownerAdminId': ownerAdminId,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt),
    };
  }

  AreaModel copyWith({
    String? id,
    String? name,
    String? address,
    double? latitude,
    double? longitude,
    String? geohash,
    int? totalSpaces,
    int? hourlyRateMinorUnits,
    String? currency,
    ParkingAreaStatus? status,
    String? ownerAdminId,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return AreaModel(
      id: id ?? this.id,
      name: name ?? this.name,
      address: address ?? this.address,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      geohash: geohash ?? this.geohash,
      totalSpaces: totalSpaces ?? this.totalSpaces,
      hourlyRateMinorUnits: hourlyRateMinorUnits ?? this.hourlyRateMinorUnits,
      currency: currency ?? this.currency,
      status: status ?? this.status,
      ownerAdminId: ownerAdminId ?? this.ownerAdminId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AreaModel &&
            id == other.id &&
            name == other.name &&
            address == other.address &&
            latitude == other.latitude &&
            longitude == other.longitude &&
            geohash == other.geohash &&
            totalSpaces == other.totalSpaces &&
            hourlyRateMinorUnits == other.hourlyRateMinorUnits &&
            currency == other.currency &&
            status == other.status &&
            ownerAdminId == other.ownerAdminId &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    address,
    latitude,
    longitude,
    geohash,
    totalSpaces,
    hourlyRateMinorUnits,
    currency,
    status,
    ownerAdminId,
    createdAt,
    updatedAt,
  );
}
