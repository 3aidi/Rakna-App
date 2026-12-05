import 'package:latlong2/latlong.dart';

/// Shared OpenStreetMap tile and default viewport configuration.
class MapConstants {
  MapConstants._();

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
