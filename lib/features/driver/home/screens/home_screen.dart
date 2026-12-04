import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/location_service.dart';
import '../../../../data/datasources/firebase/firebase_area_repository.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/area_repository.dart';

/// Map-first Driver Home screen backed by OpenStreetMap and Firestore.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.areaRepository,
    this.locationService,
    this.tileProvider,
    this.tileUrlTemplate = defaultOsmTileUrl,
  });

  static const String defaultOsmTileUrl =
      'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  /// Default map center around King Salman International University, El Tur,
  /// South Sinai, Egypt.
  static const LatLng defaultEgyptCenter = LatLng(
    28.233286379300957,
    33.6485171699461,
  );
  static const double defaultZoom = 14.5;

  final AreaRepository? areaRepository;
  final LocationService? locationService;
  final TileProvider? tileProvider;
  final String tileUrlTemplate;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _primary = Color(0xFF3F46F9);
  static const Duration _viewportDebounceDuration = Duration(milliseconds: 450);

  late final MapController _mapController;
  late final AreaRepository _areaRepository;
  late final LocationService _locationService;

  Timer? _viewportDebounce;
  int _loadSequence = 0;
  GeoViewportBounds? _lastLoadedBounds;
  GeoViewportBounds? _inFlightBounds;

  List<AreaModel> _areas = const <AreaModel>[];
  bool _isLoadingAreas = false;
  bool _hasLoadedOnce = false;
  String? _areasError;
  bool _hasTileLoadError = false;

  String? _selectedAreaKey;
  LatLng? _currentLocation;
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _areaRepository = widget.areaRepository ?? FirebaseAreaRepository();
    _locationService = widget.locationService ?? const LocationService();
  }

  @override
  void dispose() {
    _viewportDebounce?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _onMapReady() {
    _loadAreasForCurrentViewport();
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMoveEnd ||
        event is MapEventFlingAnimationEnd ||
        event is MapEventDoubleTapZoomEnd) {
      _viewportDebounce?.cancel();
      _viewportDebounce = Timer(
        _viewportDebounceDuration,
        _loadAreasForCurrentViewport,
      );
    }
  }

  Future<void> _loadAreasForCurrentViewport({bool force = false}) async {
    _viewportDebounce?.cancel();

    final LatLngBounds visibleBounds;
    try {
      visibleBounds = _mapController.camera.visibleBounds;
    } catch (_) {
      return;
    }

    final bounds = GeoViewportBounds(
      south: visibleBounds.south,
      west: visibleBounds.west,
      north: visibleBounds.north,
      east: visibleBounds.east,
    );

    if (!force) {
      if (_lastLoadedBounds != null &&
          _areasError == null &&
          _boundsMatch(bounds, _lastLoadedBounds!)) {
        return;
      }
      if (_isLoadingAreas &&
          _inFlightBounds != null &&
          _boundsMatch(bounds, _inFlightBounds!)) {
        return;
      }
    }

    final requestId = ++_loadSequence;
    _inFlightBounds = bounds;
    if (mounted) {
      setState(() {
        _isLoadingAreas = true;
        _areasError = null;
      });
    }

    try {
      final fetched = await _areaRepository.getActiveAreasInBounds(bounds);
      if (!mounted || requestId != _loadSequence) return;
      final activeOnly = fetched
          .where((area) => area.status == ParkingAreaStatus.active)
          .toList(growable: false);
      _lastLoadedBounds = bounds;
      _inFlightBounds = null;
      setState(() {
        _areas = activeOnly;
        _hasLoadedOnce = true;
        _isLoadingAreas = false;
      });
    } on AreaRepositoryException catch (e) {
      if (!mounted || requestId != _loadSequence) return;
      _lastLoadedBounds = null;
      _inFlightBounds = null;
      setState(() {
        _areasError = e.message;
        _hasLoadedOnce = true;
        _isLoadingAreas = false;
      });
    } catch (_) {
      if (!mounted || requestId != _loadSequence) return;
      _lastLoadedBounds = null;
      _inFlightBounds = null;
      setState(() {
        _areasError = 'Could not load parking areas right now.';
        _hasLoadedOnce = true;
        _isLoadingAreas = false;
      });
    }
  }

  bool _boundsMatch(GeoViewportBounds a, GeoViewportBounds b) {
    const epsilon = 1e-6;
    return (a.south - b.south).abs() < epsilon &&
        (a.west - b.west).abs() < epsilon &&
        (a.north - b.north).abs() < epsilon &&
        (a.east - b.east).abs() < epsilon;
  }

  Future<void> _onMyLocationPressed() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);

    late final LocationLookupResult result;
    try {
      result = await _locationService.getCurrentLocation();
    } catch (_) {
      result = const LocationLookupResult(
        status: LocationLookupStatus.error,
        message: 'Could not determine your current location right now.',
      );
    } finally {
      if (mounted) {
        setState(() => _isLocating = false);
      }
    }
    if (!mounted) return;

    if (result.status == LocationLookupStatus.success &&
        result.position != null) {
      final position = result.position!;
      setState(() => _currentLocation = position);
      _mapController.move(position, 15.0);
      await _loadAreasForCurrentViewport();
      return;
    }

    final canRetry =
        result.status == LocationLookupStatus.timeout ||
        result.status == LocationLookupStatus.servicesDisabled ||
        result.status == LocationLookupStatus.error;

    _showMessage(
      result.message ?? 'Location is unavailable. You can continue exploring the map manually.',
      action: canRetry
          ? SnackBarAction(label: 'Retry', onPressed: _onMyLocationPressed)
          : null,
    );
  }

  void _onSearchTap() {
    _showMessage('Parking search will be available in a future update.');
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  String _areaKey(AreaModel area) =>
      area.id ?? '${area.latitude},${area.longitude},${area.name}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: HomeScreen.defaultEgyptCenter,
                initialZoom: HomeScreen.defaultZoom,
                minZoom: 5.0,
                maxZoom: 18.0,
                onMapReady: _onMapReady,
                onMapEvent: _onMapEvent,
                onTap: (_, _) {
                  if (_selectedAreaKey != null) {
                    setState(() => _selectedAreaKey = null);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: widget.tileUrlTemplate,
                  userAgentPackageName: 'com.aidi.smart_parking',
                  tileProvider: widget.tileProvider,
                  errorTileCallback: (_, _, _) {
                    if (mounted && !_hasTileLoadError) {
                      setState(() => _hasTileLoadError = true);
                    }
                  },
                ),
                MarkerLayer(markers: _buildParkingMarkers()),
                if (_currentLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _currentLocation!,
                        width: 28,
                        height: 28,
                        child: const _CurrentLocationMarker(
                          key: Key('current_location_marker'),
                        ),
                      ),
                    ],
                  ),
                SafeArea(
                  top: false,
                  child: SimpleAttributionLayer.singleLink(
                    alignment: Alignment.bottomLeft,
                    text: '© OpenStreetMap contributors',
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _SearchEntryBar(onTap: _onSearchTap),
                    const SizedBox(height: 10),
                    _buildStatusBanner(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        key: const Key('my_location_button'),
        backgroundColor: Colors.white,
        foregroundColor: _primary,
        onPressed: _isLocating ? null : _onMyLocationPressed,
        tooltip: 'My Location',
        child: _isLocating
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: _primary,
                ),
              )
            : const Icon(Icons.my_location),
      ),
    );
  }

  List<Marker> _buildParkingMarkers() {
    return _areas
        .map((area) {
          final key = _areaKey(area);
          final isSelected = _selectedAreaKey == key;
          return Marker(
            point: LatLng(area.latitude, area.longitude),
            width: isSelected ? 48 : 40,
            height: isSelected ? 48 : 40,
            child: GestureDetector(
              key: Key('parking_marker_$key'),
              onTap: () {
                setState(() {
                  _selectedAreaKey = isSelected ? null : key;
                });
              },
              child: _ParkingMarkerPin(isSelected: isSelected),
            ),
          );
        })
        .toList(growable: false);
  }

  Widget _buildStatusBanner() {
    if (_isLoadingAreas) {
      return const Center(
        child: _StatusPill(
          icon: Icons.sync,
          message: 'Loading parking areas...',
        ),
      );
    }

    if (_areasError != null) {
      return Center(
        child: _StatusPill(
          icon: Icons.error_outline,
          iconColor: Colors.red,
          message: _areasError!,
          actionLabel: 'Retry',
          onAction: () => _loadAreasForCurrentViewport(force: true),
        ),
      );
    }

    if (_hasLoadedOnce && _areas.isEmpty) {
      return const Center(
        child: _StatusPill(
          icon: Icons.local_parking_outlined,
          message: 'No active parking areas in this area yet.',
        ),
      );
    }

    if (_hasTileLoadError) {
      return Center(
        child: _StatusPill(
          icon: Icons.wifi_off_outlined,
          iconColor: Colors.orange,
          message: 'Map tiles could not load. Check your connection.',
          actionLabel: 'Dismiss',
          onAction: () => setState(() => _hasTileLoadError = false),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _SearchEntryBar extends StatelessWidget {
  const _SearchEntryBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        key: const Key('home_search_field'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: const Row(
            children: [
              Icon(Icons.search, color: Color(0xFF3F46F9), size: 22),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Search parking in Egypt...',
                  style: TextStyle(color: Color(0xFF6B7280), fontSize: 15),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.message,
    this.iconColor = const Color(0xFF3F46F9),
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final Color iconColor;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      elevation: 2,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: iconColor),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF1F2937),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onAction,
                child: Text(
                  actionLabel!,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF3F46F9),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ParkingMarkerPin extends StatelessWidget {
  const _ParkingMarkerPin({required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF3F46F9);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: isSelected ? const Color(0xFF1E22AA) : primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: isSelected ? 3 : 2.5),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? primary.withValues(alpha: 0.45)
                : Colors.black26,
            blurRadius: isSelected ? 10 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        'P',
        style: TextStyle(
          color: Colors.white,
          fontSize: isSelected ? 20 : 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _CurrentLocationMarker extends StatelessWidget {
  const _CurrentLocationMarker({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blue.withValues(alpha: 0.22),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(
          color: const Color(0xFF2563EB),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
        ),
      ),
    );
  }
}
