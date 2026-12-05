/// Shared Cloud Firestore collection names and cross-model field keys.
class FirestoreConstants {
  FirestoreConstants._();

  static const String usersCollection = 'users';
  static const String parkingAreasCollection = 'parking_areas';

  static const String fieldDisplayName = 'displayName';
  static const String fieldStatus = 'status';
  static const String fieldGeohash = 'geohash';
  static const String fieldCreatedAt = 'createdAt';
  static const String fieldUpdatedAt = 'updatedAt';
}
