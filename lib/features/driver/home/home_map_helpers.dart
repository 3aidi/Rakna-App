import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/utils/search_filter.dart';
import '../../../data/models/area_model.dart';

/// Pure map, distance, and search-sorting helpers used by the Driver Home screen.
class HomeMapHelpers {
  HomeMapHelpers._();

  static const Distance _distanceCalculator = Distance(roundResult: false);
  static final NumberFormat _kmFormat = NumberFormat('0.0', 'en_US');

  /// Returns a stable lookup key for [area] when matching selected pins.
  static String areaKey(AreaModel area) =>
      area.id ?? '${area.latitude},${area.longitude},${area.name}';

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

  /// Filters active [areas] by [query] (name) and sorts them by
  /// ascending distance from [reference]. When [query] is blank, caps results
  /// to [maxNearbySuggestions].
  static List<({AreaModel area, String distanceLabel})> filterAndSortAreas({
    required List<AreaModel> areas,
    required String query,
    required LatLng reference,
    int maxNearbySuggestions = 3,
  }) {
    final trimmedQuery = normalizeSearchQuery(query);

    final candidates = areas.where((area) {
      if (area.status != ParkingAreaStatus.active) return false;
      return matchesSearchQuery(trimmedQuery, <String>[area.name]);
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
}
