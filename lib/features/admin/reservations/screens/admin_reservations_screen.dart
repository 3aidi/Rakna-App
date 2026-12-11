import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/space_repository.dart';
import '../../widgets/admin_icon_rail.dart';
import '../../widgets/booking_status_pill.dart';
import '../widgets/reservation_detail_drawer.dart';
import '../widgets/reservations_header.dart';
import '../widgets/reservations_summary_strip.dart';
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

class _AdminReservationsScreenState extends State<AdminReservationsScreen> {
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;
  bool _isLoggingOut = false;

  List<AreaModel> _areas = const <AreaModel>[];
  List<ReservationModel> _reservations = const <ReservationModel>[];
  Map<String, Map<String, String>> _spaceNumbersByArea =
      const <String, Map<String, String>>{};
  Map<String, UserModel> _driversById = const <String, UserModel>{};

  DateTime _referenceNow = DateTime.now();
  String _searchQuery = '';
  ReservationFilterTab _selectedFilter = ReservationFilterTab.all;
  ReservationsSortOrder _sortOrder = ReservationsSortOrder.newestFirst;
  String? _selectedReservationId;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
    unawaited(_loadData());
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_handleSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    final next = _searchController.text.trim().toLowerCase();
    if (next == _searchQuery) return;
    setState(() => _searchQuery = next);
  }

  User? get _currentUser {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser;
  }

  String get _adminInitials => _initialsFromName(
    _currentUser?.displayName ?? '',
    _currentUser?.email ?? '',
    fallback: 'AD',
  );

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
        _loadSpaceNumbersFor(reservations),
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

  Future<Map<String, Map<String, String>>> _loadSpaceNumbersFor(
    List<ReservationModel> reservations,
  ) async {
    final areaIds = reservations
        .map((r) => r.parkingAreaId)
        .toSet()
        .toList(growable: false);
    if (areaIds.isEmpty) return const <String, Map<String, String>>{};

    final lookup = <String, Map<String, String>>{};
    await Future.wait(
      areaIds.map((areaId) async {
        try {
          final spaces = await widget.spaceRepository.getSpacesForArea(areaId);
          lookup[areaId] = <String, String>{
            for (final space in spaces)
              if (space.id != null) space.id!: space.spaceNumber,
          };
        } catch (_) {
          // Best-effort lookup; falls back to shortened space ID.
        }
      }),
    );
    return lookup;
  }

  List<AdminReservationItem> _buildItems(DateTime nowUtc) {
    final areasById = <String, AreaModel>{
      for (final area in _areas)
        if (area.id != null) area.id!: area,
    };

    return _reservations
        .map((reservation) {
          final area = areasById[reservation.parkingAreaId];
          final areaName = area?.name ?? 'Unknown area';
          final spaceNumber =
              _spaceNumbersByArea[reservation.parkingAreaId]?[reservation
                  .spaceId] ??
              _shortId(reservation.spaceId);
          final profile = _driversById[reservation.driverId];

          final driverName = profile?.displayName ?? reservation.driverId;
          final driverEmail = profile?.email ?? 'Driver ID';
          final initials = profile != null
              ? _initialsFromName(profile.displayName, profile.email)
              : _initialsFromUid(reservation.driverId);

          return AdminReservationItem(
            reservation: reservation,
            area: area,
            areaName: areaName,
            spaceNumber: spaceNumber,
            driverName: driverName,
            driverEmail: driverEmail,
            driverInitials: initials,
            displayStatus: classifyAdminBookingStatus(reservation, nowUtc),
          );
        })
        .toList(growable: false);
  }

  String _formatAvgStay(List<AdminReservationItem> nonCancelled) {
    if (nonCancelled.isEmpty) return '—';
    final totalMinutes = nonCancelled.fold<int>(
      0,
      (sum, item) =>
          sum +
          item.reservation.endTime
              .difference(item.reservation.startTime)
              .inMinutes,
    );
    final avgMinutes = (totalMinutes / nonCancelled.length).round();
    final hours = avgMinutes ~/ 60;
    final mins = avgMinutes % 60;
    if (hours == 0) return '${mins}m';
    if (mins == 0) return '${hours}h';
    return '${hours}h ${mins}m';
  }

  String _shortId(String value) {
    final trimmed = value.trim();
    return trimmed.length <= 6 ? trimmed : trimmed.substring(0, 6);
  }

  String _initialsFromName(
    String name,
    String email, {
    String fallback = 'DR',
  }) {
    final trimmed = name.trim();
    if (trimmed.isNotEmpty && !trimmed.contains('@')) {
      final parts = trimmed
          .split(RegExp(r'\s+'))
          .where((part) => part.isNotEmpty)
          .toList(growable: false);
      if (parts.length >= 2) {
        return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
      }
      if (parts.isNotEmpty) {
        return parts.first
            .substring(0, math.min(2, parts.first.length))
            .toUpperCase();
      }
    }
    final clean = email.split('@').first.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (clean.length >= 2) return clean.substring(0, 2).toUpperCase();
    if (clean.length == 1) return clean.toUpperCase();
    return fallback;
  }

  String _initialsFromUid(String uid) {
    final clean = uid.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (clean.length >= 2) return clean.substring(0, 2).toUpperCase();
    return 'DR';
  }

  void _handleNavSectionSelected(AdminNavSection section) {
    switch (section) {
      case AdminNavSection.dashboard:
        widget.onOpenDashboard();
      case AdminNavSection.areas:
        widget.onOpenParkingAreas();
      case AdminNavSection.reservations:
        return;
      case AdminNavSection.drivers:
        _showSnackBar('Drivers section is not available yet.');
      case AdminNavSection.reports:
        _showSnackBar('Reports section is not available yet.');
      case AdminNavSection.settings:
        _showSnackBar('Settings section is not available yet.');
    }
  }

  Future<void> _handleLogOut() async {
    if (_isLoggingOut) return;
    setState(() => _isLoggingOut = true);
    try {
      await widget.authRepository.signOut();
    } on AuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      _showSnackBar(e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      _showSnackBar('Unable to log out right now. Please try again.');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final nowLocal = _referenceNow.toLocal();
    final nowUtc = _referenceNow.toUtc();
    final allItems = _buildItems(nowUtc);

    var activeCount = 0;
    var upcomingCount = 0;
    var completedCount = 0;
    var revenueTodayMinorUnits = 0;
    final nonCancelled = <AdminReservationItem>[];

    for (final item in allItems) {
      switch (item.displayStatus) {
        case DashboardBookingDisplayStatus.active:
          activeCount++;
        case DashboardBookingDisplayStatus.upcoming:
          upcomingCount++;
        case DashboardBookingDisplayStatus.completed:
          completedCount++;
        case DashboardBookingDisplayStatus.cancelled:
          break;
      }

      if (item.reservation.status != ReservationStatus.cancelled) {
        nonCancelled.add(item);
        final startLocal = item.reservation.startTime.toLocal();
        if (startLocal.year == nowLocal.year &&
            startLocal.month == nowLocal.month &&
            startLocal.day == nowLocal.day) {
          revenueTodayMinorUnits += item.reservation.totalPriceMinorUnits;
        }
      }
    }

    var filtered = allItems.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        ReservationFilterTab.all => true,
        ReservationFilterTab.active =>
          item.displayStatus == DashboardBookingDisplayStatus.active,
        ReservationFilterTab.upcoming =>
          item.displayStatus == DashboardBookingDisplayStatus.upcoming,
        ReservationFilterTab.completed =>
          item.displayStatus == DashboardBookingDisplayStatus.completed,
      };
      if (!matchesFilter) return false;
      if (_searchQuery.isEmpty) return true;
      return item.driverName.toLowerCase().contains(_searchQuery) ||
          item.driverEmail.toLowerCase().contains(_searchQuery) ||
          item.areaName.toLowerCase().contains(_searchQuery);
    }).toList();

    if (_sortOrder == ReservationsSortOrder.oldestFirst) {
      filtered = filtered.reversed.toList(growable: false);
    }

    AdminReservationItem? selectedItem;
    if (_selectedReservationId != null) {
      for (final item in allItems) {
        if (item.reservation.id == _selectedReservationId) {
          selectedItem = item;
          break;
        }
      }
    }

    final otherDriverBookings = selectedItem == null
        ? const <AdminReservationItem>[]
        : allItems
              .where(
                (other) =>
                    other.reservation.driverId ==
                        selectedItem!.reservation.driverId &&
                    other.reservation.id != selectedItem.reservation.id,
              )
              .take(5)
              .toList(growable: false);

    final activeAreasCount = _areas
        .where((area) => area.status == ParkingAreaStatus.active)
        .length;

    return Scaffold(
      backgroundColor: AppColors.dashboardBackground,
      body: Stack(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AdminIconRail(
                activeSection: AdminNavSection.reservations,
                adminInitials: _adminInitials,
                isLoggingOut: _isLoggingOut,
                onSectionSelected: _handleNavSectionSelected,
                onLogOut: _handleLogOut,
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ReservationsHeader(
                        reservationsCount: allItems.length,
                        areasCount: activeAreasCount > 0
                            ? activeAreasCount
                            : _areas.length,
                        searchController: _searchController,
                        hasSearchQuery: _searchQuery.isNotEmpty,
                        isLoading: _isLoading,
                        onRefreshPressed: _loadData,
                        onExportPressed: () =>
                            _showSnackBar('Export is not implemented yet.'),
                      ),
                      const SizedBox(height: 20),
                      ReservationsSummaryStrip(
                        activeCount: activeCount,
                        upcomingCount: upcomingCount,
                        completedCount: completedCount,
                        revenueTodayMinorUnits: revenueTodayMinorUnits,
                        avgStayLabel: _formatAvgStay(nonCancelled),
                        sortOrder: _sortOrder,
                        onSortOrderChanged: (order) =>
                            setState(() => _sortOrder = order),
                      ),
                      const SizedBox(height: 20),
                      ReservationsTableCard(
                        isLoading: _isLoading,
                        errorMessage: _errorMessage,
                        onRetry: _loadData,
                        selectedFilter: _selectedFilter,
                        onFilterChanged: (tab) =>
                            setState(() => _selectedFilter = tab),
                        allCount: allItems.length,
                        activeCount: activeCount,
                        upcomingCount: upcomingCount,
                        completedCount: completedCount,
                        items: filtered,
                        selectedReservationId: _selectedReservationId,
                        hasActiveFilters:
                            _selectedFilter != ReservationFilterTab.all ||
                            _searchQuery.isNotEmpty,
                        onRowSelected: (item) => setState(
                          () => _selectedReservationId = item.reservation.id,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (selectedItem != null)
            ReservationDetailDrawer(
              item: selectedItem,
              otherDriverBookings: otherDriverBookings,
              onClose: () => setState(() => _selectedReservationId = null),
            ),
        ],
      ),
    );
  }
}
