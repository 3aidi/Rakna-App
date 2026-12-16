// "Reservations" screen: every driver booking in one searchable,
// status-filterable table. Read-only by design: the admin inspects
// bookings here, drivers own creating and cancelling them.
// This screen loads and filters; ReservationsTableCard only renders.
import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/space_repository.dart';
import '../../admin_reservation_helpers.dart';
import '../../widgets/admin_icon_rail.dart';
import '../../widgets/admin_shell_scaffold.dart';
import '../../widgets/booking_status_pill.dart';
import '../widgets/reservations_table_card.dart';

/// Repositories and navigation callbacks are injected by the admin
/// router. Search state comes from the shared AdminSearchQuery mixin.
///
/// Admin web screen for viewing and inspecting all driver reservations.
class AdminReservationsScreen extends StatefulWidget {
  const AdminReservationsScreen({
    super.key,
    required this.authRepository,
    required this.adminAreaRepository,
    required this.spaceRepository,
    required this.reservationRepository,
    required this.onOpenDashboard,
    required this.onOpenParkingAreas,
  });

  final AuthRepository authRepository;
  final AdminAreaRepository adminAreaRepository;
  final SpaceRepository spaceRepository;
  final ReservationRepository reservationRepository;
  final VoidCallback onOpenDashboard;
  final VoidCallback onOpenParkingAreas;

  @override
  State<AdminReservationsScreen> createState() =>
      _AdminReservationsScreenState();
}

/// Holds the loaded reservations, lookup maps, and selected filter tab.
/// Filtering happens in build() over the loaded set, so switching tabs
/// or typing in search never triggers a new Firestore query.
class _AdminReservationsScreenState extends State<AdminReservationsScreen>
    with AdminSearchQuery {
  bool _isLoading = true;
  String? _errorMessage;

  List<AreaModel> _areas = const <AreaModel>[];
  List<ReservationModel> _reservations = const <ReservationModel>[];
  Map<String, Map<String, String>> _spaceNumbersByArea =
      const <String, Map<String, String>>{};
  Map<String, UserModel> _driversById = const <String, UserModel>{};

  /// Instant the Active/Upcoming/Completed classification is relative
  /// to; refreshed per load so statuses and counts stay consistent.
  DateTime _referenceNow = DateTime.now();
  ReservationFilterTab _selectedFilter = ReservationFilterTab.all;

  @override
  void initState() {
    super.initState();
    unawaited(_loadData());
  }

  /// Loads the 200 newest reservations (by creation time, so cancelled
  /// bookings keep their natural place) plus all areas, then the space-
  /// number and driver-profile lookups needed to label each row.
  ///
  /// An areas failure is tolerated as an empty list: rows still render
  /// with "Unknown area" rather than the whole screen erroring.
  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final now = DateTime.now();
    try {
      final fetched = await Future.wait<Object>([
        widget.reservationRepository.getReservations(limit: 200),
        widget.adminAreaRepository.getAllAreas().catchError(
          (_) => const <AreaModel>[],
        ),
      ]);
      if (!mounted) return;

      final reservations = fetched[0] as List<ReservationModel>;
      final areas = fetched[1] as List<AreaModel>;

      final lookups = await Future.wait<Object>([
        AdminReservationHelpers.loadSpaceNumbersFor(
          reservations,
          spaceRepository: widget.spaceRepository,
        ),
        widget.authRepository.getUserProfilesByIds(
          reservations.map((r) => r.driverId),
        ),
      ]);
      if (!mounted) return;

      setState(() {
        _referenceNow = now;
        _reservations = reservations;
        _areas = areas;
        _spaceNumbersByArea = lookups[0] as Map<String, Map<String, String>>;
        _driversById = lookups[1] as Map<String, UserModel>;
        _isLoading = false;
      });
    } on ReservationRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load reservations right now.';
        _isLoading = false;
      });
    }
  }

  /// Rail taps: Reservations is already here, the rest go to the router.
  void _handleNavSectionSelected(AdminNavSection section) {
    switch (section) {
      case AdminNavSection.dashboard:
        widget.onOpenDashboard();
      case AdminNavSection.areas:
        widget.onOpenParkingAreas();
      case AdminNavSection.reservations:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final areasById = <String, AreaModel>{
      for (final area in _areas)
        if (area.id != null) area.id!: area,
    };
    final allItems = AdminReservationHelpers.buildItems(
      reservations: _reservations,
      areasById: areasById,
      spaceNumbersByArea: _spaceNumbersByArea,
      driversById: _driversById,
      nowUtc: _referenceNow.toUtc(),
      currentUser: FirebaseAuth.instance.currentUser,
    );

    // Tab counts are tallied over ALL loaded reservations before any
    // filtering, so each chip always shows its true total even while
    // another tab or a search query is narrowing the visible rows.
    var activeCount = 0;
    var upcomingCount = 0;
    var completedCount = 0;
    var cancelledCount = 0;
    for (final item in allItems) {
      switch (item.displayStatus) {
        case BookingDisplayStatus.active:
          activeCount++;
        case BookingDisplayStatus.upcoming:
          upcomingCount++;
        case BookingDisplayStatus.completed:
          completedCount++;
        case BookingDisplayStatus.cancelled:
          cancelledCount++;
      }
    }

    // A row must pass both gates: the selected status tab AND the
    // search text (driver, email, area, or space; status names are
    // matched by the tabs here, not by search).
    final filtered = allItems
        .where((item) {
          final matchesFilter = switch (_selectedFilter) {
            ReservationFilterTab.all => true,
            ReservationFilterTab.active =>
              item.displayStatus == BookingDisplayStatus.active,
            ReservationFilterTab.upcoming =>
              item.displayStatus == BookingDisplayStatus.upcoming,
            ReservationFilterTab.completed =>
              item.displayStatus == BookingDisplayStatus.completed,
            ReservationFilterTab.cancelled =>
              item.displayStatus == BookingDisplayStatus.cancelled,
          };
          if (!matchesFilter) return false;
          return item.matchesSearch(searchQuery);
        })
        .toList(growable: false);

    return AdminShellScaffold(
      activeSection: AdminNavSection.reservations,
      authRepository: widget.authRepository,
      onSectionSelected: _handleNavSectionSelected,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: ReservationsTableCard(
          isLoading: _isLoading,
          errorMessage: _errorMessage,
          onRetry: _loadData,
          searchController: searchController,
          hasSearchQuery: searchQuery.isNotEmpty,
          onRefreshPressed: _loadData,
          selectedFilter: _selectedFilter,
          onFilterChanged: (tab) => setState(() => _selectedFilter = tab),
          allCount: allItems.length,
          activeCount: activeCount,
          upcomingCount: upcomingCount,
          completedCount: completedCount,
          cancelledCount: cancelledCount,
          items: filtered,
          // Lets the table tell "filters matched nothing" apart from
          // "no reservations exist yet" in its empty message.
          hasActiveFilters:
              _selectedFilter != ReservationFilterTab.all ||
              searchQuery.isNotEmpty,
        ),
      ),
    );
  }
}
