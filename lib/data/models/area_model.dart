import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';

/// Lifecycle status of a parking area in `parking_areas/{areaId}`.
enum ParkingAreaStatus { active, inactive }

/// Parking facility document stored in `parking_areas/{areaId}`.
class AreaModel {
  const AreaModel({
    this.id,
    required this.name,
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.totalSpaces,
    required this.hourlyRateMinorUnits,
    this.currency = defaultCurrency,
    required this.status,
    required this.ownerAdminId,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates an [AreaModel] from a Firestore document map.
  factory AreaModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return AreaModel(
      id: id,
      name: (map['name'] as String).trim(),
      address: (map['address'] as String).trim(),
      latitude: (map['latitude'] as num).toDouble(),
      longitude: (map['longitude'] as num).toDouble(),
      totalSpaces: (map['totalSpaces'] as num).toInt(),
      hourlyRateMinorUnits: (map['hourlyRateMinorUnits'] as num).toInt(),
      currency: (map['currency'] as String?)?.trim() ?? defaultCurrency,
      status: ParkingAreaStatus.values.byName(
        map[FirestoreConstants.fieldStatus] as String,
      ),
      ownerAdminId: (map['ownerAdminId'] as String).trim(),
      createdAt: (map[FirestoreConstants.fieldCreatedAt] as Timestamp)
          .toDate()
          .toUtc(),
      updatedAt: (map[FirestoreConstants.fieldUpdatedAt] as Timestamp)
          .toDate()
          .toUtc(),
    );
  }

  static const String defaultCurrency = 'EGP';

  final String? id;
  final String name;
  final String address;
  final double latitude;
  final double longitude;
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
      'totalSpaces': totalSpaces,
      'hourlyRateMinorUnits': hourlyRateMinorUnits,
      'currency': currency,
      FirestoreConstants.fieldStatus: status.name,
      'ownerAdminId': ownerAdminId,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt.toUtc()),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt.toUtc()),
    };
  }
}
