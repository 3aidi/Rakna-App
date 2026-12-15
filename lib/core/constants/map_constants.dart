import 'package:latlong2/latlong.dart';

/// Shared map tile and default viewport configuration.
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
  static const String tileUserAgentPackageName = 'com.aidi.smart_parking';

  /// Default map center around King Salman International University, El Tur,
  /// South Sinai, Egypt.
  static const LatLng defaultEgyptCenter = LatLng(
    28.233286379300957,
    33.6485171699461,
  );

  static const double defaultZoom = 14.5;
  static const double focusedZoom = 15.0;
  static const double minZoom = 5.0;
  static const double maxZoom = 18.0;
}
