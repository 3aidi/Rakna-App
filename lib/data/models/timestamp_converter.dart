import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

/// Converts between Firestore [Timestamp] and UTC [DateTime] for
/// json_serializable-generated model code (audit B11).
class TimestampConverter implements JsonConverter<DateTime, Timestamp> {
  const TimestampConverter();

  @override
  DateTime fromJson(Timestamp json) => json.toDate().toUtc();

  @override
  Timestamp toJson(DateTime object) => Timestamp.fromDate(object.toUtc());
}
