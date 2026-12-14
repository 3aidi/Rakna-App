import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';

/// User profile document stored in `users/{uid}`.
class UserModel {
  const UserModel({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Creates a [UserModel] from a Firestore document map.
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

  final String uid;
  final String displayName;
  final String email;
  final DateTime createdAt;
  final DateTime updatedAt;

  /// Serializes this user profile to a Firestore-compatible map.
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
