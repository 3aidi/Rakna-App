// Driver Home: the map-first shell of the driver app.
// Owns the Explore state (loaded areas, search, selected pin, GPS
// position) and hosts the Bookings and Profile tabs over the map.
// Talks to the area/auth/reservation repositories and Firebase
// Auth; the map, search bar, cards, and panels are separate
// widgets that only receive values and callbacks from here.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';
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
import '../widgets/home_map_view.dart';
import '../widgets/parking_details_card.dart';
import '../widgets/parking_search_bar.dart';
import '../widgets/search_suggestions_panel.dart';

/// Map-first Driver Home screen backed by MapTiler tiles and Firestore.
/// What the driver sees after sign-in: greeting, search bar, and
/// parking pins on a MapTiler map, with Bookings / Explore / Profile
/// tabs below. Tapping a pin opens its details card; Reserve runs
/// the email-verification gate, then opens the booking sheet.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

/// All Home state in one place: areas and their load/error flags,
/// search open/query/debounce, selected area key, current location,
/// active tab, and the greeting name. Repositories are created here
/// and handed down, so child widgets never fetch on their own.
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

  String? _selectedAreaKey;
  LatLng? _currentLocation;
  bool _isLocating = false;
  DriverHomeTab _activeTab = DriverHomeTab.explore;
  String? _greetingDisplayName;

  /// Wires the search focus listener, resolves the greeting name,
  /// and starts loading active parking areas for the pins.
  @override
  void initState() {
    super.initState();
    _searchFocusNode = FocusNode()..addListener(_handleSearchFocusChange);
    _resolveGreetingDisplayName();
    unawaited(_loadActiveAreas());
  }

  /// Prefers the Firebase Auth display name; falls back to the name
  /// stored in Firestore users/{uid}. An email-looking value is never
  /// greeted with, so a missing name shows "Driver" instead.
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

  /// A name is usable when non-empty and not an email address:
  /// sign-up can leave the email where a name is expected.
  bool _hasUsableName(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isNotEmpty && !trimmed.contains('@');
  }

  /// Cancels the search debounce and releases the focus, text, and
  /// map controllers so no timer or listener outlives the screen.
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

  /// Loads active areas from Firestore for the pins and search.
  /// Guarded against overlapping loads; a selection whose area
  /// vanished (deleted or deactivated) is cleared, and failures
  /// surface as the status banner / search panel error with Retry.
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

  /// Centers the map on the driver's GPS position and drops the
  /// blue dot. Location is optional: denial or failure only shows a
  /// toast, and exploring/searching keep working without it.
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

  /// Focusing the search field opens the suggestions panel, so
  /// nearby areas appear before the driver types anything.
  void _handleSearchFocusChange() {
    if (_searchFocusNode.hasFocus && !_isSearchOpen && mounted) {
      setState(() => _isSearchOpen = true);
    }
  }

  /// Opens the panel and focuses the field (tap on the bar).
  void _openSearch() {
    if (!_isSearchOpen) {
      setState(() => _isSearchOpen = true);
    }
    if (!_searchFocusNode.hasFocus) {
      _searchFocusNode.requestFocus();
    }
  }

  /// Closes the panel and drops the keyboard; the typed query is
  /// kept, so reopening search resumes where the driver left off.
  void _closeSearch() {
    _searchFocusNode.unfocus();
    if (_isSearchOpen && mounted) {
      setState(() => _isSearchOpen = false);
    }
  }

  /// Applies the typed query after a 150 ms pause (see inline note)
  /// and keeps the suggestions panel open while typing.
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

  /// The bar's X button: wipes the query, cancels any pending
  /// debounce so stale text cannot reappear, and refocuses so the
  /// panel falls back to nearby suggestions.
  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      _isSearchOpen = true;
    });
    _searchFocusNode.requestFocus();
  }

  /// Picking a suggestion selects that area's pin (opening its
  /// details card), closes search, and flies the map to it, zooming
  /// in only if the driver is currently zoomed further out.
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

  /// Distances in suggestions measure from the driver's GPS point
  /// when known, else from the visible map center, else a default
  /// Egypt center before the map has laid out.
  LatLng _searchReferencePoint() {
    if (_currentLocation != null) return _currentLocation!;
    try {
      return _mapController.camera.center;
    } catch (_) {
      return MapConstants.defaultEgyptCenter;
    }
  }

  /// Current zoom, or the default before the map controller is
  /// attached; reading the camera too early throws.
  double _safeMapZoom() {
    try {
      return _mapController.camera.zoom;
    } catch (_) {
      return MapConstants.defaultZoom;
    }
  }

  /// Suggestions for the panel: active areas matching the query,
  /// nearest first, capped at 3 while the query is blank.
  List<({AreaModel area, String distanceLabel})> _buildSearchResults() {
    return HomeMapHelpers.filterAndSortAreas(
      areas: _areas,
      query: _searchQuery,
      reference: _searchReferencePoint(),
      maxNearbySuggestions: _maxNearbySuggestions,
    );
  }

  /// Signed-in driver's uid, handed to booking and My Bookings;
  /// null would mean signed out, which routing normally prevents.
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

  /// Reserve button flow: verification gate first, then the booking
  /// sheet. If the driver finishes and taps View My Bookings, the
  /// sheet reports true and this switches to the Bookings tab.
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

  /// Tab switches. Bookings/Profile render over the map (search is
  /// closed first); returning to Explore reloads areas so pins
  /// reflect anything the admin changed meanwhile.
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

  /// Resolves the selected pin key back to its area, or null when
  /// nothing is selected or the area is no longer loaded.
  AreaModel? _selectedArea() {
    final key = _selectedAreaKey;
    if (key == null) return null;
    for (final area in _areas) {
      if (HomeMapHelpers.areaKey(area) == key) return area;
    }
    return null;
  }

  /// System back on the Home shell never pops the route: Home is
  /// the root screen, and popping it used to reveal onboarding
  /// underneath, which looked like a logout. Back instead closes
  /// search / the details card, returns to Explore from the other
  /// tabs, and only then exits the app. Sheets and pushed screens
  /// (booking, verify-email) are separate routes, so their back
  /// behaviour is untouched.
  void _handleBackPressed(bool didPop) {
    if (didPop) return;
    if (_isSearchOpen || _searchFocusNode.hasFocus) {
      _closeSearch();
      return;
    }
    if (_selectedAreaKey != null) {
      setState(() => _selectedAreaKey = null);
      return;
    }
    if (_activeTab != DriverHomeTab.explore) {
      _onNavigationTabSelected(DriverHomeTab.explore);
      return;
    }
    SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final selectedArea = _selectedArea();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) =>
          _handleBackPressed(didPop),
      child: Scaffold(
      // The white pill floats over this body; there is no docked
      // bottomNavigationBar anymore. Bookings/Profile sit on a
      // full-bleed opaque background with BottomBarBodyPadding
      // inside it, so their content scrolls clear of the pill
      // without the map showing through underneath; the map
      // overlays below sit high enough to clear the pill.
      body: HomeBottomNavigation(
        activeTab: _activeTab,
        onTabSelected: _onNavigationTabSelected,
        body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: HomeMapView(
              mapController: _mapController,
              areas: _areas,
              selectedAreaKey: _selectedAreaKey,
              currentLocation: _currentLocation,
              onMapTap: _handleMapTap,
              onMarkerTap: _handleMarkerTap,
            ),
          ),
          // Soft white fade behind the header, like the approved
          // mockup: near-opaque at the very top, dissolving into
          // the map well below the search bar. The gradient is
          // tall (status bar + 260) with many stops on a smooth
          // curve, so there is no visible edge or hard line where
          // it ends. IgnorePointer keeps map gestures working
          // through it; the greeting pill, avatar, and search bar
          // float on top with their own shadows.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: MediaQuery.paddingOf(context).top + 260,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.25, 0.5, 0.72, 0.88, 1.0],
                    colors: [
                      Colors.white.withValues(alpha: 0.88),
                      Colors.white.withValues(alpha: 0.72),
                      Colors.white.withValues(alpha: 0.48),
                      Colors.white.withValues(alpha: 0.24),
                      Colors.white.withValues(alpha: 0.08),
                      Colors.white.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
          ),
          Positioned(
            left: AppDimensions.spacingMd,
            right: AppDimensions.spacingMd,
            // Clear the floating capsule: ~64 bar height (icon +
            // label + padding) + 16 offset + 16 breathing room.
            bottom: 96,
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
          // Opaque backgrounds run to the bottom edge; the pill
          // clearance padding lives inside them so the map layer
          // underneath never shows through on these tabs.
          if (_activeTab == DriverHomeTab.bookings)
            Positioned.fill(
              child: ColoredBox(
                color: AppColors.surfaceLight,
                child: BottomBarBodyPadding(
                  child: MyBookingsView(
                    reservationRepository: _reservationRepository,
                    areaRepository: _areaRepository,
                    spaceRepository: _spaceRepository,
                    driverId: _currentDriverId(),
                    onExplorePressed: () =>
                        _onNavigationTabSelected(DriverHomeTab.explore),
                  ),
                ),
              ),
            ),
          if (_activeTab == DriverHomeTab.profile)
            Positioned.fill(
              child: ColoredBox(
                color: AppColors.surface,
                child: BottomBarBodyPadding(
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
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  /// Tapping empty map dismisses search and the details card:
  /// the map itself is the "close" gesture.
  void _handleMapTap() {
    if (_isSearchOpen || _searchFocusNode.hasFocus) {
      _closeSearch();
    }
    if (_selectedAreaKey != null) {
      setState(() => _selectedAreaKey = null);
    }
  }

  /// Tapping a pin selects it and opens its card; tapping the
  /// already-selected pin deselects it and closes the card.
  void _handleMarkerTap(String key, {required bool isSelected}) {
    setState(() => _selectedAreaKey = isSelected ? null : key);
  }
}
