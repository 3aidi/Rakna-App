import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../models/area_model.dart';
import '../models/reservation_model.dart';
import '../models/space_model.dart';
import 'area_repository.dart' show AreaRepositoryException;

export 'area_repository.dart' show AreaRepositoryException;

/// Repository for Admin management of parking area records in Cloud Firestore
/// (`parking_areas/{areaId}`).
class AdminAreaRepository {
  static const Duration _operationTimeout = Duration(seconds: 10);
  static const int _maxBatchOperations = 499;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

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
        } catch (e) {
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

  /// Creates a new parking area document under `parking_areas/{areaId}` and,
  /// when [initialSpaceNumbers] is non-empty, atomically creates its initial
  /// `spaces/{spaceId}` documents in the same [WriteBatch].
  Future<void> createArea({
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

    final normalizedSpaces = initialSpaceNumbers
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .toList(growable: false);
    final hourlyRateMinorUnits = (hourlyRateEgp * 100).round();
    final now = DateTime.now().toUtc();
    final draft = AreaModel(
      name: name.trim(),
      address: address.trim(),
      latitude: latitude,
      longitude: longitude,
      totalSpaces: normalizedSpaces.length,
      hourlyRateMinorUnits: hourlyRateMinorUnits,
      currency: AreaModel.defaultCurrency,
      status: status,
      ownerAdminId: ownerAdminId.trim(),
      createdAt: now,
      updatedAt: now,
    );

    try {
      final docRef = _areasCollection.doc();
      if (normalizedSpaces.isEmpty) {
        await docRef.set(draft.toMap()).timeout(_operationTimeout);
      } else {
        final spacesCollection = docRef.collection(
          FirestoreConstants.spacesSubcollection,
        );
        final batch = _firestore.batch();
        batch.set(docRef, draft.toMap());
        for (final number in normalizedSpaces) {
          final space = SpaceModel(
            spaceNumber: number,
            createdAt: now,
            updatedAt: now,
          );
          batch.set(spacesCollection.doc(), space.toMap());
        }
        await batch.commit().timeout(_operationTimeout);
      }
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

  /// Updates editable fields of an existing parking area.
  Future<void> updateArea({
    required String areaId,
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required double hourlyRateEgp,
  }) async {
    final normalizedId = areaId.trim();
    final hourlyRateMinorUnits = (hourlyRateEgp * 100).round();

    try {
      await _areasCollection
          .doc(normalizedId)
          .update(<String, dynamic>{
            'name': name.trim(),
            'address': address.trim(),
            'latitude': latitude,
            'longitude': longitude,
            'hourlyRateMinorUnits': hourlyRateMinorUnits,
            FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(
              DateTime.now().toUtc(),
            ),
          })
          .timeout(_operationTimeout);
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
    } catch (_) {
      throw const AreaRepositoryException(
        'Could not update parking area right now.',
      );
    }
  }

  /// Deletes `parking_areas/{areaId}` along with its `spaces` and `space_locks`
  /// subcollections, unless there are active or upcoming bookings.
  Future<void> deleteArea(String areaId) async {
    final normalizedId = areaId.trim();
    final areaRef = _areasCollection.doc(normalizedId);

    try {
      final now = DateTime.now().toUtc();
      final snapshots = await Future.wait([
        _firestore
            .collection(FirestoreConstants.reservationsCollection)
            .where(
              FirestoreConstants.fieldParkingAreaId,
              isEqualTo: normalizedId,
            )
            .get(),
        areaRef.collection(FirestoreConstants.spaceLocksSubcollection).get(),
        areaRef.collection(FirestoreConstants.spacesSubcollection).get(),
      ]).timeout(_operationTimeout);

      final hasActiveReservation = snapshots[0].docs.any((doc) {
        final data = doc.data();
        final status = data[FirestoreConstants.fieldStatus];
        if (status == ReservationStatus.pending.name) return true;
        if (status != ReservationStatus.confirmed.name) return false;
        final endRaw = data[FirestoreConstants.fieldEndTime];
        return endRaw is Timestamp && endRaw.toDate().toUtc().isAfter(now);
      });

      final hasActiveLock = snapshots[1].docs.any((doc) {
        final rawSlots = doc.data()[FirestoreConstants.fieldActiveSlots];
        if (rawSlots is! List) return false;
        return rawSlots.any((entry) {
          if (entry is! Map<String, dynamic>) return false;
          final startRaw = entry[FirestoreConstants.fieldStartTime];
          final endRaw = entry[FirestoreConstants.fieldEndTime];
          if (startRaw is! Timestamp || endRaw is! Timestamp) return false;
          final start = startRaw.toDate().toUtc();
          final end = endRaw.toDate().toUtc();
          return end.isAfter(start) && end.isAfter(now);
        });
      });

      if (hasActiveReservation || hasActiveLock) {
        throw const AreaRepositoryException(
          'Cannot delete a parking area with active or upcoming bookings.',
        );
      }

      final refs = <DocumentReference<Map<String, dynamic>>>[
        ...snapshots[2].docs.map((d) => d.reference),
        ...snapshots[1].docs.map((d) => d.reference),
        areaRef,
      ];

      for (var start = 0; start < refs.length; start += _maxBatchOperations) {
        final end = start + _maxBatchOperations > refs.length
            ? refs.length
            : start + _maxBatchOperations;
        final batch = _firestore.batch();
        for (var i = start; i < end; i++) {
          batch.delete(refs[i]);
        }
        await batch.commit().timeout(_operationTimeout);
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
