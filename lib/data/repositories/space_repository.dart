import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import '../models/space_model.dart';
import 'repository_helpers.dart';

/// Exception thrown by [SpaceRepository] with a user-readable error message.
class SpaceRepositoryException implements Exception {
  const SpaceRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository for reading parking space records in Cloud Firestore under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
class SpaceRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  CollectionReference<SpaceModel> _spacesRef(String areaId) => _firestore
      .collection(FirestoreConstants.parkingAreasCollection)
      .doc(areaId)
      .collection(FirestoreConstants.spacesSubcollection)
      .withConverter<SpaceModel>(
        fromFirestore: (snapshot, _) =>
            SpaceModel.fromMap(snapshot.data()!, id: snapshot.id),
        toFirestore: (space, _) => space.toMap(),
      );

  /// Returns all [SpaceModel] records belonging to [areaId].
  Future<List<SpaceModel>> getSpacesForArea(String areaId) async {
    final normalizedAreaId = areaId.trim();

    try {
      final snapshot = await _spacesRef(normalizedAreaId)
          .orderBy(FirestoreConstants.fieldSpaceNumber)
          .get()
          .timeout(repositoryTimeout);

      return parseDocsSkippingMalformed(
        snapshot.docs,
        debugLabel:
            'space document '
            '${FirestoreConstants.parkingAreasCollection}/$normalizedAreaId/'
            '${FirestoreConstants.spacesSubcollection}',
      );
    } on TimeoutException {
      throw const SpaceRepositoryException(
        'Parking space request timed out. Please try again.',
      );
    } on FirebaseException catch (e) {
      debugLogFirestoreError(
        '${FirestoreConstants.parkingAreasCollection}/$normalizedAreaId/'
        '${FirestoreConstants.spacesSubcollection}',
        e,
      );
      throw SpaceRepositoryException(
        mapFirestoreError(
          e.code,
          unavailable:
              'Cannot reach parking service right now. Check your connection and try again.',
          deadlineExceeded:
              'Parking space request timed out. Please try again.',
          permissionDenied:
              'You do not have permission to manage parking spaces.',
          unauthenticated: 'Please sign in again to manage parking spaces.',
          notFound: 'Parking space was not found.',
          failedPrecondition:
              'Parking space operation could not be completed due to a database precondition.',
          fallback:
              'Could not complete the parking space operation right now.',
        ),
      );
    } catch (_) {
      throw const SpaceRepositoryException(
        'Could not complete the parking space operation right now.',
      );
    }
  }
}
