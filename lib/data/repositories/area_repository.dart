// Read-only access to parking areas for the driver app: list the active
// areas for the map/search and fetch one area by id. Talks to the
// `parking_areas` collection. All writes live in AdminAreaRepository, so
// the driver side can never mutate area data through this class.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../models/area_model.dart';
import 'repository_helpers.dart';

/// Exception thrown by [AreaRepository] with a user-readable error message.
/// The UI catches this type specifically and shows its message; raw
/// Firebase errors never reach the screen.
class AreaRepositoryException extends RepositoryException {
  const AreaRepositoryException(super.message);
}

/// Repository for querying parking area records from Cloud Firestore.
/// Every call runs through [_guard], which applies the shared timeout and
/// translates Firestore failures into [AreaRepositoryException] messages.
class AreaRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _areas =>
      _firestore.collection(FirestoreConstants.parkingAreasCollection);

  /// This repository's wording for each Firestore error code.
  String _mapError(String code) => mapFirestoreError(
    code,
    unavailable:
        'Cannot reach parking service right now. Check your connection and try again.',
    timeout: 'Loading parking areas timed out. Please try again.',
    permission: 'You do not have permission to view parking areas.',
    unauthenticated: 'Please sign in again to view parking areas.',
    fallback: AppStrings.loadParkingAreasFailed,
  );

  /// Runs [operation] with the shared timeout + error translation,
  /// wrapping failures as [AreaRepositoryException].
  Future<T> _guard<T>(Future<T> Function() operation) => guardFirestore(
    operation,
    wrap: AreaRepositoryException.new,
    timeoutMessage: 'Loading parking areas timed out. Please try again.',
    fallbackMessage: AppStrings.loadParkingAreasFailed,
    mapError: _mapError,
    debugScope: FirestoreConstants.parkingAreasCollection,
  );

  /// Returns all active [AreaModel] records in `parking_areas`.
  /// The `where status == active` filter runs server-side so inactive
  /// areas are never even downloaded; the client-side re-check in
  /// [parseDocuments] is a cheap belt-and-braces guard. Malformed area
  /// documents are skipped rather than failing the whole load. Throws
  /// [AreaRepositoryException] with a readable message on failure.
  Future<List<AreaModel>> getActiveAreas() {
    return _guard(() async {
      final snapshot = await _areas
          .where(
            FirestoreConstants.fieldStatus,
            isEqualTo: ParkingAreaStatus.active.name,
          )
          .get();
      return parseDocuments(
        snapshot.docs,
        (doc) => AreaModel.fromMap(doc.data(), id: doc.id),
        where: (area) => area.status == ParkingAreaStatus.active,
      );
    });
  }

  /// Fetches a single [AreaModel] by [areaId], returning `null` if not found.
  /// "Not found" returns null (a normal outcome the caller handles),
  /// while network/permission failures throw [AreaRepositoryException] —
  /// the two must not be confused, or an offline user would be told the
  /// area does not exist.
  Future<AreaModel?> getAreaById(String areaId) {
    final normalizedId = areaId.trim();
    return _guard(() async {
      final doc = await _areas.doc(normalizedId).get();
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return AreaModel.fromMap(data, id: doc.id);
    });
  }
}
