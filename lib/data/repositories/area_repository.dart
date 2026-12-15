import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../models/area_model.dart';
import 'repository_helpers.dart';

/// Exception thrown by [AreaRepository] with a user-readable error message.
class AreaRepositoryException extends RepositoryException {
  const AreaRepositoryException(super.message);
}

/// Repository for querying parking area records from Cloud Firestore.
class AreaRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _areas =>
      _firestore.collection(FirestoreConstants.parkingAreasCollection);

  String _mapError(String code) => mapFirestoreError(
    code,
    unavailable:
        'Cannot reach parking service right now. Check your connection and try again.',
    timeout: 'Loading parking areas timed out. Please try again.',
    permission: 'You do not have permission to view parking areas.',
    unauthenticated: 'Please sign in again to view parking areas.',
    fallback: AppStrings.loadParkingAreasFailed,
  );

  Future<T> _guard<T>(Future<T> Function() operation) => guardFirestore(
    operation,
    wrap: AreaRepositoryException.new,
    timeoutMessage: 'Loading parking areas timed out. Please try again.',
    fallbackMessage: AppStrings.loadParkingAreasFailed,
    mapError: _mapError,
    debugScope: FirestoreConstants.parkingAreasCollection,
  );

  /// Returns all active [AreaModel] records in `parking_areas`.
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
