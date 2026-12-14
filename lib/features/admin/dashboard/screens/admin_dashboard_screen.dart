import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/search_filter.dart';
import '../../../../core/widgets/app_search_field.dart';
import '../../../../core/widgets/app_toast.dart';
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
import '../../widgets/admin_shell_scaffold.dart';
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
    required this.onOpenReservations,
  });

  final AuthRepository authRepository;
  final AdminAreaRepository adminAreaRepository;
  final SpaceRepository spaceRepository;
  final ReservationRepository reservationRepository;
  final VoidCallback onOpenParkingAreas;
  final VoidCallback onOpenReservations;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with SearchQueryState {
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

  // Aggregate-query totals (B9). Null when the aggregate query is unavailable
  // (e.g. composite index not created yet) — build() then falls back to the
  // client-side totals computed from the downloaded reservations, so the
  // displayed numbers are identical either way.
  ({int count, int revenueMinorUnits})? _weekTotals;
  ({int count, int revenueMinorUnits})? _lastWeekTotals;
  ({int count, int revenueMinorUnits})? _todayTotals;
  ({int count, int revenueMinorUnits})? _yesterdayTotals;

  @override
  void initState() {
    super.initState();
    initSearch();
    unawaited(_loadAll());
  }

  @override
  void dispose() {
    disposeSearch();
    super.dispose();
  }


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
        widget.reservationRepository.getReservations(limit: 6),
      ]);
      if (!mounted) return;

      final weekList = results[0];
      final lastWeekList = results[1];
      final recentList = results[2];

      // Headline totals via aggregate queries; best-effort with fallback.
      final yesterdayStart = DateTime(
        todayStart.year,
        todayStart.month,
        todayStart.day - 1,
      );
      final totals = await Future.wait<
        ({int count, int revenueMinorUnits})?
      >([
        _tryTotals(weekStart, weekEnd),
        _tryTotals(lastWeekStart, weekStart),
        _tryTotals(todayStart, DateTime(todayStart.year, todayStart.month, todayStart.day + 1)),
        _tryTotals(yesterdayStart, todayStart),
      ]);
      if (!mounted) return;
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
        _weekTotals = totals[0];
        _lastWeekTotals = totals[1];
        _todayTotals = totals[2];
        _yesterdayTotals = totals[3];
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

  Future<({int count, int revenueMinorUnits})?> _tryTotals(
    DateTime startLocal,
    DateTime endLocal,
  ) async {
    try {
      return await widget.reservationRepository.getNonCancelledTotalsInRange(
        startUtc: startLocal.toUtc(),
        endUtc: endLocal.toUtc(),
      );
    } catch (_) {
      // Aggregate unavailable (missing composite index etc.) — client-side
      // totals from the downloaded reservations are used instead.
      return null;
    }
  }

  DateTime _startOfSatWeek(DateTime day) {
    final daysSinceSat = (day.weekday + 1) % 7;
    return DateTime(day.year, day.month, day.day - daysSinceSat);
  }

  bool _isSameLocalDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  ({int? percent, bool isNew}) _computeDelta(int current, int previous) {
    if (current == 0 && previous == 0) {
      return (percent: null, isNew: false);
    }
    if (previous == 0 && current > 0) {
      return (percent: null, isNew: true);
    }
    return (
      percent: (((current - previous) / previous) * 100).round(),
      isNew: false,
    );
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
    final endLabel = '${((bestHour + 1) % 24).toString().padLeft(2, '0')}:00';
    return '$startLabel – $endLabel';
  }

  List<AreaOccupancySummary> _computeTopAreas(
    List<AreaModel> activeAreas,
    DateTime nowUtc,
  ) {
    final activeSpaceIdsByArea = <String, Set<String>>{};
    for (final r in _weekReservations) {
      if (classifyAdminBookingStatus(r, nowUtc) ==
          DashboardBookingDisplayStatus.active) {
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

  Future<void> _handleAddArea() async {
    final ownerUid = FirebaseAuth.instance.currentUser?.uid;
    if (ownerUid == null || ownerUid.trim().isEmpty) {
      showToast(
        context,
        'Please sign in again to add a parking area.',
        ToastType.error,
      );
      return;
    }

    final saved = await AreaFormDialog.showCreate(
      context,
      adminAreaRepository: widget.adminAreaRepository,
      ownerAdminId: ownerUid,
    );

    if (saved == true && mounted) {
      showToast(context, 'Parking area created.', ToastType.success);
      await _loadAll();
    }
  }

  void _handleNavSectionSelected(AdminNavSection section) {
    switch (section) {
      case AdminNavSection.dashboard:
        return;
      case AdminNavSection.areas:
        widget.onOpenParkingAreas();
      case AdminNavSection.reservations:
        widget.onOpenReservations();
    }
  }

  @override
  Widget build(BuildContext context) {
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

      final dayDiff = localStart.difference(weekStart).inDays;
      if (!localStart.isBefore(weekStart) && dayDiff < 7) {
        dailyRevenue[dayDiff] += r.totalPriceMinorUnits;
      }
    }

    for (final r in _lastWeekReservations) {
      if (r.status == ReservationStatus.cancelled) continue;
      final localStart = r.startTime.toLocal();

      if (_isSameLocalDay(localStart, yesterdayStart)) {
        yesterdayNonCancelled.add(r);
      }

      final dayDiff = localStart.difference(lastWeekStart).inDays;
      if (!localStart.isBefore(lastWeekStart) && dayDiff < 7) {
        lastWeekDailyRevenue[dayDiff] += r.totalPriceMinorUnits;
      }
    }

    var activeCount = 0;
    var completedCount = 0;
    var upcomingCount = 0;
    var todayRevenueMinorUnits = 0;
    for (final r in todayNonCancelled) {
      todayRevenueMinorUnits += r.totalPriceMinorUnits;
      switch (classifyAdminBookingStatus(r, nowUtc)) {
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

    final thisWeekRevenueMinorUnits =
        _weekTotals?.revenueMinorUnits ??
        dailyRevenue.fold<int>(0, (s, v) => s + v);
    final lastWeekRevenueMinorUnits =
        _lastWeekTotals?.revenueMinorUnits ??
        lastWeekDailyRevenue.fold<int>(0, (s, v) => s + v);
    final revenueDelta = _computeDelta(
      thisWeekRevenueMinorUnits,
      lastWeekRevenueMinorUnits,
    );
    final bookingsDelta = _computeDelta(
      _todayTotals?.count ?? todayNonCancelled.length,
      _yesterdayTotals?.count ?? yesterdayNonCancelled.length,
    );

    final todayIndex = todayStart.difference(weekStart).inDays;
    final weeklyBars = List<DailyRevenueBar>.generate(
      7,
      (i) => DailyRevenueBar(
        label: _weekDayLabels[i],
        revenueMinorUnits: dailyRevenue[i],
        isToday: i == todayIndex,
      ),
      growable: false,
    );

    final allRecentRows = AdminReservationHelpers.buildItems(
      reservations: _recentReservations,
      areasById: areasById,
      spaceNumbersByArea: _spaceNumbersByArea,
      driversById: _driversById,
      nowUtc: nowUtc,
      currentUser: FirebaseAuth.instance.currentUser,
    );
    final recentRows = allRecentRows
        .where(
          (row) => matchesSearchQuery(searchQuery, <String>[
            row.driverName,
            row.driverEmail,
            row.areaName,
            row.spaceNumber,
            row.displayStatus.name,
          ]),
        )
        .toList(growable: false);

    final email = FirebaseAuth.instance.currentUser?.email?.trim() ?? '';
    final dateText = _headerDateFormat.format(nowLocal);
    final subtitleText = email.isNotEmpty ? '$email · $dateText' : dateText;

    return AdminShellScaffold(
      activeSection: AdminNavSection.dashboard,
      authRepository: widget.authRepository,
      onSectionSelected: _handleNavSectionSelected,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OverviewHeader(
              subtitleText: subtitleText,
              searchController: searchController,
              hasSearchQuery: searchQuery.isNotEmpty,
              onNewAreaPressed: _handleAddArea,
            ),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 2,
                    child: TodayRevenueCard(
                    isLoading: _isLoadingReservations,
                    errorMessage: _reservationsError,
                    onRetry: _loadReservations,
                    todayRevenueMinorUnits: todayRevenueMinorUnits,
                    todayBookingsCount: todayNonCancelled.length,
                    deltaPercent: revenueDelta.percent,
                    isNewDelta: revenueDelta.isNew,
                    weeklyBars: weeklyBars,
                    lastWeekValues: lastWeekDailyRevenue,
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  flex: 1,
                  child: TodayBookingsCard(
                    isLoading: _isLoadingReservations,
                    errorMessage: _reservationsError,
                    onRetry: _loadReservations,
                    totalCount: todayNonCancelled.length,
                    activeCount: activeCount,
                    completedCount: completedCount,
                    upcomingCount: upcomingCount,
                    deltaPercent: bookingsDelta.percent,
                    isNewDelta: bookingsDelta.isNew,
                    peakHourRange: _computePeakHourRange(todayNonCancelled),
                  ),
                ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: 1,
                    child: ParkingAreasCard(
                      isLoading: _isLoadingAreas,
                      errorMessage: _areasError,
                      onRetry: _loadAreas,
                      activeAreasCount: activeAreas.length,
                      totalSpaces: totalSpaces,
                      topAreas: _computeTopAreas(activeAreas, nowUtc),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    flex: 2,
                    child: QuickActionsCard(
                      activeAreasCount: activeAreas.length,
                      totalSpaces: totalSpaces,
                      todayBookingsCount: todayNonCancelled.length,
                      onOpenParkingAreas: widget.onOpenParkingAreas,
                      onOpenReservations: widget.onOpenReservations,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            RecentBookingsCard(
              isLoading: _isLoadingReservations,
              errorMessage: _reservationsError,
              onRetry: _loadReservations,
              rows: recentRows,
              isFiltered: searchQuery.isNotEmpty,
              onViewAll: widget.onOpenReservations,
            ),
          ],
        ),
      ),
    );
  }
}
