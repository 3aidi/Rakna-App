import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import 'model_parsing.dart';

/// Admin-managed static status field on `parking_areas/{areaId}/spaces/{spaceId}`.
///
/// Time-interval booking availability is driven exclusively by
/// `parking_areas/{areaId}/space_locks/{spaceId}` (`activeSlots`), not by this
/// field, and driver reservations/cancellations do not mutate `spaces.status`.
enum SpaceStatus {
  free,
  reserved;

  static SpaceStatus fromValue(Object? raw) =>
      ModelParsing.parseEnum(values, raw, FirestoreConstants.fieldStatus);
}

/// Individual parking space document stored under the
/// `parking_areas/{areaId}/spaces/{spaceId}` Firestore subcollection.
class SpaceModel {
  SpaceModel({
    this.id,
    required String spaceNumber,
    required this.status,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : spaceNumber = ModelParsing.validateNonEmpty(
         spaceNumber,
         FirestoreConstants.fieldSpaceNumber,
       ),
       createdAt = ModelParsing.normalizeDateTime(createdAt),
       updatedAt = ModelParsing.normalizeDateTime(updatedAt);

  /// Creates a [SpaceModel] from a Firestore document map.
  factory SpaceModel.fromMap(Map<String, dynamic> map, {String? id}) {
    if (map.containsKey('vehicleType')) {
      throw const FormatException(
        'Field "vehicleType" is no longer supported in SpaceModel.',
      );
    }

    return SpaceModel(
      id: id,
      spaceNumber: ModelParsing.requireString(
        map,
        FirestoreConstants.fieldSpaceNumber,
      ),
      status: SpaceStatus.fromValue(map[FirestoreConstants.fieldStatus]),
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
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this parking space to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      FirestoreConstants.fieldSpaceNumber: spaceNumber,
      FirestoreConstants.fieldStatus: status.name,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt),
    };
  }

  SpaceModel copyWith({
    String? id,
    String? spaceNumber,
    SpaceStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return SpaceModel(
      id: id ?? this.id,
      spaceNumber: spaceNumber ?? this.spaceNumber,
      status: status ?? this.status,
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
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode =>
      Object.hash(id, spaceNumber, status, createdAt, updatedAt);
}
