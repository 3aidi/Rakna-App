// Write side of parking-area management for the admin web app: create,
// update and delete documents in `parking_areas`, including their `spaces`
// and `space_locks` subcollections. The driver app only reads areas (see
// AreaRepository); keeping writes in a separate class mirrors that split.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/app_strings.dart';
import '../../core/constants/firestore_constants.dart';
import '../models/area_model.dart';
import '../models/reservation_model.dart';
import '../models/space_model.dart';
import 'area_repository.dart' show AreaRepositoryException;
import 'repository_helpers.dart';

// Re-exported so admin screens can catch the same exception type this
// repository throws without importing the driver-side repository file.
export 'area_repository.dart' show AreaRepositoryException;

/// Repository for Admin management of parking area records in Cloud Firestore
/// (`parking_areas/{areaId}`).
/// Multi-document writes use Firestore [WriteBatch]es so an area and its
/// spaces appear (or disappear) together, never half-created. Every call
/// runs through [_guard] for the shared timeout and readable errors.
class AdminAreaRepository {
  /// Firestore allows at most 500 writes per batch; 499 leaves room for
  /// the area document itself alongside its space documents.
  static const int _maxBatchOperations = 499;

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _areasCollection =>
      _firestore.collection(FirestoreConstants.parkingAreasCollection);

  /// Returns all [AreaModel] records (both active and inactive) for Admin
  /// management, sorted alphabetically by name.
  /// Unlike the driver list this includes inactive areas, because the
  /// admin must be able to see and manage them. Sorting is client-side
  /// (case-insensitive) so no extra Firestore index is needed for what is
  /// a small collection; malformed documents are skipped.
  Future<List<AreaModel>> getAllAreas() {
    return _guard(
      () async {
        final snapshot = await _areasCollection.get();
        final areas = parseDocuments(
          snapshot.docs,
          (doc) => AreaModel.fromMap(doc.data(), id: doc.id),
        );
        areas.sort(
          (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        );
        return areas;
      },
      timeoutMessage: 'Loading parking areas timed out. Please try again.',
      fallbackMessage: AppStrings.loadParkingAreasFailed,
      debugScope: '${FirestoreConstants.parkingAreasCollection} getAllAreas',
    );
  }

  /// Creates a new parking area document under `parking_areas/{areaId}` and,
  /// when [initialSpaceNumbers] is non-empty, atomically creates its initial
  /// `spaces/{spaceId}` documents in the same [WriteBatch].
  ///
  /// [hourlyRateEgp] arrives as a decimal from the admin form and is
  /// converted here, once, to integer piastres — the only place a double
  /// touches money. `totalSpaces` is derived from the space list length
  /// so the count can never disagree with the spaces actually created.
  /// The batch is atomic: either the area and all its spaces exist, or
  /// none of them do. Throws [ArgumentError] if the space list cannot fit
  /// in one batch, [AreaRepositoryException] on backend failure.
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
    // Decimal EGP -> integer piastres (x100, rounded once) for storage.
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

    return _guard(
      () async {
      final docRef = _areasCollection.doc();
      // No spaces: a plain single-document write needs no batch.
      if (normalizedSpaces.isEmpty) {
        await docRef.set(draft.toMap());
      } else {
        final spacesCollection = docRef.collection(
          FirestoreConstants.spacesSubcollection,
        );
        // Area + all spaces in one atomic batch commit.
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
        await batch.commit();
      }
      },
      timeoutMessage: 'Saving parking area timed out. Please try again.',
      fallbackMessage: 'Could not create parking area right now.',
      debugScope: '${FirestoreConstants.parkingAreasCollection} createArea',
    );
  }

  /// Updates editable fields of an existing parking area.
  /// Partial `update`, not a full overwrite: status, owner, totalSpaces
  /// and createdAt are preserved untouched. The decimal [hourlyRateEgp]
  /// is converted to integer piastres exactly as in [createArea]. Note
  /// existing reservations keep their frozen price; only future bookings
  /// see the new rate.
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

    return _guard(
      () async {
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
          });
      },
      timeoutMessage: 'Saving parking area timed out. Please try again.',
      fallbackMessage: 'Could not update parking area right now.',
      debugScope: '${FirestoreConstants.parkingAreasCollection}/$normalizedId updateArea',
    );
  }

  /// Deletes `parking_areas/{areaId}` along with its `spaces` and `space_locks`
  /// subcollections, unless there are active or upcoming bookings.
  ///
  /// Firestore never cascades deletes into subcollections, so spaces and
  /// locks must be deleted explicitly or they would be orphaned. Safety
  /// first: deletion is refused while any booking is still live — checked
  /// in both `reservations` (pending always blocks; confirmed blocks only
  /// until its end time passes; cancelled/finished history does not) and
  /// `space_locks` (any slot ending in the future), because the lock is
  /// the occupancy source of truth. Reservation history documents
  /// themselves are kept. Deletes run in batches of at most
  /// [_maxBatchOperations]; across chunks this is best-effort, not one
  /// atomic operation.
  Future<void> deleteArea(String areaId) async {
    final normalizedId = areaId.trim();
    final areaRef = _areasCollection.doc(normalizedId);

    return _guard(
      () async {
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
      ]);

      // A pending booking, or a confirmed one not yet ended, blocks delete.
      final hasActiveReservation = snapshots[0].docs.any((doc) {
        final data = doc.data();
        final status = data[FirestoreConstants.fieldStatus];
        if (status == ReservationStatus.pending.name) return true;
        if (status != ReservationStatus.confirmed.name) return false;
        final endRaw = data[FirestoreConstants.fieldEndTime];
        return endRaw is Timestamp && endRaw.toDate().toUtc().isAfter(now);
      });

      // Same check against the lock slots, the occupancy source of truth.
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

      // Chunk the deletes to stay under Firestore's 500-writes-per-batch cap.
      for (var start = 0; start < refs.length; start += _maxBatchOperations) {
        final end = start + _maxBatchOperations > refs.length
            ? refs.length
            : start + _maxBatchOperations;
        final batch = _firestore.batch();
        for (var i = start; i < end; i++) {
          batch.delete(refs[i]);
        }
        await batch.commit();
      }
      },
      timeoutMessage: 'Deleting parking area timed out. Please try again.',
      fallbackMessage: 'Could not delete parking area right now.',
      debugScope: '${FirestoreConstants.parkingAreasCollection}/$normalizedId deleteArea',
    );
  }

  /// This repository's wording for each Firestore error code; [fallback]
  /// varies per operation ("could not create/update/delete...").
  String _mapError(String code, {required String fallback}) =>
      mapFirestoreError(
        code,
        unavailable:
            'Cannot reach parking service right now. Check your connection and try again.',
        timeout: 'Parking area request timed out. Please try again.',
        permission: 'You do not have permission to manage parking areas.',
        unauthenticated: 'Please sign in again to manage parking areas.',
        fallback: fallback,
        extra: const {'not-found': 'Parking area was not found.'},
      );

  /// Runs [operation] with the shared timeout + error translation,
  /// wrapping failures as [AreaRepositoryException].
  Future<T> _guard<T>(
    Future<T> Function() operation, {
    required String timeoutMessage,
    required String fallbackMessage,
    required String debugScope,
  }) => guardFirestore(
    operation,
    wrap: AreaRepositoryException.new,
    timeoutMessage: timeoutMessage,
    fallbackMessage: fallbackMessage,
    mapError: (code) => _mapError(code, fallback: fallbackMessage),
    debugScope: debugScope,
  );
}
