import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/constants/firestore_constants.dart';
import 'model_parsing.dart';

/// User profile document stored in the `users/{uid}` Firestore collection.
///
/// Admin authorization is stored separately in `admins/{uid}` and is
/// intentionally excluded from this model.
class UserModel {
  UserModel({
    required String uid,
    required String displayName,
    required String email,
    required DateTime createdAt,
    required DateTime updatedAt,
  }) : uid = ModelParsing.validateNonEmpty(uid, 'uid'),
       displayName = ModelParsing.validateNonEmpty(displayName, 'displayName'),
       email = ModelParsing.validateNonEmpty(email, 'email'),
       createdAt = ModelParsing.normalizeDateTime(createdAt),
       updatedAt = ModelParsing.normalizeDateTime(updatedAt);

  /// Creates a [UserModel] from a Firestore document map.
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      uid: ModelParsing.requireString(map, 'uid'),
      displayName: ModelParsing.requireString(
        map,
        FirestoreConstants.fieldDisplayName,
      ),
      email: ModelParsing.requireString(map, 'email'),
      createdAt: ModelParsing.requireTimestamp(
        map,
        FirestoreConstants.fieldCreatedAt,
      ),
      updatedAt: ModelParsing.requireTimestamp(
        map,
        FirestoreConstants.fieldUpdatedAt,
      ),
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
      FirestoreConstants.fieldCreatedAt: Timestamp.fromDate(createdAt),
      FirestoreConstants.fieldUpdatedAt: Timestamp.fromDate(updatedAt),
    };
  }

  UserModel copyWith({
    String? uid,
    String? displayName,
    String? email,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserModel &&
            uid == other.uid &&
            displayName == other.displayName &&
            email == other.email &&
            createdAt == other.createdAt &&
            updatedAt == other.updatedAt;
  }

  @override
  int get hashCode =>
      Object.hash(uid, displayName, email, createdAt, updatedAt);
}
