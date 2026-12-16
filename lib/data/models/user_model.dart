// Data model for a user profile, mirroring a Firestore document in
// `users/{uid}`. Firebase Auth owns credentials and email verification;
// this document only carries profile data the app displays. Admin rights
// are separate again: existence of an `admins/{uid}` document.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';

/// User profile document stored in `users/{uid}`.
/// Contains no password and no role flag, by design: passwords never leave
/// Firebase Auth, and admin status is checked against the `admins`
/// collection so it cannot be self-granted by editing one's own profile.
class UserModel {
  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [UserModel] from a Firestore document map.
  /// Unlike the other models, [uid] is read from the document body (it is
  /// written there too), so no separate id parameter is needed. Parsing is
  /// strict; timestamps are normalised to UTC.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: (map['uid'] as String).trim(),
      displayName:
          (map[FirestoreConstants.fieldDisplayName] as String).trim(),
      email: (map['email'] as String).trim(),
      createdAt: (map[FirestoreConstants.fieldCreatedAt] as Timestamp)
          .toDate()
          .toUtc(),
      updatedAt: (map[FirestoreConstants.fieldUpdatedAt] as Timestamp)
          .toDate()
          .toUtc(),
    );
  }

  /// Firebase Auth UID; also the document id, which makes duplicate
  /// profile documents for one account impossible.
  final String uid;
  /// Name shown in greetings/profiles and in admin reservation lists.
  final String displayName;
  /// Copy of the Auth email for display/lookup; Auth remains the source
  /// of truth for sign-in and for the emailVerified booking gate.
  final String email;
  /// Profile creation and last-edit instants, always UTC in Dart.
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this user profile to a Firestore-compatible map.
  /// Includes [uid] in the body (see [UserModel.fromMap]); dates become
  /// UTC [Timestamp]s.
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'uid': uid,
      FirestoreConstants.fieldDisplayName: displayName,
      'email': email,
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt.toUtc()),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt.toUtc()),
    };
  }
}
