// The Explore map itself: MapTiler tiles, parking pins, GPS dot.
// Split out of HomeScreen so search and greeting rebuilds do not
// rebuild the map subtree; HomeScreen owns the controller and all
// state, this widget only draws what it is given.
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/map_constants.dart';
import '../../../../data/models/area_model.dart';
import '../home_map_helpers.dart';
import 'home_map_overlays.dart';
import 'parking_marker.dart';

/// The driver home map: MapTiler tiles, parking pin markers, and the
/// current-location marker. Kept separate from the home screen state so
/// search/greeting rebuilds don't rebuild the map subtree; the marker
/// list is cached and rebuilt only when the areas list instance or the
/// selection changes.
class HomeMapView extends StatefulWidget {
  const HomeMapView({
    super.key,
    required this.mapController,
    required this.areas,
    required this.selectedAreaKey,
    required this.currentLocation,
    required this.onMapTap,
    required this.onMarkerTap,
  });

  final MapController mapController;
  final List<AreaModel> areas;
  final String? selectedAreaKey;
  final LatLng? currentLocation;
  final VoidCallback onMapTap;
  final void Function(String key, {required bool isSelected}) onMarkerTap;

  @override
  State<HomeMapView> createState() => _HomeMapViewState();
}

/// Exists only to cache the marker list (see _buildParkingMarkers);
/// the map has no other state of its own.
class _HomeMapViewState extends State<HomeMapView> {
  List<Marker>? _cachedMarkers;
  List<AreaModel>? _cachedMarkersAreas;
  String? _cachedMarkersSelectedKey;

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: widget.mapController,
      options: MapOptions(
        initialCenter: MapConstants.defaultEgyptCenter,
        initialZoom: MapConstants.defaultZoom,
        minZoom: MapConstants.minZoom,
        maxZoom: MapConstants.maxZoom,
        onTap: (_, _) => widget.onMapTap(),
      ),
      children: [
        TileLayer(
          urlTemplate: MapConstants.maptilerTileUrl,
          userAgentPackageName: MapConstants.tileUserAgentPackageName,
          evictErrorTileStrategy: EvictErrorTileStrategy.notVisible,
          // No fade-in animation per tile while panning, and load
          // a wider ring around the viewport so fast pans don't
          // outrun tile loading.
          tileDisplay: const TileDisplay.instantaneous(),
          panBuffer: 2,
        ),
        // Pins sit above tiles; the GPS dot is its own layer above
        // them so it is never hidden under a parking pin.
        MarkerLayer(markers: _buildParkingMarkers()),
        if (widget.currentLocation != null)
          MarkerLayer(
            markers: [
              Marker(
                point: widget.currentLocation!,
                width: 28,
                height: 28,
                child: const CurrentLocationMarker(),
              ),
            ],
          ),
      ],
    );
  }

  /// Builds one pin per area, reusing the cached list while the
  /// areas list instance and selection are unchanged. Rebuilding
  /// markers on every frame would make panning and typing janky,
  /// and identity comparison is enough because HomeScreen replaces
  /// the list wholesale whenever areas reload.
  List<Marker> _buildParkingMarkers() {
    final cached = _cachedMarkers;
    if (cached != null &&
        identical(_cachedMarkersAreas, widget.areas) &&
        _cachedMarkersSelectedKey == widget.selectedAreaKey) {
      return cached;
    }

    final markers = widget.areas
        .map((area) {
          final key = HomeMapHelpers.areaKey(area);
          final isSelected = widget.selectedAreaKey == key;
          return Marker(
            point: LatLng(area.latitude, area.longitude),
            width: isSelected ? 48 : 40,
            height: isSelected ? 54 : 46,
            // Pin tip is at the bottom of the marker box, so anchor the
            // box by its bottom center: the tip lands on the area point.
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () => widget.onMarkerTap(key, isSelected: isSelected),
              child: ParkingMarkerPin(isSelected: isSelected),
            ),
          );
        })
        .toList(growable: false);

    _cachedMarkers = markers;
    _cachedMarkersAreas = widget.areas;
    _cachedMarkersSelectedKey = widget.selectedAreaKey;
    return markers;
  }
}
