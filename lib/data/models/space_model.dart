// Data model for one individual parking space, mirroring a document in
// `parking_areas/{areaId}/spaces/{spaceId}`. Created by the admin app,
// listed by the driver booking flow when choosing a space.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';

/// Individual parking space document stored under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
/// Deliberately minimal: a space has no stored `status`/occupied flag.
/// Whether it is free for a given time window is derived from the booked
/// intervals in the area's `space_locks` subcollection, because occupancy
/// depends on the requested time, not on a single current state.
class SpaceModel {
  const SpaceModel({
    this.id,
    required this.spaceNumber,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [SpaceModel] from a Firestore document map.
  /// [id] is the Firestore document id (not stored in the body); parsing
  /// is strict and timestamps are normalised to UTC.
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

  /// Firestore document id; this is what reservations and lock documents
  /// reference. Null only before the space has been saved.
  final String? id;
  /// Human-facing label painted on the ground, e.g. `'A01'`. Display and
  /// sorting only — identity is always the document [id].
  final String spaceNumber;
  /// Creation and last-edit instants, always UTC in Dart.
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this parking space to a Firestore-compatible map.
  /// Omits [id] (it is the document id); dates become UTC [Timestamp]s.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      FirestoreConstants.fieldSpaceNumber: spaceNumber,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt.toUtc()),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt.toUtc()),
    };
  }
}
