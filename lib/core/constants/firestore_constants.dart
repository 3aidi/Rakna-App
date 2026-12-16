/// FirestoreConstants: every Firestore collection name and shared field
/// key, spelled exactly once. Models, repositories, and queries all go
/// through these constants, so a typo becomes a compile error instead
/// of a silently empty query against a misspelled collection.
///
/// Shared Cloud Firestore collection names and cross-model field keys.
///
/// Static-only (private constructor). Values must match the deployed
/// Firestore schema and security rules character for character.
class FirestoreConstants {
  FirestoreConstants._();

  // Top-level collections, plus the two subcollections nested under a
  // parking area: its physical `spaces`, and `space_locks`, the lock
  // documents that stop two drivers booking the same space/time twice.
  // `admins` is separate from `users` so admin rights are checked by
  // document existence, not by a flag a driver could flip.
  static const String usersCollection = 'users';
  static const String adminsCollection = 'admins';
  static const String parkingAreasCollection = 'parking_areas';
  static const String spacesSubcollection = 'spaces';
  static const String spaceLocksSubcollection = 'space_locks';
  static const String reservationsCollection = 'reservations';

  // Field keys shared across models/queries. Times are stored as UTC
  // timestamps; money as integer minor units (piastres) so prices never
  // suffer floating-point rounding. `activeSlots` on a space lock lists
  // the booked intervals that lock protects; `driverId`/`parkingAreaId`/
  // `spaceId` are the foreign keys linking a reservation to its owner,
  // area, and space. createdAt/updatedAt drive ordering and auditing.
  static const String fieldDisplayName = 'displayName';
  static const String fieldSpaceNumber = 'spaceNumber';
  static const String fieldStatus = 'status';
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
