import 'dart:async';

import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart' show NetworkImageLoadException;

import '../../../data/models/area_model.dart';
import '../../../data/repositories/area_repository.dart';

/// Pure map, distance, search-sorting, and OpenStreetMap tile error helpers
/// used by the Driver Home screen.
class HomeMapHelpers {
  HomeMapHelpers._();

  static const Distance _distanceCalculator = Distance(roundResult: false);
  static final NumberFormat _kmFormat = NumberFormat('0.0', 'en_US');

  /// Returns a stable lookup key for [area] when matching selected pins.
  static String areaKey(AreaModel area) =>
      area.id ?? '${area.latitude},${area.longitude},${area.name}';

  /// Compares two viewport bounds within a small floating-point epsilon.
  static bool boundsMatch(GeoViewportBounds a, GeoViewportBounds b) {
    const epsilon = 1e-6;
    return (a.south - b.south).abs() < epsilon &&
        (a.west - b.west).abs() < epsilon &&
        (a.north - b.north).abs() < epsilon &&
        (a.east - b.east).abs() < epsilon;
  }

  /// Formats [meters] as `450 m` or `1.4 km`.
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${_kmFormat.format(meters / 1000)} km';
  }

  /// Returns `"<distance> away"` from [reference] to [area], or `null` if
  /// the distance cannot be computed.
  static String? distanceAwayLabel(AreaModel area, LatLng reference) {
    final meters = _distanceCalculator.as(
      LengthUnit.Meter,
      reference,
      LatLng(area.latitude, area.longitude),
    );
    if (!meters.isFinite) return null;
    return '${formatDistance(meters)} away';
  }

  /// Filters active [areas] by [query] (name or address) and sorts them by
  /// ascending distance from [reference]. When [query] is blank, caps results
  /// to [maxNearbySuggestions].
  static List<({AreaModel area, String distanceLabel})> filterAndSortAreas({
    required List<AreaModel> areas,
    required String query,
    required LatLng reference,
    int maxNearbySuggestions = 3,
  }) {
    final trimmedQuery = query.trim().toLowerCase();

    final candidates = areas.where((area) {
      if (area.status != ParkingAreaStatus.active) return false;
      if (trimmedQuery.isEmpty) return true;
      return area.name.toLowerCase().contains(trimmedQuery) ||
          area.address.toLowerCase().contains(trimmedQuery);
    });

    final withDistances =
        candidates
            .map(
              (area) => (
                area: area,
                meters: _distanceCalculator.as(
                  LengthUnit.Meter,
                  reference,
                  LatLng(area.latitude, area.longitude),
                ),
              ),
            )
            .toList(growable: false)
          ..sort((a, b) => a.meters.compareTo(b.meters));

    final limited = trimmedQuery.isEmpty
        ? withDistances.take(maxNearbySuggestions)
        : withDistances;

    return limited
        .map(
          (entry) =>
              (area: entry.area, distanceLabel: formatDistance(entry.meters)),
        )
        .toList(growable: false);
  }

  /// Maps raw OpenStreetMap tile-loading exceptions into user-friendly banners.
  static String classifyTileError(Object error) {
    if (error is NetworkImageLoadException) {
      final code = error.statusCode;
      if (code == 403) {
        return 'Map tile access was blocked by OpenStreetMap (403).';
      }
      if (code == 429) {
        return 'Map tile rate limit reached (429). Please wait and retry.';
      }
      if (code >= 500 && code < 600) {
        return 'Map tile server is unavailable ($code). Please retry.';
      }
      return 'Failed to load map tiles (HTTP $code).';
    }

    if (error is TimeoutException) {
      return 'Map tile request timed out. Check your connection and retry.';
    }

    final typeName = error.runtimeType.toString();
    final lower = error.toString().toLowerCase();

    if (error is FormatException ||
        typeName.contains('Codec') ||
        lower.contains('image codec') ||
        lower.contains('invalid image') ||
        lower.contains('decode')) {
      return 'Received invalid map tile image data.';
    }

    if (typeName.contains('SocketException') ||
        typeName.contains('ClientException') ||
        typeName.contains('HandshakeException') ||
        typeName.contains('HttpException') ||
        lower.contains('socketexception') ||
        lower.contains('failed host lookup') ||
        lower.contains('network is unreachable')) {
      return 'Network error while loading map tiles. Check your connection and retry.';
    }

    return 'Map tiles could not load right now.';
  }
}
