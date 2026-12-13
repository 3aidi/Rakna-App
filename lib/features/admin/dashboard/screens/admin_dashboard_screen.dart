import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/models/user_model.dart';
import '../../../../data/repositories/admin_area_repository.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../data/repositories/reservation_repository.dart';
import '../../../../data/repositories/space_repository.dart';
import '../../admin_reservation_helpers.dart';
import '../../parking/widgets/area_form_dialog.dart';
import '../../widgets/admin_icon_rail.dart';
import '../../widgets/booking_status_pill.dart';
import '../widgets/overview_header.dart';
import '../widgets/parking_areas_card.dart';
import '../widgets/quick_actions_card.dart';
import '../widgets/recent_bookings_card.dart';
import '../widgets/today_bookings_card.dart';
import '../widgets/today_revenue_card.dart';

/// Protected home screen ("Overview") for the Rakna Admin Web Dashboard.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.authRepository,
    required this.adminAreaRepository,
    required this.spaceRepository,
    required this.reservationRepository,
    required this.onOpenParkingAreas,
    this.onOpenReservations,
  });

  final AuthRepository authRepository;
  final AdminAreaRepository adminAreaRepository;
  final SpaceRepository spaceRepository;
  final ReservationRepository reservationRepository;
  final Future<void> Function() onOpenParkingAreas;
  final VoidCallback? onOpenReservations;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  static final DateFormat _headerDateFormat = DateFormat(
    'EEEE, d MMMM yyyy',
    'en_US',
  );
  static const List<String> _weekDayLabels = <String>[
    'Sat',
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
  ];

  final TextEditingController _searchController = TextEditingController();

  bool _isLoadingAreas = true;
  bool _isLoadingReservations = true;
  String? _areasError;
  String? _reservationsError;

  List<AreaModel> _areas = const <AreaModel>[];
  List<ReservationModel> _weekReservations = const <ReservationModel>[];
  List<ReservationModel> _lastWeekReservations = const <ReservationModel>[];
  List<ReservationModel> _recentReservations = const <ReservationModel>[];
  Map<String, Map<String, String>> _spaceNumbersByArea =
      const <String, Map<String, String>>{};
  Map<String, UserModel> _driversById = const <String, UserModel>{};

  DateTime _referenceNow = DateTime.now();
  String _searchQuery = '';
  bool _isLoggingOut = false;
  _DashboardMetrics? _cachedMetrics;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
    unawaited(_loadAll());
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

  String? get _adminEmail => _currentUser?.email;
  String? get _adminUid => _currentUser?.uid;

  String get _adminInitials => AdminReservationHelpers.initialsFromName(
    _currentUser?.displayName ?? '',
    _adminEmail ?? '',
    fallback: 'AD',
  );

  Future<void> _loadAll() async {
    _referenceNow = DateTime.now();
    await Future.wait<void>([_loadAreas(), _loadReservations()]);
  }

  Future<void> _loadAreas() async {
    setState(() {
      _isLoadingAreas = true;
      _areasError = null;
    });

    try {
      final fetched = await widget.adminAreaRepository.getAllAreas();
      if (!mounted) return;
      setState(() {
        _areas = fetched;
        _isLoadingAreas = false;
      });
    } on AreaRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _areasError = e.message;
        _isLoadingAreas = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _areasError = AppStrings.loadParkingAreasFailed;
        _isLoadingAreas = false;
      });
    }
  }

  Future<void> _loadReservations() async {
    setState(() {
      _isLoadingReservations = true;
      _reservationsError = null;
    });

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final weekStart = _startOfSatWeek(todayStart);
    final weekEnd = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day + 7,
    );
    final lastWeekStart = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day - 7,
    );

    try {
      final results = await Future.wait<List<ReservationModel>>([
        widget.reservationRepository.getReservationsInRange(
          startUtc: weekStart.toUtc(),
          endUtc: weekEnd.toUtc(),
        ),
        widget.reservationRepository.getReservationsInRange(
          startUtc: lastWeekStart.toUtc(),
          endUtc: weekStart.toUtc(),
        ),
        widget.reservationRepository.getRecentReservations(limit: 6),
      ]);
      if (!mounted) return;

      final weekList = results[0];
      final lastWeekList = results[1];
      final recentList = results[2];
      final lookups = await Future.wait<Object>([
        AdminReservationHelpers.loadSpaceNumbersFor(
          recentList,
          spaceRepository: widget.spaceRepository,
        ),
        widget.authRepository.getUserProfilesByIds(
          recentList.map((r) => r.driverId),
        ),
      ]);
      if (!mounted) return;

      setState(() {
        _referenceNow = now;
        _weekReservations = weekList;
        _lastWeekReservations = lastWeekList;
        _recentReservations = recentList;
        _spaceNumbersByArea = lookups[0] as Map<String, Map<String, String>>;
        _driversById = lookups[1] as Map<String, UserModel>;
        _isLoadingReservations = false;
      });
    } on ReservationRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _reservationsError = e.message;
        _isLoadingReservations = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _reservationsError = 'Could not load reservations right now.';
        _isLoadingReservations = false;
      });
    }
  }

  /// Returns the Saturday 00:00 local start of the Sat–Fri week containing [day].
  DateTime _startOfSatWeek(DateTime day) {
    final daysSinceSat = (day.weekday + 1) % 7;
    return DateTime(day.year, day.month, day.day - daysSinceSat);
  }

  bool _isSameLocalDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  int _calendarDaysBetween(DateTime from, DateTime to) {
    final fromUtcDate = DateTime.utc(from.year, from.month, from.day);
    final toUtcDate = DateTime.utc(to.year, to.month, to.day);
    return toUtcDate.difference(fromUtcDate).inDays;
  }

  DashboardBookingDisplayStatus _classifyBooking(
    ReservationModel reservation,
    DateTime nowUtc,
  ) => classifyAdminBookingStatus(reservation, nowUtc);

  ({int? percent, bool isNew}) _computeDelta(int current, int previous) {
    if (current == 0 && previous == 0) {
      return (percent: null, isNew: false);
    }
    if (previous == 0 && current > 0) {
      return (percent: null, isNew: true);
    }
    final pct = (((current - previous) / previous) * 100).round();
    return (percent: pct, isNew: false);
  }

  String? _computePeakHourRange(List<ReservationModel> todayNonCancelled) {
    if (todayNonCancelled.isEmpty) return null;
    final hourCounts = <int, int>{};
    for (final r in todayNonCancelled) {
      final hour = r.startTime.toLocal().hour;
      hourCounts[hour] = (hourCounts[hour] ?? 0) + 1;
    }
    var bestHour = 0;
    var bestCount = -1;
    for (final entry in hourCounts.entries) {
      if (entry.value > bestCount ||
          (entry.value == bestCount && entry.key < bestHour)) {
        bestHour = entry.key;
        bestCount = entry.value;
      }
    }
    final startLabel = '${bestHour.toString().padLeft(2, '0')}:00';
    final endHour = (bestHour + 1) % 24;
    final endLabel = '${endHour.toString().padLeft(2, '0')}:00';
    return '$startLabel – $endLabel';
  }

  List<AreaOccupancySummary> _computeTopAreas(
    List<AreaModel> activeAreas,
    DateTime nowUtc,
  ) {
    final activeSpaceIdsByArea = <String, Set<String>>{};
    for (final r in _weekReservations) {
      if (_classifyBooking(r, nowUtc) == DashboardBookingDisplayStatus.active) {
        (activeSpaceIdsByArea[r.parkingAreaId] ??= <String>{}).add(r.spaceId);
      }
    }

    final summaries = activeAreas
        .map((area) {
          final areaId = area.id;
          final activeUsed = areaId == null
              ? 0
              : (activeSpaceIdsByArea[areaId]?.length ?? 0);
          final clampedUsed = area.totalSpaces > 0
              ? math.min(activeUsed, area.totalSpaces)
              : activeUsed;
          return AreaOccupancySummary(
            area: area,
            usedSpaces: clampedUsed,
            totalSpaces: area.totalSpaces,
          );
        })
        .toList(growable: false);

    summaries.sort((a, b) {
      final ratioA = a.totalSpaces > 0 ? a.usedSpaces / a.totalSpaces : 0.0;
      final ratioB = b.totalSpaces > 0 ? b.usedSpaces / b.totalSpaces : 0.0;
      final byRatio = ratioB.compareTo(ratioA);
      if (byRatio != 0) return byRatio;
      final byUsed = b.usedSpaces.compareTo(a.usedSpaces);
      if (byUsed != 0) return byUsed;
      final byTotal = b.totalSpaces.compareTo(a.totalSpaces);
      if (byTotal != 0) return byTotal;
      return a.area.name.toLowerCase().compareTo(b.area.name.toLowerCase());
    });

    return summaries.take(3).toList(growable: false);
  }

  List<RecentBookingRowData> _buildRecentRows(
    Map<String, AreaModel> areasById,
    DateTime nowUtc,
  ) {
    final currentUid = _adminUid;
    final currentUser = _currentUser;

    final allRows = _recentReservations
        .map((reservation) {
          final area = areasById[reservation.parkingAreaId];
          final areaName = area?.name ?? 'Unknown area';
          final spaceNumber =
              _spaceNumbersByArea[reservation.parkingAreaId]?[reservation
                  .spaceId] ??
              AdminReservationHelpers.shortId(reservation.spaceId);
          final status = _classifyBooking(reservation, nowUtc);

          final profile = _driversById[reservation.driverId];
          final isCurrentUser =
              currentUid != null && reservation.driverId == currentUid;

          final String driverName;
          final String driverSubtitle;
          final String initials;
          if (profile != null) {
            driverName = profile.displayName;
            driverSubtitle = profile.email;
            initials = AdminReservationHelpers.initialsFromName(
              profile.displayName,
              profile.email,
            );
          } else if (isCurrentUser) {
            driverName = (currentUser?.displayName?.trim().isNotEmpty ?? false)
                ? currentUser!.displayName!.trim()
                : 'Admin';
            driverSubtitle = currentUser?.email ?? reservation.driverId;
            initials = _adminInitials;
          } else {
            driverName =
                'Driver ${AdminReservationHelpers.shortId(reservation.driverId)}';
            driverSubtitle = reservation.driverId;
            initials = AdminReservationHelpers.initialsFromUid(
              reservation.driverId,
            );
          }

          return RecentBookingRowData(
            reservation: reservation,
            driverName: driverName,
            driverSubtitle: driverSubtitle,
            driverInitials: initials,
            areaName: areaName,
            spaceNumber: spaceNumber,
            displayStatus: status,
          );
        })
        .toList(growable: false);

    if (_searchQuery.isEmpty) return allRows;
    return allRows
        .where((row) {
          return row.driverName.toLowerCase().contains(_searchQuery) ||
              row.driverSubtitle.toLowerCase().contains(_searchQuery) ||
              row.areaName.toLowerCase().contains(_searchQuery) ||
              row.spaceNumber.toLowerCase().contains(_searchQuery) ||
              row.displayStatus.name.contains(_searchQuery);
        })
        .toList(growable: false);
  }

  Future<void> _handleAddArea() async {
    final ownerUid = _adminUid;
    if (ownerUid == null || ownerUid.trim().isEmpty) {
      _showSnackBar('Please sign in again to add a parking area.');
      return;
    }

    final result = await AreaFormDialog.showCreate(
      context,
      adminAreaRepository: widget.adminAreaRepository,
      ownerAdminId: ownerUid,
    );

    if (result.saved && mounted) {
      _showSnackBar('Parking area created.');
      await _loadAll();
    } else if (result.createdArea != null && mounted) {
      await _loadAreas();
    }
  }

  Future<void> _handleOpenParkingAreas() async {
    await widget.onOpenParkingAreas();
    if (!mounted) return;
    await _loadAll();
  }

  void _handleOpenReservations() {
    final callback = widget.onOpenReservations;
    if (callback != null) {
      callback();
      return;
    }
    _showSnackBar('Reservations screen is not available yet.');
  }

  void _handleNavSectionSelected(AdminNavSection section) {
    switch (section) {
      case AdminNavSection.dashboard:
        return;
      case AdminNavSection.areas:
        unawaited(_handleOpenParkingAreas());
      case AdminNavSection.reservations:
        _handleOpenReservations();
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

  _DashboardMetrics _resolveMetrics() {
    final cached = _cachedMetrics;
    if (cached != null &&
        identical(cached.areas, _areas) &&
        identical(cached.weekReservations, _weekReservations) &&
        identical(cached.lastWeekReservations, _lastWeekReservations) &&
        cached.referenceNow == _referenceNow) {
      return cached;
    }
    final computed = _computeMetrics();
    _cachedMetrics = computed;
    return computed;
  }

  _DashboardMetrics _computeMetrics() {
    final nowLocal = _referenceNow.toLocal();
    final nowUtc = _referenceNow.toUtc();
    final todayStart = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final yesterdayStart = DateTime(
      todayStart.year,
      todayStart.month,
      todayStart.day - 1,
    );
    final weekStart = _startOfSatWeek(todayStart);
    final lastWeekStart = DateTime(
      weekStart.year,
      weekStart.month,
      weekStart.day - 7,
    );

    final activeAreas = _areas
        .where((area) => area.status == ParkingAreaStatus.active)
        .toList(growable: false);
    final totalSpaces = activeAreas.fold<int>(
      0,
      (sum, area) => sum + area.totalSpaces,
    );
    final areasById = <String, AreaModel>{
      for (final area in _areas)
        if (area.id != null) area.id!: area,
    };

    final todayNonCancelled = <ReservationModel>[];
    final yesterdayNonCancelled = <ReservationModel>[];
    final dailyRevenue = List<int>.filled(7, 0);
    final lastWeekDailyRevenue = List<int>.filled(7, 0);

    for (final r in _weekReservations) {
      if (r.status == ReservationStatus.cancelled) continue;
      final localStart = r.startTime.toLocal();

      if (_isSameLocalDay(localStart, todayStart)) {
        todayNonCancelled.add(r);
      } else if (_isSameLocalDay(localStart, yesterdayStart)) {
        yesterdayNonCancelled.add(r);
      }

      final dayDiff = _calendarDaysBetween(weekStart, localStart);
      if (dayDiff >= 0 && dayDiff < 7) {
        dailyRevenue[dayDiff] += r.totalPriceMinorUnits;
      }
    }

    for (final r in _lastWeekReservations) {
      if (r.status == ReservationStatus.cancelled) continue;
      final localStart = r.startTime.toLocal();

      if (_isSameLocalDay(localStart, yesterdayStart)) {
        yesterdayNonCancelled.add(r);
      }

      final dayDiff = _calendarDaysBetween(lastWeekStart, localStart);
      if (dayDiff >= 0 && dayDiff < 7) {
        lastWeekDailyRevenue[dayDiff] += r.totalPriceMinorUnits;
      }
    }

    var activeCount = 0;
    var completedCount = 0;
    var upcomingCount = 0;
    var todayRevenueMinorUnits = 0;
    for (final r in todayNonCancelled) {
      todayRevenueMinorUnits += r.totalPriceMinorUnits;
      switch (_classifyBooking(r, nowUtc)) {
        case DashboardBookingDisplayStatus.active:
          activeCount++;
        case DashboardBookingDisplayStatus.completed:
          completedCount++;
        case DashboardBookingDisplayStatus.upcoming:
          upcomingCount++;
        case DashboardBookingDisplayStatus.cancelled:
          break;
      }
    }

    final thisWeekRevenueMinorUnits = dailyRevenue.fold<int>(
      0,
      (sum, v) => sum + v,
    );
    final lastWeekRevenueMinorUnits = lastWeekDailyRevenue.fold<int>(
      0,
      (sum, v) => sum + v,
    );

    final todayIndex = _calendarDaysBetween(weekStart, todayStart);
    final weeklyBars = List<DailyRevenueBar>.generate(
      7,
      (i) => DailyRevenueBar(
        label: _weekDayLabels[i],
        revenueMinorUnits: dailyRevenue[i],
        isToday: i == todayIndex,
      ),
      growable: false,
    );

    return _DashboardMetrics(
      areas: _areas,
      weekReservations: _weekReservations,
      lastWeekReservations: _lastWeekReservations,
      referenceNow: _referenceNow,
      nowLocal: nowLocal,
      nowUtc: nowUtc,
      activeAreasCount: activeAreas.length,
      totalSpaces: totalSpaces,
      areasById: areasById,
      todayBookingsCount: todayNonCancelled.length,
      todayRevenueMinorUnits: todayRevenueMinorUnits,
      activeCount: activeCount,
      completedCount: completedCount,
      upcomingCount: upcomingCount,
      weeklyBars: weeklyBars,
      lastWeekDailyRevenue: lastWeekDailyRevenue,
      revenueDelta: _computeDelta(
        thisWeekRevenueMinorUnits,
        lastWeekRevenueMinorUnits,
      ),
      bookingsDelta: _computeDelta(
        todayNonCancelled.length,
        yesterdayNonCancelled.length,
      ),
      peakHourRange: _computePeakHourRange(todayNonCancelled),
      topAreas: _computeTopAreas(activeAreas, nowUtc),
    );
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _resolveMetrics();
    final recentRows = _buildRecentRows(metrics.areasById, metrics.nowUtc);

    final email = _adminEmail?.trim() ?? '';
    final dateText = _headerDateFormat.format(metrics.nowLocal);
    final subtitleText = email.isNotEmpty ? '$email · $dateText' : dateText;

    return Scaffold(
      backgroundColor: AppColors.dashboardBackground,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminIconRail(
            activeSection: AdminNavSection.dashboard,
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
                  OverviewHeader(
                    subtitleText: subtitleText,
                    searchController: _searchController,
                    hasSearchQuery: _searchQuery.isNotEmpty,
                    onNotificationsPressed: () =>
                        _showSnackBar('No new notifications.'),
                    onNewAreaPressed: _handleAddArea,
                  ),
                  const SizedBox(height: 24),
                  // Row 1: 2fr + 1fr, 20px gap
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: TodayRevenueCard(
                          isLoading: _isLoadingReservations,
                          errorMessage: _reservationsError,
                          onRetry: _loadReservations,
                          todayRevenueMinorUnits:
                              metrics.todayRevenueMinorUnits,
                          todayBookingsCount: metrics.todayBookingsCount,
                          deltaPercent: metrics.revenueDelta.percent,
                          isNewDelta: metrics.revenueDelta.isNew,
                          weeklyBars: metrics.weeklyBars,
                          lastWeekValues: metrics.lastWeekDailyRevenue,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 1,
                        child: TodayBookingsCard(
                          isLoading: _isLoadingReservations,
                          errorMessage: _reservationsError,
                          onRetry: _loadReservations,
                          totalCount: metrics.todayBookingsCount,
                          activeCount: metrics.activeCount,
                          completedCount: metrics.completedCount,
                          upcomingCount: metrics.upcomingCount,
                          deltaPercent: metrics.bookingsDelta.percent,
                          isNewDelta: metrics.bookingsDelta.isNew,
                          peakHourRange: metrics.peakHourRange,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Row 2: 1fr + 2fr, 20px gap
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 1,
                        child: ParkingAreasCard(
                          isLoading: _isLoadingAreas,
                          errorMessage: _areasError,
                          onRetry: _loadAreas,
                          activeAreasCount: metrics.activeAreasCount,
                          totalSpaces: metrics.totalSpaces,
                          topAreas: metrics.topAreas,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 2,
                        child: QuickActionsCard(
                          activeAreasCount: metrics.activeAreasCount,
                          totalSpaces: metrics.totalSpaces,
                          todayBookingsCount: metrics.todayBookingsCount,
                          onOpenParkingAreas: () =>
                              unawaited(_handleOpenParkingAreas()),
                          onOpenReservations: _handleOpenReservations,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Row 3: Full-width Recent bookings
                  RecentBookingsCard(
                    isLoading: _isLoadingReservations,
                    errorMessage: _reservationsError,
                    onRetry: _loadReservations,
                    rows: recentRows,
                    isFiltered: _searchQuery.isNotEmpty,
                    onViewAll: _handleOpenReservations,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardMetrics {
  const _DashboardMetrics({
    required this.areas,
    required this.weekReservations,
    required this.lastWeekReservations,
    required this.referenceNow,
    required this.nowLocal,
    required this.nowUtc,
    required this.activeAreasCount,
    required this.totalSpaces,
    required this.areasById,
    required this.todayBookingsCount,
    required this.todayRevenueMinorUnits,
    required this.activeCount,
    required this.completedCount,
    required this.upcomingCount,
    required this.weeklyBars,
    required this.lastWeekDailyRevenue,
    required this.revenueDelta,
    required this.bookingsDelta,
    required this.peakHourRange,
    required this.topAreas,
  });

  final List<AreaModel> areas;
  final List<ReservationModel> weekReservations;
  final List<ReservationModel> lastWeekReservations;
  final DateTime referenceNow;
  final DateTime nowLocal;
  final DateTime nowUtc;
  final int activeAreasCount;
  final int totalSpaces;
  final Map<String, AreaModel> areasById;
  final int todayBookingsCount;
  final int todayRevenueMinorUnits;
  final int activeCount;
  final int completedCount;
  final int upcomingCount;
  final List<DailyRevenueBar> weeklyBars;
  final List<int> lastWeekDailyRevenue;
  final ({int? percent, bool isNew}) revenueDelta;
  final ({int? percent, bool isNew}) bookingsDelta;
  final String? peakHourRange;
  final List<AreaOccupancySummary> topAreas;
}
