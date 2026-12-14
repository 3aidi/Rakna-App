import 'package:freezed_annotation/freezed_annotation.dart';

import 'timestamp_converter.dart';

part 'space_model.freezed.dart';
part 'space_model.g.dart';

/// Individual parking space document stored under
/// `parking_areas/{areaId}/spaces/{spaceId}`.
///
/// Freezed model (audit B11): generated parts come from build_runner.
@freezed
abstract class SpaceModel with _$SpaceModel {
  const SpaceModel._();

  const factory SpaceModel({
    String? id,
    required String spaceNumber,
    @TimestampConverter() required DateTime createdAt,
    @TimestampConverter() required DateTime updatedAt,
  }) = _SpaceModel;

  factory SpaceModel.fromJson(Map<String, dynamic> json) =>
      _$SpaceModelFromJson(json);

  /// Creates a [SpaceModel] from a Firestore document map.
  factory SpaceModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final model = SpaceModel.fromJson(<String, dynamic>{...map, 'id': id});
    return model.copyWith(spaceNumber: model.spaceNumber.trim());
  }

  /// Serializes this parking space to a Firestore-compatible map
  /// (document id excluded, as before).
  Map<String, dynamic> toMap() {
    final map = toJson();
    map.remove('id');
    return map;
  }
}
