import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import 'model_parsing.dart';

/// Operational status of a space in `parking_areas/{areaId}/spaces/{spaceId}`.
enum SpaceStatus {
  available,
  reserved,
  occupied,
  unavailable;

  static SpaceStatus fromValue(Object? raw) =>
      ModelParsing.parseEnum(values, raw, 'status');
}

/// Individual parking space document stored under the
/// `parking_areas/{areaId}/spaces/{spaceId}` Firestore subcollection.
class SpaceModel {
  SpaceModel({
    this.id,
    required String spaceNumber,
    required this.status,
    required String vehicleType,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : spaceNumber = ModelParsing.validateNonEmpty(spaceNumber, 'spaceNumber'),
       vehicleType = ModelParsing.validateNonEmpty(vehicleType, 'vehicleType'),
       createdAt = ModelParsing.normalizeDateTime(createdAt),
       updatedAt = ModelParsing.normalizeDateTime(updatedAt);

  /// Creates a [SpaceModel] from a Firestore document map.
  factory SpaceModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return SpaceModel(
      id: id,
      spaceNumber: ModelParsing.requireString(map, 'spaceNumber'),
      status: SpaceStatus.fromValue(map[FirestoreConstants.fieldStatus]),
      vehicleType: ModelParsing.requireString(map, 'vehicleType'),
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

  final String? id;
  final String spaceNumber;
  final SpaceStatus status;
  final String vehicleType;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this parking space to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'spaceNumber': spaceNumber,
      FirestoreConstants.fieldStatus: status.name,
      'vehicleType': vehicleType,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt),
    };
  }

  SpaceModel copyWith({
    String? id,
    String? spaceNumber,
    SpaceStatus? status,
    String? vehicleType,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SpaceModel(
      id: id ?? this.id,
      spaceNumber: spaceNumber ?? this.spaceNumber,
      status: status ?? this.status,
      vehicleType: vehicleType ?? this.vehicleType,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SpaceModel &&
            id == other.id &&
            spaceNumber == other.spaceNumber &&
            status == other.status &&
            vehicleType == other.vehicleType &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, spaceNumber, status, vehicleType, createdAt, updatedAt);
}
