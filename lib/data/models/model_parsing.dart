import 'package:cloud_firestore/cloud_firestore.dart';

/// Default currency code used across parking areas and reservations.
const String kDefaultCurrency = 'EGP';

/// Shared parsing and validation helpers for Firestore-backed data models.
class ModelParsing {
  ModelParsing._();

  /// Validates that [value] is not empty after trimming.
  static String validateNonEmpty(String value, String fieldName) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError.value(value, fieldName, 'must not be empty');
    }
    return trimmed;
  }

  /// Validates that [value] is non-negative.
  static int validateNonNegative(int value, String fieldName) {
    if (value < 0) {
      throw ArgumentError.value(value, fieldName, 'must be non-negative');
    }
    return value;
  }

  /// Validates geographic [latitude] and [longitude] bounds.
  static void validateCoordinates({
    required double latitude,
    required double longitude,
  }) {
    if (!latitude.isFinite || latitude < -90.0 || latitude > 90.0) {
      throw ArgumentError.value(
        latitude,
        'latitude',
        'must be between -90.0 and 90.0',
      );
    }
    if (!longitude.isFinite || longitude < -180.0 || longitude > 180.0) {
      throw ArgumentError.value(
        longitude,
        'longitude',
        'must be between -180.0 and 180.0',
      );
    }
  }

  /// Extracts a required non-empty [String] from [map] for [key].
  static String requireString(Map<String, dynamic> map, String key) {
    final raw = map[key];
    if (raw is! String) {
      throw FormatException('Field "$key" is missing or not a string.');
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw FormatException('Field "$key" must not be empty.');
    }
    return trimmed;
  }

  /// Extracts a currency string from [map], defaulting to [kDefaultCurrency]
  /// when omitted or null.
  static String parseCurrency(
    Map<String, dynamic> map, {
    String key = 'currency',
  }) {
    final raw = map[key];
    if (raw == null) return kDefaultCurrency;
    if (raw is! String) {
      throw FormatException('Field "$key" must be a string.');
    }
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw FormatException('Field "$key" must not be empty.');
    }
    return trimmed;
  }

  /// Extracts a required non-negative [int] from [map] for [key].
  static int requireNonNegativeInt(Map<String, dynamic> map, String key) {
    final raw = map[key];
    if (raw is! int) {
      throw FormatException('Field "$key" is missing or not an integer.');
    }
    if (raw < 0) {
      throw FormatException('Field "$key" must be non-negative.');
    }
    return raw;
  }

  /// Extracts a required finite [double] from [map] for [key].
  static double requireFiniteDouble(Map<String, dynamic> map, String key) {
    final raw = map[key];
    if (raw is! num) {
      throw FormatException('Field "$key" is missing or not a number.');
    }
    final value = raw.toDouble();
    if (!value.isFinite) {
      throw FormatException('Field "$key" must be a finite number.');
    }
    return value;
  }

  /// Normalizes a [DateTime] to UTC for deterministic Firestore round-trips.
  static DateTime normalizeDateTime(DateTime value) => value.toUtc();

  /// Extracts a required [DateTime] (normalized to UTC) from a Firestore
  /// [Timestamp] or [DateTime] value in [map] for [key].
  static DateTime requireTimestamp(Map<String, dynamic> map, String key) {
    final raw = map[key];
    if (raw is Timestamp) return raw.toDate().toUtc();
    if (raw is DateTime) return raw.toUtc();
    throw FormatException('Field "$key" is missing or not a valid Timestamp.');
  }

  /// Parses an enum from its string [Enum.name] in [values].
  static T parseEnum<T extends Enum>(
    List<T> values,
    Object? raw,
    String fieldName,
  ) {
    if (raw is! String) {
      throw FormatException('Field "$fieldName" is missing or not a string.');
    }
    for (final value in values) {
      if (value.name == raw) return value;
    }
    throw FormatException('Invalid value "$raw" for field "$fieldName".');
  }
}
