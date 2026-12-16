// MapConstants: tile source and default viewport for every Rakna map.
// The driver home map and the admin area-location picker share these
// values, so both apps render the same base map around the same place.
import 'package:latlong2/latlong.dart';

/// Shared map tile and default viewport configuration.
///
/// Static-only (private constructor): read as `MapConstants.defaultZoom`.
class MapConstants {
  MapConstants._();

  /// MapTiler API key for the driver map's base tiles. Override at build
  /// time with --dart-define=MAPTILER_KEY=... if the key ever rotates.
  static const String maptilerKey = String.fromEnvironment(
    'MAPTILER_KEY',
    defaultValue: 't1Zx8kxDdKikpZNdMdJu',
  );

  /// MapTiler base-v4 raster tiles at 256px, matching the tile grid and
  /// zoom levels the map already uses.
  static const String maptilerTileUrl =
      'https://api.maptiler.com/maps/base-v4/256/{z}/{x}/{y}.png'
      '?key=$maptilerKey';

  /// OpenStreetMap tiles, still used by the admin area form map.
  static const String osmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';
  // Sent as the tile requests' user agent so tile providers can
  // identify (and, if abused, rate-limit) this app specifically.
  static const String tileUserAgentPackageName = 'com.aidi.smart_parking';

  /// Default map center around King Salman International University, El Tur,
  /// South Sinai, Egypt.
  static const LatLng defaultEgyptCenter = LatLng(
    28.233286379300957,
    33.6485171699461,
  );

  // Zoom ladder: `defaultZoom` frames the campus area on first open,
  // `focusedZoom` is the closer level used when centering on the
  // driver's GPS position or a tapped area, and min/max bound panning
  // out to the whole region or in past useful street detail.
  static const double defaultZoom = 14.5;
  static const double focusedZoom = 15.0;
  static const double minZoom = 5.0;
  static const double maxZoom = 18.0;
}
