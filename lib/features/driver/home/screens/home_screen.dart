import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/firestore_constants.dart';
import '../../../../core/constants/map_constants.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../data/datasources/firebase/firebase_area_repository.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/area_repository.dart';
import '../widgets/greeting_header.dart';
import '../widgets/home_bottom_navigation.dart';
import '../widgets/parking_details_card.dart';
import '../widgets/parking_marker.dart';
import '../widgets/parking_search_bar.dart';
import '../widgets/search_suggestions_panel.dart';

/// Map-first Driver Home screen backed by OpenStreetMap and Firestore.
class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    this.areaRepository,
    this.locationService,
    this.tileProvider,
    this.tileUrlTemplate = defaultOsmTileUrl,
    this.authDisplayName,
    this.loadFirestoreDisplayName,
    this.currentTime,
  });

  static const String defaultOsmTileUrl = MapConstants.osmTileUrl;

  /// Default map center around King Salman International University, El Tur,
  /// South Sinai, Egypt.
  static const LatLng defaultEgyptCenter = MapConstants.defaultEgyptCenter;
  static const double defaultZoom = MapConstants.defaultZoom;

  final AreaRepository? areaRepository;
  final LocationService? locationService;
  final TileProvider? tileProvider;
  final String tileUrlTemplate;
  final String? authDisplayName;
  final Future<String?> Function()? loadFirestoreDisplayName;
  final DateTime? currentTime;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Duration _viewportDebounceDuration = Duration(milliseconds: 450);
  static const int _maxNearbySuggestions = 3;
  static const Distance _distanceCalculator = Distance(roundResult: false);
  static final NumberFormat _kmFormat = NumberFormat('0.0', 'en_US');

  late final MapController _mapController;
  late final AreaRepository _areaRepository;
  late final LocationService _locationService;
  late final TextEditingController _searchController;
  late final FocusNode _searchFocusNode;

  final StreamController<void> _tileResetController =
      StreamController<void>.broadcast();

  Timer? _viewportDebounce;
  int _loadSequence = 0;
  GeoViewportBounds? _lastLoadedBounds;
  GeoViewportBounds? _inFlightBounds;

  List<AreaModel> _areas = const <AreaModel>[];
  bool _isLoadingAreas = false;
  bool _hasLoadedOnce = false;
  String? _areasError;
  String? _tileErrorMessage;

  bool _isSearchOpen = false;
  String _searchQuery = '';

  String? _selectedAreaKey;
  LatLng? _currentLocation;
  bool _isLocating = false;
  DriverHomeTab _activeTab = DriverHomeTab.explore;
  String? _greetingDisplayName;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _areaRepository = widget.areaRepository ?? FirebaseAreaRepository();
    _locationService = widget.locationService ?? const LocationService();
    _searchController = TextEditingController();
    _searchFocusNode = FocusNode()..addListener(_handleSearchFocusChange);
    _resolveGreetingDisplayName();
  }

  Future<void> _resolveGreetingDisplayName() async {
    final authName = _readAuthDisplayName();
    if (_hasUsableName(authName)) {
      _greetingDisplayName = authName;
      return;
    }

    final firestoreLoader = widget.loadFirestoreDisplayName;
    if (firestoreLoader != null) {
      try {
        final loaded = await firestoreLoader();
        if (mounted && _hasUsableName(loaded)) {
          setState(() => _greetingDisplayName = loaded);
        }
      } catch (_) {}
      return;
    }

    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection(FirestoreConstants.usersCollection)
          .doc(uid)
          .get();
      final raw = doc.data()?[FirestoreConstants.fieldDisplayName];
      if (mounted && raw is String && _hasUsableName(raw)) {
        setState(() => _greetingDisplayName = raw);
      }
    } catch (_) {
      // Keep GreetingHeader fallback when user profile cannot be loaded.
    }
  }

  String? _readAuthDisplayName() {
    if (widget.authDisplayName != null) {
      return widget.authDisplayName;
    }
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.displayName;
  }

  bool _hasUsableName(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty && !trimmed.contains('@');
  }

  @override
  void dispose() {
    _viewportDebounce?.cancel();
    _tileResetController.close();
    _searchFocusNode
      ..removeListener(_handleSearchFocusChange)
      ..dispose();
    _searchController.dispose();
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
    }
    if (_isLoadingAreas &&
        _inFlightBounds != null &&
        _boundsMatch(bounds, _inFlightBounds!)) {
      return;
    }

    final requestId = ++_loadSequence;
    _inFlightBounds = bounds;
    if (mounted) {
      setState(() {
        _isLoadingAreas = true;
        _areasError = null;
        if (force) {
          _hasLoadedOnce = false;
        }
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
        _areasError = AppStrings.loadParkingAreasFailed;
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
        message: AppStrings.determineLocationFailed,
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
      _mapController.move(position, MapConstants.focusedZoom);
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
          ? SnackBarAction(
              label: AppStrings.retry,
              onPressed: _onMyLocationPressed,
            )
          : null,
    );
  }

  void _handleSearchFocusChange() {
    if (_searchFocusNode.hasFocus && !_isSearchOpen && mounted) {
      setState(() => _isSearchOpen = true);
    }
  }

  void _openSearch() {
    if (!_isSearchOpen) {
      setState(() => _isSearchOpen = true);
    }
    if (!_searchFocusNode.hasFocus) {
      _searchFocusNode.requestFocus();
    }
  }

  void _closeSearch() {
    _searchFocusNode.unfocus();
    if (_isSearchOpen && mounted) {
      setState(() => _isSearchOpen = false);
    }
  }

  void _onSearchChanged(String value) {
    setState(() {
      _searchQuery = value;
      _isSearchOpen = true;
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _isSearchOpen = true;
    });
    _searchFocusNode.requestFocus();
  }

  void _selectSearchResult(AreaModel area) {
    _searchFocusNode.unfocus();
    _searchController.value = TextEditingValue(
      text: area.name,
      selection: TextSelection.collapsed(offset: area.name.length),
    );
    setState(() {
      _searchQuery = area.name;
      _isSearchOpen = false;
      _selectedAreaKey = _areaKey(area);
    });

    final targetZoom = _safeMapZoom() < MapConstants.focusedZoom
        ? MapConstants.focusedZoom
        : _safeMapZoom();
    _mapController.move(LatLng(area.latitude, area.longitude), targetZoom);
    unawaited(_loadAreasForCurrentViewport());
  }

  LatLng _searchReferencePoint() {
    if (_currentLocation != null) {
      return _currentLocation!;
    }
    try {
      return _mapController.camera.center;
    } catch (_) {
      return HomeScreen.defaultEgyptCenter;
    }
  }

  double _safeMapZoom() {
    try {
      return _mapController.camera.zoom;
    } catch (_) {
      return HomeScreen.defaultZoom;
    }
  }

  List<({AreaModel area, String distanceLabel})> _buildSearchResults() {
    final reference = _searchReferencePoint();
    final trimmedQuery = _searchQuery.trim().toLowerCase();

    final candidates = _areas.where((area) {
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
        ? withDistances.take(_maxNearbySuggestions)
        : withDistances;

    return limited
        .map(
          (entry) =>
              (area: entry.area, distanceLabel: _formatDistance(entry.meters)),
        )
        .toList(growable: false);
  }

  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${_kmFormat.format(meters / 1000)} km';
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  void _onNavigationTabSelected(DriverHomeTab tab) {
    switch (tab) {
      case DriverHomeTab.bookings:
        _showMessage('Bookings is not built yet.');
        return;
      case DriverHomeTab.profile:
        _showMessage('Profile is not built yet.');
        return;
      case DriverHomeTab.explore:
        unawaited(_refreshHomeScreen());
        return;
    }
  }

  Future<void> _refreshHomeScreen() async {
    _viewportDebounce?.cancel();
    _searchFocusNode.unfocus();
    _searchController.clear();
    final hadTileError = _tileErrorMessage != null;

    setState(() {
      _activeTab = DriverHomeTab.explore;
      _selectedAreaKey = null;
      _searchQuery = '';
      _isSearchOpen = false;
      _tileErrorMessage = null;
      _areasError = null;
      _lastLoadedBounds = null;
    });

    if (hadTileError && !_tileResetController.isClosed) {
      _tileResetController.add(null);
    }

    try {
      _mapController.move(
        HomeScreen.defaultEgyptCenter,
        HomeScreen.defaultZoom,
      );
    } catch (_) {
      // Ignore if map controller is not attached yet.
    }

    await _loadAreasForCurrentViewport(force: true);
  }

  void _onTileLoadError(TileImage tile, Object error, StackTrace? stackTrace) {
    if (kDebugMode) {
      debugPrint(
        'OSM tile error at z=${tile.coordinates.z}, '
        'x=${tile.coordinates.x}, y=${tile.coordinates.y}: $error',
      );
      if (stackTrace != null) {
        debugPrint(stackTrace.toString());
      }
    }

    final message = _classifyTileError(error);
    if (mounted && _tileErrorMessage != message) {
      setState(() => _tileErrorMessage = message);
    }
  }

  String _classifyTileError(Object error) {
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

  void _retryTileLoad() {
    setState(() => _tileErrorMessage = null);
    if (!_tileResetController.isClosed) {
      _tileResetController.add(null);
    }
  }

  String _areaKey(AreaModel area) =>
      area.id ?? '${area.latitude},${area.longitude},${area.name}';

  AreaModel? _selectedArea() {
    final key = _selectedAreaKey;
    if (key == null) return null;
    for (final area in _areas) {
      if (_areaKey(area) == key) return area;
    }
    return null;
  }

  String? _distanceAwayLabel(AreaModel area) {
    final reference = _searchReferencePoint();
    final meters = _distanceCalculator.as(
      LengthUnit.Meter,
      reference,
      LatLng(area.latitude, area.longitude),
    );
    if (!meters.isFinite) return null;
    return '${_formatDistance(meters)} away';
  }

  @override
  Widget build(BuildContext context) {
    final selectedArea = _selectedArea();
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomControlsOffset =
        HomeBottomNavigation.barHeight +
        HomeBottomNavigation.exploreOverhang +
        bottomInset +
        8;

    return Scaffold(
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: HomeScreen.defaultEgyptCenter,
                initialZoom: HomeScreen.defaultZoom,
                minZoom: MapConstants.minZoom,
                maxZoom: MapConstants.maxZoom,
                onMapReady: _onMapReady,
                onMapEvent: _onMapEvent,
                onTap: (_, _) {
                  if (_isSearchOpen || _searchFocusNode.hasFocus) {
                    _closeSearch();
                  }
                  if (_selectedAreaKey != null) {
                    setState(() => _selectedAreaKey = null);
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: widget.tileUrlTemplate,
                  userAgentPackageName: MapConstants.tileUserAgentPackageName,
                  tileProvider: widget.tileProvider,
                  evictErrorTileStrategy: EvictErrorTileStrategy.notVisible,
                  reset: _tileResetController.stream,
                  errorTileCallback: _onTileLoadError,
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
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.0, 0.72, 1.0],
                          colors: [
                            Colors.white.withValues(alpha: 0.96),
                            Colors.white.withValues(alpha: 0.88),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GreetingHeader(
                          displayName: _greetingDisplayName,
                          currentTime: widget.currentTime,
                        ),
                        const SizedBox(height: 12),
                        TapRegion(
                          onTapOutside: (_) {
                            if (_isSearchOpen || _searchFocusNode.hasFocus) {
                              _closeSearch();
                            }
                          },
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ParkingSearchBar(
                                controller: _searchController,
                                focusNode: _searchFocusNode,
                                hasText: _searchQuery.isNotEmpty,
                                onTap: _openSearch,
                                onChanged: _onSearchChanged,
                                onClear: _clearSearch,
                              ),
                              if (_isSearchOpen) ...[
                                const SizedBox(height: 8),
                                SearchSuggestionsPanel(
                                  isLoading: _isLoadingAreas && _areas.isEmpty,
                                  errorMessage: _areas.isEmpty
                                      ? _areasError
                                      : null,
                                  onRetryLoad: () =>
                                      _loadAreasForCurrentViewport(force: true),
                                  query: _searchQuery,
                                  results: _buildSearchResults(),
                                  areaKeyOf: _areaKey,
                                  onSelect: _selectSearchResult,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!_isSearchOpen) ...[
                          const SizedBox(height: 10),
                          _buildStatusBanner(),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: AppDimensions.spacingMd,
            right: AppDimensions.spacingMd,
            bottom: bottomControlsOffset,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: FloatingActionButton(
                    key: const Key('my_location_button'),
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    onPressed: _isLocating ? null : _onMyLocationPressed,
                    tooltip: 'My Location',
                    child: _isLocating
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: AppColors.primary,
                            ),
                          )
                        : const Icon(Icons.my_location),
                  ),
                ),
                if (selectedArea != null) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: ParkingDetailsCard(
                      area: selectedArea,
                      distanceLabel: _distanceAwayLabel(selectedArea),
                      onReservePressed: () =>
                          _showMessage('Booking is not available yet.'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: HomeBottomNavigation(
        activeTab: _activeTab,
        onTabSelected: _onNavigationTabSelected,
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
              child: ParkingMarkerPin(isSelected: isSelected),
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
          message: AppStrings.loadingParkingAreas,
        ),
      );
    }

    if (_areasError != null) {
      return Center(
        child: _StatusPill(
          icon: Icons.error_outline,
          iconColor: Colors.red,
          message: _areasError!,
          actionLabel: AppStrings.retry,
          onAction: () => _loadAreasForCurrentViewport(force: true),
        ),
      );
    }

    if (_hasLoadedOnce && _areas.isEmpty) {
      return const Center(
        child: _StatusPill(
          icon: Icons.local_parking_outlined,
          message: AppStrings.noActiveParkingAreas,
        ),
      );
    }

    if (_tileErrorMessage != null) {
      return Center(
        child: _StatusPill(
          icon: Icons.warning_amber_rounded,
          iconColor: Colors.orange,
          message: _tileErrorMessage!,
          actionLabel: AppStrings.retry,
          onAction: _retryTileLoad,
          onDismiss: () => setState(() => _tileErrorMessage = null),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.icon,
    required this.message,
    this.iconColor = AppColors.primary,
    this.actionLabel,
    this.onAction,
    this.onDismiss,
  });

  final IconData icon;
  final Color iconColor;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;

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
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            if (onDismiss != null) ...[
              const SizedBox(width: 6),
              GestureDetector(
                key: const Key('tile_error_dismiss_button'),
                onTap: onDismiss,
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ],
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
