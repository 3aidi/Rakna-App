import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../../core/utils/geohash_utils.dart';
import '../models/area_model.dart';
import '../models/model_parsing.dart';

/// Geographic bounding box representing the currently visible map viewport.
class GeoViewportBounds {
  const GeoViewportBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  final double south;
  final double west;
  final double north;
  final double east;

  /// Returns `true` if ([latitude], [longitude]) falls within these bounds.
  bool contains(double latitude, double longitude) {
    return latitude >= south &&
        latitude <= north &&
        longitude >= west &&
        longitude <= east;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoViewportBounds &&
          south == other.south &&
          west == other.west &&
          north == other.north &&
          east == other.east;

  @override
  int get hashCode => Object.hash(south, west, north, east);
}

/// Exception thrown by [AreaRepository] with a user-readable error message.
class AreaRepositoryException implements Exception {
  const AreaRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository for querying parking area records from Cloud Firestore.
class AreaRepository {
  AreaRepository({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  static const Duration _queryTimeout = Duration(seconds: 10);

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  /// Returns active [AreaModel] records inside [bounds].
  Future<List<AreaModel>> getActiveAreasInBounds(
    GeoViewportBounds bounds,
  ) async {
    try {
      final ranges = GeohashUtils.queryRangesForBounds(
        south: bounds.south,
        west: bounds.west,
        north: bounds.north,
        east: bounds.east,
      );

      final rangeSnapshots = await Future.wait(ranges.map(_executeRangeQuery))
          .timeout(_queryTimeout);

      final seenIds = <String>{};
      final results = <AreaModel>[];

      for (final snapshot in rangeSnapshots) {
        for (final doc in snapshot.docs) {
          if (!seenIds.add(doc.id)) continue;
          try {
            final area = AreaModel.fromMap(doc.data(), id: doc.id);
            if (area.status == ParkingAreaStatus.active &&
                bounds.contains(area.latitude, area.longitude)) {
              results.add(area);
            }
          } on FormatException {
            // Skip malformed records instead of failing the entire viewport.
          }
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

  /// Searches all active [AreaModel] records in `parking_areas` matching
  /// [query] by area name (case-insensitive), regardless of map viewport bounds.
  Future<List<AreaModel>> searchActiveAreasByName(String query) async {
    final trimmedQuery = query.trim().toLowerCase();
    if (trimmedQuery.isEmpty) {
      return const <AreaModel>[];
    }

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
          if (area.status == ParkingAreaStatus.active &&
              area.name.toLowerCase().contains(trimmedQuery)) {
            results.add(area);
          }
        } on FormatException {
          // Skip malformed records instead of failing search.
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
          'search error [${e.code}]: ${e.message}',
        );
      }
      throw AreaRepositoryException(_mapFirestoreError(e.code));
    } catch (_) {
      throw const AreaRepositoryException(AppStrings.loadParkingAreasFailed);
    }
  }

  /// Fetches a single [AreaModel] by [areaId], returning `null` if not found.
  Future<AreaModel?> getAreaById(String areaId) async {
    final normalizedId = ModelParsing.validateNonEmpty(areaId, 'areaId');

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
    } on FormatException {
      throw const AreaRepositoryException(AppStrings.loadParkingAreasFailed);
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
      case 'failed-precondition':
        return 'Parking query requires a Firestore index on ${FirestoreConstants.parkingAreasCollection} (${FirestoreConstants.fieldStatus}, ${FirestoreConstants.fieldGeohash}).';
      default:
        return AppStrings.loadParkingAreasFailed;
    }
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _executeRangeQuery(
    GeohashRange range,
  ) {
    return _firestore
        .collection(FirestoreConstants.parkingAreasCollection)
        .where(
          FirestoreConstants.fieldStatus,
          isEqualTo: ParkingAreaStatus.active.name,
        )
        .orderBy(FirestoreConstants.fieldGeohash)
        .startAt(<Object?>[range.start])
        .endAt(<Object?>[range.end])
        .get();
  }
}
