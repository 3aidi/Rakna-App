import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/map_constants.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/space_repository.dart';
import '../../booking/widgets/booking_bottom_sheet.dart';
import '../../profile/screens/profile_screen.dart';
import '../../reservations/widgets/my_bookings_view.dart';
import '../home_map_helpers.dart';
import '../../shell/widgets/greeting_header.dart';
import '../../shell/widgets/home_bottom_navigation.dart';
import '../widgets/home_map_overlays.dart';
import '../widgets/parking_details_card.dart';
import '../widgets/parking_marker.dart';
import '../widgets/parking_search_bar.dart';
import '../widgets/search_suggestions_panel.dart';

/// Map-first Driver Home screen backed by OpenStreetMap and Firestore.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  /// Default map center around King Salman International University, El Tur,
  /// South Sinai, Egypt.
  static const LatLng defaultEgyptCenter = MapConstants.defaultEgyptCenter;
  static const double defaultZoom = MapConstants.defaultZoom;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Duration _viewportDebounceDuration = Duration(milliseconds: 450);
  static const Duration _searchDebounceDuration = Duration(milliseconds: 250);
  static const int _maxNearbySuggestions = 3;

  late final MapController _mapController;
  late final AuthRepository _authRepository;
  late final AreaRepository _areaRepository;
  late final SpaceRepository _spaceRepository;
  late final ReservationRepository _reservationRepository;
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
  Timer? _searchDebounce;
  int _searchSequence = 0;
  List<AreaModel> _searchAreas = const <AreaModel>[];
  bool _isSearchingAreas = false;
  String? _searchError;

  String? _selectedAreaKey;
  AreaModel? _selectedAreaFallback;
  int? _selectedAreaSpaceCount;
  int _spaceCountRequestId = 0;
  LatLng? _currentLocation;
  bool _isLocating = false;
  DriverHomeTab _activeTab = DriverHomeTab.explore;
  String? _greetingDisplayName;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _authRepository = AuthRepository();
    _areaRepository = AreaRepository();
    _spaceRepository = SpaceRepository();
    _reservationRepository = ReservationRepository(
      spaceRepository: _spaceRepository,
    );
    _locationService = const LocationService();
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

    if (Firebase.apps.isEmpty) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final loaded = await _authRepository.getUserDisplayName(uid);
    if (mounted && _hasUsableName(loaded)) {
      setState(() => _greetingDisplayName = loaded);
    }
  }

  String? _readAuthDisplayName() {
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
    _searchDebounce?.cancel();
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
          HomeMapHelpers.boundsMatch(bounds, _lastLoadedBounds!)) {
        return;
      }
    }
    if (_isLoadingAreas &&
        _inFlightBounds != null &&
        HomeMapHelpers.boundsMatch(bounds, _inFlightBounds!)) {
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
      AreaModel? refreshedSelected;
      if (_selectedAreaKey != null) {
        for (final area in activeOnly) {
          if (HomeMapHelpers.areaKey(area) == _selectedAreaKey) {
            refreshedSelected = area;
            break;
          }
        }
      }
      final shouldClearMissingSelected =
          _selectedAreaKey != null &&
          refreshedSelected == null &&
          _selectedAreaFallback != null &&
          bounds.contains(
            _selectedAreaFallback!.latitude,
            _selectedAreaFallback!.longitude,
          );
      setState(() {
        _areas = activeOnly;
        if (refreshedSelected != null) {
          _selectedAreaFallback = refreshedSelected;
        } else if (shouldClearMissingSelected) {
          _selectedAreaKey = null;
          _selectedAreaFallback = null;
          _selectedAreaSpaceCount = null;
          _spaceCountRequestId++;
        }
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
      if (_searchQuery.trim().isNotEmpty &&
          _searchAreas.isEmpty &&
          !_isSearchingAreas) {
        unawaited(_executeGlobalSearch(_searchQuery));
      }
    }
  }

  void _openSearch() {
    if (!_isSearchOpen) {
      setState(() => _isSearchOpen = true);
      if (_searchQuery.trim().isNotEmpty &&
          _searchAreas.isEmpty &&
          !_isSearchingAreas) {
        unawaited(_executeGlobalSearch(_searchQuery));
      }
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
    _searchDebounce?.cancel();
    final trimmed = value.trim();
    if (trimmed.isEmpty) {
      _searchSequence++;
      setState(() {
        _searchQuery = value;
        _isSearchOpen = true;
        _searchAreas = const <AreaModel>[];
        _isSearchingAreas = false;
        _searchError = null;
      });
      return;
    }

    setState(() {
      _searchQuery = value;
      _isSearchOpen = true;
      _isSearchingAreas = true;
      _searchError = null;
    });
    _searchDebounce = Timer(_searchDebounceDuration, () {
      if (!mounted) return;
      unawaited(_executeGlobalSearch(value));
    });
  }

  Future<void> _executeGlobalSearch(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    final requestId = ++_searchSequence;
    if (mounted) {
      setState(() {
        _isSearchingAreas = true;
        _searchError = null;
      });
    }

    try {
      final matches = await _areaRepository.searchActiveAreasByName(trimmed);
      if (!mounted || requestId != _searchSequence) return;
      setState(() {
        _searchAreas = matches;
        _isSearchingAreas = false;
        _searchError = null;
      });
    } on AreaRepositoryException catch (e) {
      if (!mounted || requestId != _searchSequence) return;
      setState(() {
        _searchAreas = const <AreaModel>[];
        _isSearchingAreas = false;
        _searchError = e.message;
      });
    } catch (_) {
      if (!mounted || requestId != _searchSequence) return;
      setState(() {
        _searchAreas = const <AreaModel>[];
        _isSearchingAreas = false;
        _searchError = AppStrings.loadParkingAreasFailed;
      });
    }
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchSequence++;
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _isSearchOpen = true;
      _searchAreas = const <AreaModel>[];
      _isSearchingAreas = false;
      _searchError = null;
    });
    _searchFocusNode.requestFocus();
  }

  void _selectSearchResult(AreaModel area) {
    _searchDebounce?.cancel();
    _searchFocusNode.unfocus();
    _searchController.value = TextEditingValue(
      text: area.name,
      selection: TextSelection.collapsed(offset: area.name.length),
    );
    setState(() {
      _searchQuery = area.name;
      _isSearchOpen = false;
      _selectedAreaKey = HomeMapHelpers.areaKey(area);
      _selectedAreaFallback = area;
      _selectedAreaSpaceCount = null;
    });
    unawaited(_loadSelectedAreaSpaceCount(area));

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
    final hasQuery = _searchQuery.trim().isNotEmpty;
    return HomeMapHelpers.filterAndSortAreas(
      areas: hasQuery ? _searchAreas : _areas,
      query: _searchQuery,
      reference: _searchReferencePoint(),
      maxNearbySuggestions: _maxNearbySuggestions,
    );
  }

  void _showMessage(String message, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message), action: action));
  }

  String? _currentDriverId() {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser?.uid;
  }

  Future<void> _openBookingSheet(AreaModel area) async {
    final viewBookings = await BookingBottomSheet.show(
      context,
      area: area,
      reservationRepository: _reservationRepository,
      driverId: _currentDriverId(),
    );
    if (!mounted) return;
    if (viewBookings == true) {
      setState(() => _activeTab = DriverHomeTab.bookings);
    }
  }

  void _onNavigationTabSelected(DriverHomeTab tab) {
    switch (tab) {
      case DriverHomeTab.bookings:
        setState(() {
          _isSearchOpen = false;
          _searchFocusNode.unfocus();
          _activeTab = DriverHomeTab.bookings;
        });
        return;
      case DriverHomeTab.profile:
        setState(() {
          _isSearchOpen = false;
          _searchFocusNode.unfocus();
          _activeTab = DriverHomeTab.profile;
        });
        return;
      case DriverHomeTab.explore:
        unawaited(_refreshHomeScreen());
        return;
    }
  }

  Future<void> _refreshHomeScreen() async {
    _viewportDebounce?.cancel();
    final hadTileError = _tileErrorMessage != null;

    setState(() {
      _activeTab = DriverHomeTab.explore;
      _tileErrorMessage = null;
      _areasError = null;
      _lastLoadedBounds = null;
    });

    if (hadTileError && !_tileResetController.isClosed) {
      _tileResetController.add(null);
    }

    await _loadAreasForCurrentViewport(force: true);
    if (!mounted) return;

    final selectedArea = _selectedArea();
    if (selectedArea != null) {
      unawaited(_loadSelectedAreaSpaceCount(selectedArea));
    }
    if (_isSearchOpen && _searchQuery.trim().isNotEmpty) {
      unawaited(_executeGlobalSearch(_searchQuery));
    }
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

    final message = HomeMapHelpers.classifyTileError(error);
    if (mounted && _tileErrorMessage != message) {
      setState(() => _tileErrorMessage = message);
    }
  }

  void _retryTileLoad() {
    setState(() => _tileErrorMessage = null);
    if (!_tileResetController.isClosed) {
      _tileResetController.add(null);
    }
  }

  AreaModel? _selectedArea() {
    final key = _selectedAreaKey;
    if (key == null) return null;
    for (final area in _areas) {
      if (HomeMapHelpers.areaKey(area) == key) return area;
    }
    final fallback = _selectedAreaFallback;
    if (fallback != null && HomeMapHelpers.areaKey(fallback) == key) {
      return fallback;
    }
    return null;
  }

  Future<void> _loadSelectedAreaSpaceCount(AreaModel area) async {
    final areaId = area.id?.trim();
    final selectedKey = HomeMapHelpers.areaKey(area);
    final reqId = ++_spaceCountRequestId;

    if (areaId == null || areaId.isEmpty || Firebase.apps.isEmpty) {
      return;
    }

    try {
      final count = await _spaceRepository.getSpaceCountForArea(areaId);
      if (!mounted ||
          reqId != _spaceCountRequestId ||
          _selectedAreaKey != selectedKey) {
        return;
      }
      setState(() => _selectedAreaSpaceCount = count);
    } catch (_) {
      // Keep fallback count when live aggregation fails.
    }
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
                    setState(() {
                      _selectedAreaKey = null;
                      _selectedAreaFallback = null;
                      _selectedAreaSpaceCount = null;
                      _spaceCountRequestId++;
                    });
                  }
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: MapConstants.osmTileUrl,
                  userAgentPackageName: MapConstants.tileUserAgentPackageName,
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
                        child: const CurrentLocationMarker(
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
                        GreetingHeader(displayName: _greetingDisplayName),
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
                                  isLoading: _searchQuery.trim().isNotEmpty
                                      ? _isSearchingAreas
                                      : (_isLoadingAreas && _areas.isEmpty),
                                  errorMessage: _searchQuery.trim().isNotEmpty
                                      ? _searchError
                                      : (_areas.isEmpty ? _areasError : null),
                                  onRetryLoad: _searchQuery.trim().isNotEmpty
                                      ? () => unawaited(
                                          _executeGlobalSearch(_searchQuery),
                                        )
                                      : () => _loadAreasForCurrentViewport(
                                          force: true,
                                        ),
                                  query: _searchQuery,
                                  results: _buildSearchResults(),
                                  areaKeyOf: HomeMapHelpers.areaKey,
                                  onSelect: _selectSearchResult,
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!_isSearchOpen) ...[
                          const SizedBox(height: 10),
                          HomeStatusBanner(
                            isLoadingAreas: _isLoadingAreas,
                            hasLoadedOnce: _hasLoadedOnce,
                            hasAreas: _areas.isNotEmpty,
                            areasError: _areasError,
                            tileErrorMessage: _tileErrorMessage,
                            onRetryAreas: () =>
                                _loadAreasForCurrentViewport(force: true),
                            onRetryTiles: _retryTileLoad,
                            onDismissTileError: () =>
                                setState(() => _tileErrorMessage = null),
                          ),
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
                      distanceLabel: HomeMapHelpers.distanceAwayLabel(
                        selectedArea,
                        _searchReferencePoint(),
                      ),
                      spaceCount: _selectedAreaSpaceCount,
                      onReservePressed: () => _openBookingSheet(selectedArea),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (_activeTab == DriverHomeTab.bookings)
            Positioned.fill(
              child: MyBookingsView(
                reservationRepository: _reservationRepository,
                areaRepository: _areaRepository,
                spaceRepository: _spaceRepository,
                driverId: _currentDriverId(),
                onExplorePressed: () => unawaited(_refreshHomeScreen()),
              ),
            ),
          if (_activeTab == DriverHomeTab.profile)
            Positioned.fill(
              child: ProfileScreen(
                authRepository: _authRepository,
                initialDisplayName: _greetingDisplayName,
                onMyBookingsPressed: () =>
                    _onNavigationTabSelected(DriverHomeTab.bookings),
                onDisplayNameChanged: (name) {
                  if (mounted) {
                    setState(() => _greetingDisplayName = name);
                  }
                },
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
          final key = HomeMapHelpers.areaKey(area);
          final isSelected = _selectedAreaKey == key;
          return Marker(
            point: LatLng(area.latitude, area.longitude),
            width: isSelected ? 48 : 40,
            height: isSelected ? 48 : 40,
            child: GestureDetector(
              key: Key('parking_marker_$key'),
              onTap: () {
                if (isSelected) {
                  setState(() {
                    _selectedAreaKey = null;
                    _selectedAreaFallback = null;
                    _selectedAreaSpaceCount = null;
                    _spaceCountRequestId++;
                  });
                } else {
                  setState(() {
                    _selectedAreaKey = key;
                    _selectedAreaFallback = area;
                    _selectedAreaSpaceCount = null;
                  });
                  unawaited(_loadSelectedAreaSpaceCount(area));
                }
              },
              child: ParkingMarkerPin(isSelected: isSelected),
            ),
          );
        })
        .toList(growable: false);
  }
}
