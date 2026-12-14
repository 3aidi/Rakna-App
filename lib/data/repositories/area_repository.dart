import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../models/area_model.dart';
import 'repository_helpers.dart';

/// Exception thrown by [AreaRepository] with a user-readable error message.
class AreaRepositoryException implements Exception {
  const AreaRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository for querying parking area records from Cloud Firestore.
class AreaRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<AreaModel> get _areasRef => _firestore
      .collection(FirestoreConstants.parkingAreasCollection)
      .withConverter<AreaModel>(
        fromFirestore: (snapshot, _) =>
            AreaModel.fromMap(snapshot.data()!, id: snapshot.id),
        toFirestore: (area, _) => area.toMap(),
      );

  /// Returns all active [AreaModel] records in `parking_areas`.
  Future<List<AreaModel>> getActiveAreas() async {
    try {
      final snapshot = await _areasRef
          .where(
            FirestoreConstants.fieldStatus,
            isEqualTo: ParkingAreaStatus.active.name,
          )
          .get()
          .timeout(repositoryTimeout);

      // Skip malformed records instead of failing the map load.
      return parseDocsSkippingMalformed(snapshot.docs)
          .where((area) => area.status == ParkingAreaStatus.active)
          .toList(growable: false);
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Loading parking areas timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      debugLogFirestoreError(FirestoreConstants.parkingAreasCollection, e);
      throw AreaRepositoryException(_mapError(e.code));
    } catch (_) {
      throw const AreaRepositoryException(AppStrings.loadParkingAreasFailed);
    }
  }

  /// Fetches a single [AreaModel] by [areaId], returning `null` if not found.
  Future<AreaModel?> getAreaById(String areaId) async {
    final normalizedId = areaId.trim();

    try {
      final doc = await _areasRef
          .doc(normalizedId)
          .get()
          .timeout(repositoryTimeout);
      if (!doc.exists) return null;
      return doc.data();
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Loading parking areas timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      debugLogFirestoreError(
        '${FirestoreConstants.parkingAreasCollection}/$normalizedId',
        e,
      );
      throw AreaRepositoryException(_mapError(e.code));
    } catch (_) {
      throw const AreaRepositoryException(AppStrings.loadParkingAreasFailed);
    }
  }

  String _mapError(String code) => mapFirestoreError(
    code,
    unavailable:
        'Cannot reach parking service right now. Check your connection and try again.',
    deadlineExceeded: 'Loading parking areas timed out. Please try again.',
    permissionDenied: 'You do not have permission to view parking areas.',
    unauthenticated: 'Please sign in again to view parking areas.',
    fallback: AppStrings.loadParkingAreasFailed,
  );
}
