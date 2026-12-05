import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, kDebugMode, visibleForTesting;

import '../../../core/constants/app_strings.dart';
import '../../../core/constants/firestore_constants.dart';
import '../../../core/utils/geohash_utils.dart';
import '../../models/area_model.dart';
import '../../repositories/area_repository.dart';

/// Raw document payload returned by a range query before model parsing.
@visibleForTesting
typedef RawAreaDocument = ({String id, Map<String, dynamic> data});

/// Cloud Firestore implementation of [AreaRepository].
class FirebaseAreaRepository implements AreaRepository {
  FirebaseAreaRepository({
    FirebaseFirestore? firestore,
    @visibleForTesting
    Future<List<RawAreaDocument>> Function(GeohashRange range)? queryRange,
  }) : _firestoreOverride = firestore,
       _queryRangeOverride = queryRange;

  static const Duration _queryTimeout = Duration(seconds: 10);

  final FirebaseFirestore? _firestoreOverride;
  final Future<List<RawAreaDocument>> Function(GeohashRange range)?
  _queryRangeOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  @override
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

      final rangeResults = await Future.wait(ranges.map(_executeRangeQuery))
          .timeout(_queryTimeout);

      final seenIds = <String>{};
      final results = <AreaModel>[];

      for (final docs in rangeResults) {
        for (final doc in docs) {
          if (!seenIds.add(doc.id)) continue;
          try {
            final area = AreaModel.fromMap(doc.data, id: doc.id);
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

  Future<List<RawAreaDocument>> _executeRangeQuery(GeohashRange range) async {
    final override = _queryRangeOverride;
    if (override != null) {
      return override(range);
    }

    final snapshot = await _firestore
        .collection(FirestoreConstants.parkingAreasCollection)
        .where(
          FirestoreConstants.fieldStatus,
          isEqualTo: ParkingAreaStatus.active.name,
        )
        .orderBy(FirestoreConstants.fieldGeohash)
        .startAt(<Object?>[range.start])
        .endAt(<Object?>[range.end])
        .get();

    return snapshot.docs
        .map((doc) => (id: doc.id, data: doc.data()))
        .toList(growable: false);
  }
}
