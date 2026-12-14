import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart'
    show DocumentSnapshot;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/search_filter.dart';
import '../../../../core/widgets/app_search_field.dart';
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

class _AdminReservationsScreenState extends State<AdminReservationsScreen>
    with SearchQueryState {

  bool _isLoading = true;
  String? _errorMessage;

  List<AreaModel> _areas = const <AreaModel>[];
  List<ReservationModel> _reservations = const <ReservationModel>[];
  Map<String, Map<String, String>> _spaceNumbersByArea =
      const <String, Map<String, String>>{};
  Map<String, UserModel> _driversById = const <String, UserModel>{};

  DateTime _referenceNow = DateTime.now();

  // Cursor pagination (audit B2): pages of 200 appended via Load more,
  // replacing the old silent 200-row cap.
  static const int _pageSize = 200;
  DocumentSnapshot<Object?>? _lastDocument;
  bool _hasMore = false;
  bool _isLoadingMore = false;
  ReservationFilterTab _selectedFilter = ReservationFilterTab.all;

  @override
  void initState() {
    super.initState();
    initSearch();
    unawaited(_loadData());
  }

  @override
  void dispose() {
    disposeSearch();
    super.dispose();
  }


  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final now = DateTime.now();
    try {
      final fetched = await Future.wait<Object>([
        widget.reservationRepository.getReservationsPage(limit: _pageSize),
        widget.adminAreaRepository.getAllAreas().catchError(
          (_) => const <AreaModel>[],
        ),
      ]);
      if (!mounted) return;

      final page =
          fetched[0]
              as ({
                List<ReservationModel> reservations,
                DocumentSnapshot<Object?>? lastDocument,
                bool hasMore,
              });
      final reservations = page.reservations;
      final areas = fetched[1] as List<AreaModel>;
      _lastDocument = page.lastDocument;
      _hasMore = page.hasMore;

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

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await widget.reservationRepository.getReservationsPage(
        limit: _pageSize,
        startAfter: _lastDocument,
      );
      if (!mounted) return;
      final merged = <ReservationModel>[..._reservations, ...page.reservations];
      final lookups = await Future.wait<Object>([
        AdminReservationHelpers.loadSpaceNumbersFor(
          page.reservations,
          spaceRepository: widget.spaceRepository,
        ),
        widget.authRepository.getUserProfilesByIds(
          page.reservations.map((r) => r.driverId),
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _reservations = merged;
        _lastDocument = page.lastDocument;
        _hasMore = page.hasMore;
        _spaceNumbersByArea = <String, Map<String, String>>{
          ..._spaceNumbersByArea,
          ...(lookups[0] as Map<String, Map<String, String>>),
        };
        _driversById = <String, UserModel>{
          ..._driversById,
          ...(lookups[1] as Map<String, UserModel>),
        };
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }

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

    var activeCount = 0;
    var upcomingCount = 0;
    var completedCount = 0;
    var cancelledCount = 0;
    for (final item in allItems) {
      switch (item.displayStatus) {
        case DashboardBookingDisplayStatus.active:
          activeCount++;
        case DashboardBookingDisplayStatus.upcoming:
          upcomingCount++;
        case DashboardBookingDisplayStatus.completed:
          completedCount++;
        case DashboardBookingDisplayStatus.cancelled:
          cancelledCount++;
      }
    }

    final filtered = allItems
        .where((item) {
          final matchesFilter = switch (_selectedFilter) {
            ReservationFilterTab.all => true,
            ReservationFilterTab.active =>
              item.displayStatus == DashboardBookingDisplayStatus.active,
            ReservationFilterTab.upcoming =>
              item.displayStatus == DashboardBookingDisplayStatus.upcoming,
            ReservationFilterTab.completed =>
              item.displayStatus == DashboardBookingDisplayStatus.completed,
            ReservationFilterTab.cancelled =>
              item.displayStatus == DashboardBookingDisplayStatus.cancelled,
          };
          if (!matchesFilter) return false;
          return matchesSearchQuery(searchQuery, <String>[
            item.driverName,
            item.driverEmail,
            item.areaName,
            item.spaceNumber,
          ]);
        })
        .toList(growable: false);

    return AdminShellScaffold(
      activeSection: AdminNavSection.reservations,
      authRepository: widget.authRepository,
      onSectionSelected: _handleNavSectionSelected,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ReservationsTableCard(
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
              hasActiveFilters:
                  _selectedFilter != ReservationFilterTab.all ||
                  searchQuery.isNotEmpty,
            ),
            if (_hasMore) ...[
              const SizedBox(height: 16),
              Center(
                child: OutlinedButton(
                  onPressed: _isLoadingMore ? null : _loadMore,
                  child: Text(
                    _isLoadingMore
                        ? 'Loading more reservations...'
                        : 'Load more reservations',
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
