/// Shared Cloud Firestore collection names and cross-model field keys.
class FirestoreConstants {
  FirestoreConstants._();

  static const String usersCollection = 'users';
  static const String adminsCollection = 'admins';
  static const String parkingAreasCollection = 'parking_areas';
  static const String spacesSubcollection = 'spaces';
  static const String spaceLocksSubcollection = 'space_locks';
  static const String reservationsCollection = 'reservations';

  static const String fieldDisplayName = 'displayName';
  static const String fieldSpaceNumber = 'spaceNumber';
  static const String fieldStatus = 'status';
  static const String fieldGeohash = 'geohash';
  static const String fieldDriverId = 'driverId';
  static const String fieldParkingAreaId = 'parkingAreaId';
  static const String fieldSpaceId = 'spaceId';
  static const String fieldStartTime = 'startTime';
  static const String fieldEndTime = 'endTime';
  static const String fieldTotalPriceMinorUnits = 'totalPriceMinorUnits';
  static const String fieldCurrency = 'currency';
  static const String fieldActiveSlots = 'activeSlots';
  static const String fieldReservationId = 'reservationId';
  static const String fieldCreatedAt = 'createdAt';
  static const String fieldUpdatedAt = 'updatedAt';
}
