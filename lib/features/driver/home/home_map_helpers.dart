// Pure helpers behind the Explore map and its search: area identity,
// distance formatting, and filtering/sorting suggestions.
// No widgets and no Firestore here, so the logic is easy to reason
// about (and test) apart from HomeScreen's state.
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';

import '../../../data/models/area_model.dart';

/// Pure map, distance, and search-sorting helpers used by the Driver Home screen.
/// Static-only namespace; the private constructor prevents anyone
/// instantiating a class that holds no state.
class HomeMapHelpers {
  HomeMapHelpers._();

  static const Distance _distanceCalculator = Distance(roundResult: false);
  static final NumberFormat _kmFormat = NumberFormat('0.0', 'en_US');

  /// Returns a stable lookup key for [area] when matching selected pins.
  /// Falls back to coordinates plus name for areas without a
  /// Firestore id yet, so pin selection still has a stable identity
  /// to compare across reloads.
  static String areaKey(AreaModel area) =>
      area.id ?? '${area.latitude},${area.longitude},${area.name}';

  /// Formats [meters] as `450 m` or `1.4 km`.
  /// Metres under 1 km ("450 m"), one-decimal kilometres above it
  /// ("1.4 km"): the precision a driver actually judges by.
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
  /// Only active areas are suggested: an area the admin switched off
  /// must not be bookable through search either. Matching is a
  /// case-insensitive name substring, done locally on the areas
  /// already loaded for the map, so search needs no extra queries.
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
      return area.name.toLowerCase().contains(trimmedQuery);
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

    // Blank query means "nearby suggestions", capped short; a typed
    // query shows every match so the driver can find a far area.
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
