import 'package:freezed_annotation/freezed_annotation.dart';

import 'timestamp_converter.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

/// User profile document stored in `users/{uid}`.
///
/// Freezed model (audit B11): generated parts come from build_runner.
@freezed
abstract class UserModel with _$UserModel {
  const UserModel._();

  const factory UserModel({
    required String uid,
    required String displayName,
    required String email,
    @TimestampConverter() required DateTime createdAt,
    @TimestampConverter() required DateTime updatedAt,
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);

  /// Creates a [UserModel] from a Firestore document map, preserving the
  /// previous hand-written parsing (trimmed strings).
  factory UserModel.fromMap(Map<String, dynamic> map) {
    final model = UserModel.fromJson(map);
    return model.copyWith(
      uid: model.uid.trim(),
      displayName: model.displayName.trim(),
      email: model.email.trim(),
    );
  }

  /// Serializes this user profile to a Firestore-compatible map.
  Map<String, dynamic> toMap() => toJson();
}
