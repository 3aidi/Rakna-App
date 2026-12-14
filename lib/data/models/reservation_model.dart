import 'package:freezed_annotation/freezed_annotation.dart';

import 'area_model.dart';
import 'timestamp_converter.dart';

part 'reservation_model.freezed.dart';
part 'reservation_model.g.dart';

/// Lifecycle status of a reservation in `reservations/{reservationId}`.
enum ReservationStatus { pending, confirmed, cancelled, completed }

/// Parking reservation document stored in `reservations/{reservationId}`.
///
/// Freezed model (audit B11): generated parts come from build_runner.
@freezed
abstract class ReservationModel with _$ReservationModel {
  const ReservationModel._();

  const factory ReservationModel({
    String? id,
    required String driverId,
    required String parkingAreaId,
    required String spaceId,
    @TimestampConverter() required DateTime startTime,
    @TimestampConverter() required DateTime endTime,

    /// Total price in minor currency units (for EGP, 100 piastres = 1 EGP).
    required int totalPriceMinorUnits,
    @Default(AreaModel.defaultCurrency) String currency,
    required ReservationStatus status,
    @TimestampConverter() required DateTime createdAt,
    @TimestampConverter() required DateTime updatedAt,
  }) = _ReservationModel;

  factory ReservationModel.fromJson(Map<String, dynamic> json) =>
      _$ReservationModelFromJson(json);

  /// Creates a [ReservationModel] from a Firestore document map, preserving
  /// the previous hand-written parsing (trimmed strings, currency default).
  factory ReservationModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final model = ReservationModel.fromJson(<String, dynamic>{
      ...map,
      'id': id,
    });
    return model.copyWith(
      driverId: model.driverId.trim(),
      parkingAreaId: model.parkingAreaId.trim(),
      spaceId: model.spaceId.trim(),
      currency:
          (map['currency'] as String?)?.trim() ?? AreaModel.defaultCurrency,
    );
  }

  /// Returns the effective display status at [now] (UTC) without mutating
  /// the stored Firestore [status].
  ReservationStatus effectiveStatus({DateTime? now}) {
    final referenceUtc = (now ?? DateTime.now()).toUtc();
    if (status == ReservationStatus.confirmed &&
        !endTime.isAfter(referenceUtc)) {
      return ReservationStatus.completed;
    }
    return status;
  }

  /// Serializes this reservation to a Firestore-compatible map
  /// (document id excluded, as before).
  Map<String, dynamic> toMap() {
    final map = toJson();
    map.remove('id');
    return map;
  }
}
