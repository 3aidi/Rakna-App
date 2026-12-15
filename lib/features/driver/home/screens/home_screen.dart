import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/map_constants.dart';
import '../../../../core/utils/location_service.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/space_repository.dart';
import '../../../authentication/screens/verify_email_screen.dart';
import '../../booking/widgets/booking_bottom_sheet.dart';
import '../../profile/screens/profile_screen.dart';
import '../../reservations/widgets/my_bookings_view.dart';
import '../../shell/widgets/greeting_header.dart';
import '../../shell/widgets/home_bottom_navigation.dart';
import '../home_map_helpers.dart';
import '../widgets/home_map_overlays.dart';
import '../widgets/parking_details_card.dart';
import '../widgets/parking_marker.dart';
import '../widgets/parking_search_bar.dart';
import '../widgets/search_suggestions_panel.dart';

/// Map-first Driver Home screen backed by MapTiler tiles and Firestore.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _maxNearbySuggestions = 3;

  final MapController _mapController = MapController();
  final AuthRepository _authRepository = AuthRepository();
  final AreaRepository _areaRepository = AreaRepository();
  final SpaceRepository _spaceRepository = SpaceRepository();
  final ReservationRepository _reservationRepository = ReservationRepository();
  final LocationService _locationService = const LocationService();
  final TextEditingController _searchController = TextEditingController();
  late final FocusNode _searchFocusNode;

  List<AreaModel> _areas = const <AreaModel>[];
  bool _isLoadingAreas = false;
  bool _hasLoadedOnce = false;
  String? _areasError;

  bool _isSearchOpen = false;
  String _searchQuery = '';
  Timer? _searchDebounce;

  // Cached marker list: rebuilt only when the areas list instance or the
  // selection changes, not on every screen rebuild.
  List<Marker>? _cachedMarkers;
  List<AreaModel>? _cachedMarkersAreas;
  String? _cachedMarkersSelectedKey;

  String? _selectedAreaKey;
  LatLng? _currentLocation;
  bool _isLocating = false;
  DriverHomeTab _activeTab = DriverHomeTab.explore;
  String? _greetingDisplayName;

  @override
  void initState() {
    super.initState();
    _searchFocusNode = FocusNode()..addListener(_handleSearchFocusChange);
    _resolveGreetingDisplayName();
    unawaited(_loadActiveAreas());
  }

  Future<void> _resolveGreetingDisplayName() async {
    final user = FirebaseAuth.instance.currentUser;
    final authName = user?.displayName;
    if (_hasUsableName(authName)) {
      _greetingDisplayName = authName;
      return;
    }

    final uid = user?.uid;
    if (uid == null) return;

    final loaded = await _authRepository.getUserDisplayName(uid);
    if (mounted && _hasUsableName(loaded)) {
      setState(() => _greetingDisplayName = loaded);
    }
  }

  bool _hasUsableName(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty && !trimmed.contains('@');
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchFocusNode
      ..removeListener(_handleSearchFocusChange)
      ..dispose();
    _searchController.dispose();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _loadActiveAreas() async {
    if (_isLoadingAreas) return;
    setState(() {
      _isLoadingAreas = true;
      _areasError = null;
    });

    try {
      final fetched = await _areaRepository.getActiveAreas();
      if (!mounted) return;
      final hasSelected =
          _selectedAreaKey != null &&
          fetched.any((a) => HomeMapHelpers.areaKey(a) == _selectedAreaKey);
      setState(() {
        _areas = fetched;
        if (!hasSelected) _selectedAreaKey = null;
        _hasLoadedOnce = true;
        _isLoadingAreas = false;
      });
    } on AreaRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _areasError = e.message;
        _hasLoadedOnce = true;
        _isLoadingAreas = false;
      });
    } catch (_) {
      if (!mounted) return;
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

    final result = await _locationService.getCurrentLocation();
    if (!mounted) return;
    setState(() => _isLocating = false);

    if (result.position != null) {
      setState(() => _currentLocation = result.position);
      _mapController.move(result.position!, MapConstants.focusedZoom);
      return;
    }

    showToast(
      context,
      result.error ?? 'Location is unavailable. You can continue exploring the map manually.',
      ToastType.info,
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
    // Debounce: typing shouldn't rebuild the whole screen (map included)
    // and re-filter on every keystroke.
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      setState(() {
        _searchQuery = value;
        _isSearchOpen = true;
      });
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _isSearchOpen = true;
    });
    _searchFocusNode.requestFocus();
  }

  void _selectSearchResult(AreaModel area) {
    _searchDebounce?.cancel();
    _searchFocusNode.unfocus();
    FocusManager.instance.primaryFocus?.unfocus();
    _searchController.value = TextEditingValue(
      text: area.name,
      selection: TextSelection.collapsed(offset: area.name.length),
    );
    setState(() {
      _searchQuery = area.name;
      _isSearchOpen = false;
      _selectedAreaKey = HomeMapHelpers.areaKey(area);
    });

    final targetZoom = _safeMapZoom() < MapConstants.focusedZoom
        ? MapConstants.focusedZoom
        : _safeMapZoom();
    _mapController.move(LatLng(area.latitude, area.longitude), targetZoom);
  }

  LatLng _searchReferencePoint() {
    if (_currentLocation != null) return _currentLocation!;
    try {
      return _mapController.camera.center;
    } catch (_) {
      return MapConstants.defaultEgyptCenter;
    }
  }

  double _safeMapZoom() {
    try {
      return _mapController.camera.zoom;
    } catch (_) {
      return MapConstants.defaultZoom;
    }
  }

  List<({AreaModel area, String distanceLabel})> _buildSearchResults() {
    return HomeMapHelpers.filterAndSortAreas(
      areas: _areas,
      query: _searchQuery,
      reference: _searchReferencePoint(),
      maxNearbySuggestions: _maxNearbySuggestions,
    );
  }

  String? _currentDriverId() => FirebaseAuth.instance.currentUser?.uid;

  /// Hard gate: booking requires a verified email. Reloads the user so
  /// a stale cached flag is never trusted; unverified drivers (or a
  /// failed check, e.g. offline) go to the verification screen instead
  /// of booking, and only a confirmed verification lets them through.
  Future<bool> _ensureEmailVerified() async {
    bool verified;
    try {
      verified = await _authRepository.reloadAndCheckEmailVerified();
    } catch (_) {
      verified = false;
    }
    if (verified) return true;
    if (!mounted) return false;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (routeContext) => VerifyEmailScreen(
          authRepository: _authRepository,
          email: _authRepository.currentUserEmail ?? '',
          showContinueWithoutVerifying: false,
          onContinue: () => Navigator.of(routeContext).pop(false),
          onVerified: () => Navigator.of(routeContext).pop(true),
        ),
      ),
    );
    return result ?? false;
  }

  Future<void> _openBookingSheet(AreaModel area) async {
    if (!await _ensureEmailVerified()) return;
    if (!mounted) return;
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
      case DriverHomeTab.profile:
        setState(() {
          _isSearchOpen = false;
          _searchFocusNode.unfocus();
          _activeTab = tab;
        });
      case DriverHomeTab.explore:
        setState(() => _activeTab = DriverHomeTab.explore);
        unawaited(_loadActiveAreas());
    }
  }

  AreaModel? _selectedArea() {
    final key = _selectedAreaKey;
    if (key == null) return null;
    for (final area in _areas) {
      if (HomeMapHelpers.areaKey(area) == key) return area;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selectedArea = _selectedArea();

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: MapConstants.defaultEgyptCenter,
                initialZoom: MapConstants.defaultZoom,
                minZoom: MapConstants.minZoom,
                maxZoom: MapConstants.maxZoom,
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
                  urlTemplate: MapConstants.maptilerTileUrl,
                  userAgentPackageName: MapConstants.tileUserAgentPackageName,
                  evictErrorTileStrategy: EvictErrorTileStrategy.notVisible,
                  // No fade-in animation per tile while panning, and load
                  // a wider ring around the viewport so fast pans don't
                  // outrun tile loading.
                  tileDisplay: const TileDisplay.instantaneous(),
                  panBuffer: 2,
                ),
                MarkerLayer(markers: _buildParkingMarkers()),
                if (_currentLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _currentLocation!,
                        width: 28,
                        height: 28,
                        child: const CurrentLocationMarker(),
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
                          stops: const [0.0, 0.78, 1.0],
                          colors: [
                            Colors.white.withValues(alpha: 0.98),
                            Colors.white.withValues(alpha: 0.94),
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
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_isSearchOpen && selectedArea == null) ...[
                          GreetingHeader(displayName: _greetingDisplayName),
                          const SizedBox(height: 12),
                        ],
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
                                  onRetryLoad: _loadActiveAreas,
                                  query: _searchQuery,
                                  results: _buildSearchResults(),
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
                            onRetryAreas: _loadActiveAreas,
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
            bottom: AppDimensions.spacingMd,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    elevation: 4,
                    shadowColor: Colors.black26,
                    child: InkWell(
                      onTap: _isLocating ? null : _onMyLocationPressed,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        alignment: Alignment.center,
                        child: _isLocating
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.primary,
                                ),
                              )
                            : const Icon(
                                LucideIcons300.locateFixed,
                                size: 20,
                                color: AppColors.primary,
                              ),
                      ),
                    ),
                  ),
                ),
                if (selectedArea != null) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: ParkingDetailsCard(
                      area: selectedArea,
                      distanceLabel: _currentLocation == null
                          ? null
                          : HomeMapHelpers.distanceAwayLabel(
                              selectedArea,
                              _currentLocation!,
                            ),
                      onClose: () => setState(() => _selectedAreaKey = null),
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
                onExplorePressed: () =>
                    _onNavigationTabSelected(DriverHomeTab.explore),
              ),
            ),
          if (_activeTab == DriverHomeTab.profile)
            Positioned.fill(
              child: ProfileScreen(
                authRepository: _authRepository,
                initialDisplayName: _greetingDisplayName,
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
    final cached = _cachedMarkers;
    if (cached != null &&
        identical(_cachedMarkersAreas, _areas) &&
        _cachedMarkersSelectedKey == _selectedAreaKey) {
      return cached;
    }

    final markers = _areas
        .map((area) {
          final key = HomeMapHelpers.areaKey(area);
          final isSelected = _selectedAreaKey == key;
          return Marker(
            point: LatLng(area.latitude, area.longitude),
            width: isSelected ? 48 : 40,
            height: isSelected ? 54 : 46,
            // Pin tip is at the bottom of the marker box, so anchor the
            // box by its bottom center: the tip lands on the area point.
            alignment: Alignment.bottomCenter,
            child: GestureDetector(
              onTap: () =>
                  setState(() => _selectedAreaKey = isSelected ? null : key),
              child: ParkingMarkerPin(isSelected: isSelected),
            ),
          );
        })
        .toList(growable: false);

    _cachedMarkers = markers;
    _cachedMarkersAreas = _areas;
    _cachedMarkersSelectedKey = _selectedAreaKey;
    return markers;
  }
}
