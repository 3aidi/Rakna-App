// Data model for one parking area (a facility/garage), mirroring a single
// Firestore document in `parking_areas/{areaId}`. Used by the driver app
// (map, search, booking price) and the admin web app (area management).
// Plain immutable value object: no queries or business logic live here.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';

/// Lifecycle status of a parking area in `parking_areas/{areaId}`.
/// Only [ParkingAreaStatus.active] areas are shown to drivers and can be
/// booked; `inactive` keeps the record (and its history) but hides it.
/// Stored in Firestore as the enum name string, e.g. `'active'`.
enum ParkingAreaStatus { active, inactive }

/// Parking facility document stored in `parking_areas/{areaId}`.
/// Holds everything the map and booking flow need: display name/address,
/// map coordinates, capacity, and the hourly price. Its individual spaces
/// live in the `spaces` subcollection under this document, and live booking
/// occupancy lives in the sibling `space_locks` subcollection.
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
  /// The document id is passed separately as [id] because Firestore does
  /// not store it inside the document body. Parsing is strict: a missing or
  /// mistyped field throws, and list loaders skip such malformed documents
  /// instead of failing the whole screen (see `parseDocuments`). Numbers
  /// are read as `num` first because Firestore may return int or double.
  /// All timestamps are normalised to UTC; the UI converts to local time.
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

  /// Fallback currency for documents written before the field existed,
  /// and the currency every new area/reservation is created with.
  static const String defaultCurrency = 'EGP';

  /// Firestore document id. Nullable because a not-yet-saved draft area
  /// (built in the admin form before creation) has no id yet.
  final String? id;
  final String name;
  final String address;
  /// Map pin position. Doubles are fine here: coordinates are display
  /// data, unlike money, which is kept in integer minor units below.
  final double latitude;
  final double longitude;
  /// Denormalised capacity count, set from the number of space documents
  /// created with the area, so lists can show capacity without counting
  /// the `spaces` subcollection.
  final int totalSpaces;

  /// Hourly parking rate in minor currency units (for EGP, 100 piastres = 1 EGP).
  /// Money is stored as an integer count of piastres, never as a double
  /// of pounds, so price maths (rate x hours) is exact integer arithmetic
  /// with no floating-point rounding (0.1 + 0.2 style errors). The admin
  /// form's decimal EGP input is converted once, at the write boundary.
  final int hourlyRateMinorUnits;
  /// ISO-style currency code the rate is denominated in, e.g. `'EGP'`.
  final String currency;
  /// Whether drivers can currently see and book this area.
  final ParkingAreaStatus status;
  /// UID of the admin who created/owns this area, kept for accountability.
  final String ownerAdminId;
  /// Creation and last-edit instants, always UTC in Dart.
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this parking area to a Firestore-compatible map.
  /// The [id] is deliberately omitted: it is the document's own id, and
  /// duplicating it in the body would create a second source of truth.
  /// Enums are written as their name string and dates as [Timestamp]s.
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
