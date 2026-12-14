import 'package:freezed_annotation/freezed_annotation.dart';

import 'timestamp_converter.dart';

part 'area_model.freezed.dart';
part 'area_model.g.dart';

/// Lifecycle status of a parking area in `parking_areas/{areaId}`.
enum ParkingAreaStatus { active, inactive }

/// Parking facility document stored in `parking_areas/{areaId}`.
///
/// Freezed model (audit B11): run
/// `dart run build_runner build --delete-conflicting-outputs`
/// to generate `area_model.freezed.dart` / `area_model.g.dart`.
@freezed
abstract class AreaModel with _$AreaModel {
  const AreaModel._();

  static const String defaultCurrency = 'EGP';

  const factory AreaModel({
    String? id,
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    required int totalSpaces,

    /// Hourly parking rate in minor currency units
    /// (for EGP, 100 piastres = 1 EGP).
    required int hourlyRateMinorUnits,
    @Default(defaultCurrency) String currency,
    required ParkingAreaStatus status,
    required String ownerAdminId,
    @TimestampConverter() required DateTime createdAt,
    @TimestampConverter() required DateTime updatedAt,
  }) = _AreaModel;

  factory AreaModel.fromJson(Map<String, dynamic> json) =>
      _$AreaModelFromJson(json);

  /// Creates an [AreaModel] from a Firestore document map, preserving the
  /// previous hand-written parsing (trimmed strings, currency default).
  factory AreaModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final model = AreaModel.fromJson(<String, dynamic>{...map, 'id': id});
    return model.copyWith(
      name: model.name.trim(),
      address: model.address.trim(),
      currency: (map['currency'] as String?)?.trim() ?? defaultCurrency,
      ownerAdminId: model.ownerAdminId.trim(),
    );
  }

  /// Serializes this parking area to a Firestore-compatible map
  /// (document id excluded, as before).
  Map<String, dynamic> toMap() {
    final map = toJson();
    map.remove('id');
    return map;
  }
}
