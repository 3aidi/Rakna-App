import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';

/// Individual parking space document stored under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
class SpaceModel {
  const SpaceModel({
    this.id,
    required this.spaceNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [SpaceModel] from a Firestore document map.
  factory SpaceModel.fromMap(Map<String, dynamic> map, {String? id}) {
    return SpaceModel(
      id: id,
      spaceNumber:
          (map[FirestoreConstants.fieldSpaceNumber] as String).trim(),
      createdAt: (map[FirestoreConstants.fieldCreatedAt] as Timestamp)
          .toDate()
          .toUtc(),
      updatedAt: (map[FirestoreConstants.fieldUpdatedAt] as Timestamp)
          .toDate()
          .toUtc(),
    );
  }

  final String? id;
  final String spaceNumber;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this parking space to a Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      FirestoreConstants.fieldSpaceNumber: spaceNumber,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt.toUtc()),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt.toUtc()),
    };
  }
}
