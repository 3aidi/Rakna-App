import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../models/area_model.dart';

/// Exception thrown by [AreaRepository] with a user-readable error message.
class AreaRepositoryException implements Exception {
  const AreaRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository for querying parking area records from Cloud Firestore.
class AreaRepository {
  static const Duration _queryTimeout = Duration(seconds: 10);

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Returns all active [AreaModel] records in `parking_areas`.
  Future<List<AreaModel>> getActiveAreas() async {
    try {
      final snapshot = await _firestore
          .collection(FirestoreConstants.parkingAreasCollection)
          .where(
            FirestoreConstants.fieldStatus,
            isEqualTo: ParkingAreaStatus.active.name,
          )
          .get()
          .timeout(_queryTimeout);

      final results = <AreaModel>[];
      for (final doc in snapshot.docs) {
        try {
          final area = AreaModel.fromMap(doc.data(), id: doc.id);
          if (area.status == ParkingAreaStatus.active) {
            results.add(area);
          }
        } catch (_) {
          // Skip malformed records instead of failing the map load.
        }
      }
      return results;
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Loading parking areas timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.parkingAreasCollection} '
          'error [${e.code}]: ${e.message}',
        );
      }
      throw AreaRepositoryException(_mapFirestoreError(e.code));
    } catch (_) {
      throw const AreaRepositoryException(AppStrings.loadParkingAreasFailed);
    }
  }

  /// Fetches a single [AreaModel] by [areaId], returning `null` if not found.
  Future<AreaModel?> getAreaById(String areaId) async {
    final normalizedId = areaId.trim();

    try {
      final doc = await _firestore
          .collection(FirestoreConstants.parkingAreasCollection)
          .doc(normalizedId)
          .get()
          .timeout(_queryTimeout);
      final data = doc.data();
      if (!doc.exists || data == null) return null;
      return AreaModel.fromMap(data, id: doc.id);
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Loading parking areas timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.parkingAreasCollection}/$normalizedId '
          'error [${e.code}]: ${e.message}',
        );
      }
      throw AreaRepositoryException(_mapFirestoreError(e.code));
    } catch (_) {
      throw const AreaRepositoryException(AppStrings.loadParkingAreasFailed);
    }
  }

  String _mapFirestoreError(String code) {
    switch (code) {
      case 'unavailable':
        return 'Cannot reach parking service right now. Check your connection and try again.';
      case 'deadline-exceeded':
        return 'Loading parking areas timed out. Please try again.';
      case 'permission-denied':
        return 'You do not have permission to view parking areas.';
      case 'unauthenticated':
        return 'Please sign in again to view parking areas.';
      default:
        return AppStrings.loadParkingAreasFailed;
    }
  }
}
