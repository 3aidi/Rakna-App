import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../../core/utils/booking_utils.dart';
import '../../core/utils/geohash_utils.dart';
import '../models/area_model.dart';
import '../models/model_parsing.dart';
import '../models/reservation_model.dart';
import '../models/space_model.dart';
import 'area_repository.dart' show AreaRepositoryException;

export 'area_repository.dart' show AreaRepositoryException;

/// Repository for Admin management of parking area records in Cloud Firestore
/// (`parking_areas/{areaId}`).
class AdminAreaRepository {
  AdminAreaRepository({FirebaseFirestore? firestore})
    : _firestoreOverride = firestore;

  static const Duration _operationTimeout = Duration(seconds: 10);
  static const int _geohashPrecision = GeohashUtils.defaultEncodePrecision;
  static const int _maxBatchOperations = 499;

  final FirebaseFirestore? _firestoreOverride;

  FirebaseFirestore get _firestore =>
      _firestoreOverride ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _areasCollection =>
      _firestore.collection(FirestoreConstants.parkingAreasCollection);

  /// Returns all [AreaModel] records (both active and inactive) for Admin
  /// management, sorted alphabetically by name.
  Future<List<AreaModel>> getAllAreas() async {
    try {
      final snapshot = await _areasCollection.get().timeout(_operationTimeout);

      final areas = <AreaModel>[];
      for (final doc in snapshot.docs) {
        try {
          areas.add(AreaModel.fromMap(doc.data(), id: doc.id));
        } on FormatException catch (e) {
          if (kDebugMode) {
            debugPrint(
              'Skipping malformed parking area '
              '${FirestoreConstants.parkingAreasCollection}/${doc.id}: $e',
            );
          }
        }
      }

      areas.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      return areas;
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Loading parking areas timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.parkingAreasCollection} '
          'getAllAreas error [${e.code}]: ${e.message}',
        );
      }
      throw AreaRepositoryException(
        _mapFirestoreError(e.code, fallback: AppStrings.loadParkingAreasFailed),
      );
    } catch (_) {
      throw const AreaRepositoryException(AppStrings.loadParkingAreasFailed);
    }
  }

  /// Creates a new parking area document under `parking_areas/{areaId}` using
  /// the exact [AreaModel] schema (`currency: 'EGP'`, 7-character geohash) and,
  /// when [initialSpaceNumbers] is non-empty, atomically creates its initial
  /// `spaces/{spaceId}` documents in the same [WriteBatch].
  Future<AreaModel> createArea({
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required double hourlyRateEgp,
    required String ownerAdminId,
    ParkingAreaStatus status = ParkingAreaStatus.active,
    List<String> initialSpaceNumbers = const <String>[],
  }) async {
    if (initialSpaceNumbers.length > _maxBatchOperations) {
      throw ArgumentError.value(
        initialSpaceNumbers.length,
        'initialSpaceNumbers',
        'must not exceed $_maxBatchOperations spaces in an atomic create batch',
      );
    }

    final normalizedSpaces = <String>[];
    final seenSpaces = <String>{};
    final duplicateSpaces = <String>[];
    for (final rawNumber in initialSpaceNumbers) {
      final normalized = ModelParsing.validateNonEmpty(
        rawNumber,
        FirestoreConstants.fieldSpaceNumber,
      );
      if (!seenSpaces.add(normalized.toLowerCase())) {
        duplicateSpaces.add(normalized);
      }
      normalizedSpaces.add(normalized);
    }
    if (duplicateSpaces.isNotEmpty) {
      final preview = duplicateSpaces.toSet().take(5).join(', ');
      throw AreaRepositoryException(
        'Batch contains duplicate space numbers: $preview.',
      );
    }

    final hourlyRateMinorUnits = _egpToMinorUnits(hourlyRateEgp);
    ModelParsing.validateCoordinates(latitude: latitude, longitude: longitude);
    final geohash = GeohashUtils.encode(
      latitude,
      longitude,
      precision: _geohashPrecision,
    );
    final now = DateTime.now().toUtc();
    final draft = AreaModel(
      name: name,
      address: address,
      latitude: latitude,
      longitude: longitude,
      geohash: geohash,
      totalSpaces: normalizedSpaces.length,
      hourlyRateMinorUnits: hourlyRateMinorUnits,
      currency: AreaModel.defaultCurrency,
      status: status,
      ownerAdminId: ownerAdminId,
      createdAt: now,
      updatedAt: now,
    );
    final spaceDrafts = normalizedSpaces
        .map(
          (number) => SpaceModel(
            spaceNumber: number,
            status: SpaceStatus.free,
            createdAt: now,
            updatedAt: now,
          ),
        )
        .toList(growable: false);

    try {
      final docRef = _areasCollection.doc();
      if (spaceDrafts.isEmpty) {
        await docRef.set(draft.toMap()).timeout(_operationTimeout);
      } else {
        final spacesCollection = docRef.collection(
          FirestoreConstants.spacesSubcollection,
        );
        final batch = _firestore.batch();
        batch.set(docRef, draft.toMap());
        for (final space in spaceDrafts) {
          batch.set(spacesCollection.doc(), space.toMap());
        }
        await batch.commit().timeout(_operationTimeout);
      }
      return draft.copyWith(id: docRef.id);
    } on AreaRepositoryException {
      rethrow;
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Saving parking area timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.parkingAreasCollection} '
          'createArea error [${e.code}]: ${e.message}',
        );
      }
      throw AreaRepositoryException(
        _mapFirestoreError(
          e.code,
          fallback: 'Could not create parking area right now.',
        ),
      );
    } catch (_) {
      throw const AreaRepositoryException(
        'Could not create parking area right now.',
      );
    }
  }

  /// Updates editable fields of an existing parking area, recalculating
  /// `geohash` when coordinates change and preserving `totalSpaces`,
  /// `currency`, `ownerAdminId`, and `createdAt`.
  Future<AreaModel> updateArea({
    required String areaId,
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required double hourlyRateEgp,
    ParkingAreaStatus? status,
  }) async {
    final normalizedId = ModelParsing.validateNonEmpty(areaId, 'areaId');
    final trimmedName = ModelParsing.validateNonEmpty(name, 'name');
    final trimmedAddress = ModelParsing.validateNonEmpty(address, 'address');
    ModelParsing.validateCoordinates(latitude: latitude, longitude: longitude);
    final hourlyRateMinorUnits = _egpToMinorUnits(hourlyRateEgp);

    try {
      final docRef = _areasCollection.doc(normalizedId);
      final snapshot = await docRef.get().timeout(_operationTimeout);
      final data = snapshot.data();
      if (!snapshot.exists || data == null) {
        throw const AreaRepositoryException('Parking area was not found.');
      }

      final existing = AreaModel.fromMap(data, id: normalizedId);
      final coordinatesChanged =
          latitude != existing.latitude || longitude != existing.longitude;
      final nextGeohash = coordinatesChanged
          ? GeohashUtils.encode(
              latitude,
              longitude,
              precision: _geohashPrecision,
            )
          : existing.geohash;
      final nextStatus = status ?? existing.status;
      final now = DateTime.now().toUtc();

      await docRef
          .update(<String, dynamic>{
            'name': trimmedName,
            'address': trimmedAddress,
            'latitude': latitude,
            'longitude': longitude,
            FirestoreConstants.fieldGeohash: nextGeohash,
            'hourlyRateMinorUnits': hourlyRateMinorUnits,
            FirestoreConstants.fieldStatus: nextStatus.name,
            FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(now),
          })
          .timeout(_operationTimeout);

      return existing.copyWith(
        name: trimmedName,
        address: trimmedAddress,
        latitude: latitude,
        longitude: longitude,
        geohash: nextGeohash,
        hourlyRateMinorUnits: hourlyRateMinorUnits,
        status: nextStatus,
        updatedAt: now,
      );
    } on AreaRepositoryException {
      rethrow;
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Saving parking area timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.parkingAreasCollection}/$normalizedId '
          'updateArea error [${e.code}]: ${e.message}',
        );
      }
      throw AreaRepositoryException(
        _mapFirestoreError(
          e.code,
          fallback: 'Could not update parking area right now.',
        ),
      );
    } on FormatException {
      throw const AreaRepositoryException(
        'Existing parking area data is invalid and cannot be updated.',
      );
    } catch (_) {
      throw const AreaRepositoryException(
        'Could not update parking area right now.',
      );
    }
  }

  /// Safely deletes `parking_areas/{areaId}` only when it has no spaces, no
  /// active lock slots, and no blocking (`pending` or `confirmed`)
  /// reservations. Cleans up any expired `space_locks` documents in the same
  /// batch so no orphaned subcollections remain.
  Future<void> deleteArea(String areaId) async {
    final normalizedId = ModelParsing.validateNonEmpty(areaId, 'areaId');

    try {
      final areaRef = _areasCollection.doc(normalizedId);

      final spacesSnapshot = await areaRef
          .collection(FirestoreConstants.spacesSubcollection)
          .limit(1)
          .get()
          .timeout(_operationTimeout);
      if (spacesSnapshot.docs.isNotEmpty) {
        throw const AreaRepositoryException(
          'Cannot delete a parking area that still has spaces. Delete all spaces first.',
        );
      }

      final now = DateTime.now().toUtc();
      final lockSnapshot = await areaRef
          .collection(FirestoreConstants.spaceLocksSubcollection)
          .get()
          .timeout(_operationTimeout);
      for (final doc in lockSnapshot.docs) {
        if (_hasActiveLockSlot(doc.data(), now)) {
          throw const AreaRepositoryException(
            'Cannot delete a parking area with active bookings or locks.',
          );
        }
      }

      final reservationsSnapshot = await _firestore
          .collection(FirestoreConstants.reservationsCollection)
          .where(FirestoreConstants.fieldParkingAreaId, isEqualTo: normalizedId)
          .get()
          .timeout(_operationTimeout);
      for (final doc in reservationsSnapshot.docs) {
        if (_isBlockingReservation(doc.data())) {
          throw const AreaRepositoryException(
            'Cannot delete a parking area with active bookings or locks.',
          );
        }
      }

      final lockDocs = lockSnapshot.docs;
      for (
        var start = 0;
        start < lockDocs.length;
        start += _maxBatchOperations
      ) {
        final end = (start + _maxBatchOperations > lockDocs.length)
            ? lockDocs.length
            : start + _maxBatchOperations;
        final isLastChunk = end == lockDocs.length;
        final batch = _firestore.batch();
        for (var i = start; i < end; i++) {
          batch.delete(lockDocs[i].reference);
        }
        if (isLastChunk) {
          batch.delete(areaRef);
        }
        await batch.commit().timeout(_operationTimeout);
      }

      if (lockDocs.isEmpty) {
        await areaRef.delete().timeout(_operationTimeout);
      }
    } on AreaRepositoryException {
      rethrow;
    } on TimeoutException {
      throw const AreaRepositoryException(
        'Deleting parking area timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      if (kDebugMode) {
        debugPrint(
          'Firestore ${FirestoreConstants.parkingAreasCollection}/$normalizedId '
          'deleteArea error [${e.code}]: ${e.message}',
        );
      }
      throw AreaRepositoryException(
        _mapFirestoreError(
          e.code,
          fallback: 'Could not delete parking area right now.',
        ),
      );
    } catch (_) {
      throw const AreaRepositoryException(
        'Could not delete parking area right now.',
      );
    }
  }

  int _egpToMinorUnits(double hourlyRateEgp) {
    if (!hourlyRateEgp.isFinite || hourlyRateEgp < 0) {
      throw ArgumentError.value(
        hourlyRateEgp,
        'hourlyRateEgp',
        'must be a finite non-negative amount',
      );
    }
    return (hourlyRateEgp * 100).round();
  }

  bool _hasActiveLockSlot(Map<String, dynamic> lockData, DateTime now) {
    final rawSlots = lockData[FirestoreConstants.fieldActiveSlots];
    if (rawSlots is! List) return false;
    for (final entry in rawSlots) {
      if (entry is! Map<String, dynamic>) continue;
      try {
        final startTime = ModelParsing.requireTimestamp(
          entry,
          FirestoreConstants.fieldStartTime,
        );
        final endTime = ModelParsing.requireTimestamp(
          entry,
          FirestoreConstants.fieldEndTime,
        );
        if (endTime.isAfter(startTime) && endTime.isAfter(now)) {
          return true;
        }
      } on FormatException {
        // Ignore malformed lock entries instead of permanently blocking deletion.
      }
    }
    return false;
  }

  bool _isBlockingReservation(Map<String, dynamic> data) {
    try {
      final status = ReservationStatus.fromValue(
        data[FirestoreConstants.fieldStatus],
      );
      return BookingUtils.reservationBlocksAvailability(status);
    } on FormatException {
      return false;
    }
  }

  String _mapFirestoreError(String code, {required String fallback}) {
    switch (code) {
      case 'unavailable':
        return 'Cannot reach parking service right now. Check your connection and try again.';
      case 'deadline-exceeded':
        return 'Parking area request timed out. Please try again.';
      case 'permission-denied':
        return 'You do not have permission to manage parking areas.';
      case 'unauthenticated':
        return 'Please sign in again to manage parking areas.';
      case 'not-found':
        return 'Parking area was not found.';
      default:
        return fallback;
    }
  }
}
