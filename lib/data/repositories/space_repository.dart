import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import '../models/space_model.dart';
import 'repository_helpers.dart';

/// Exception thrown by [SpaceRepository] with a user-readable error message.
class SpaceRepositoryException extends RepositoryException {
  const SpaceRepositoryException(super.message);
}

/// Repository for reading parking space records in Cloud Firestore under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
class SpaceRepository {
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Returns all [SpaceModel] records belonging to [areaId].
  Future<List<SpaceModel>> getSpacesForArea(String areaId) {
    final normalizedAreaId = areaId.trim();
    return guardFirestore(
      () async {
        final snapshot = await _firestore
            .collection(FirestoreConstants.parkingAreasCollection)
            .doc(normalizedAreaId)
            .collection(FirestoreConstants.spacesSubcollection)
            .orderBy(FirestoreConstants.fieldSpaceNumber)
            .get();
        return parseDocuments(
          snapshot.docs,
          (doc) => SpaceModel.fromMap(doc.data(), id: doc.id),
        );
      },
      wrap: SpaceRepositoryException.new,
      timeoutMessage: 'Parking space request timed out. Please try again.',
      fallbackMessage:
          'Could not complete the parking space operation right now.',
      mapError: (code) => mapFirestoreError(
        code,
        unavailable:
            'Cannot reach parking service right now. Check your connection and try again.',
        timeout: 'Parking space request timed out. Please try again.',
        permission: 'You do not have permission to manage parking spaces.',
        unauthenticated: 'Please sign in again to manage parking spaces.',
        fallback: 'Could not complete the parking space operation right now.',
        extra: const {
          'not-found': 'Parking space was not found.',
          'failed-precondition':
              'Parking space operation could not be completed due to a database precondition.',
        },
      ),
      debugScope:
          '${FirestoreConstants.parkingAreasCollection}/$normalizedAreaId/'
          '${FirestoreConstants.spacesSubcollection}',
    );
  }
}
