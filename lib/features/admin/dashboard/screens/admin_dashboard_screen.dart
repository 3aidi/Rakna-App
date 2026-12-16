// The admin "Overview" dashboard: today's revenue and bookings, parking
// area occupancy, quick actions, and the most recent bookings.
//
// This screen is the data owner: it loads areas and reservations from the
// repositories, computes every aggregate, and passes plain values down to
// the presentational cards in `dashboard/widgets/`.
import 'dart:async';
import 'dart:math' as math;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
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

/// Landing screen after admin login; repositories and navigation callbacks
/// are injected by the admin router, so this screen owns no routing itself.
///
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

/// Holds the loaded areas/reservations plus per-section loading and error
/// state, so one failed query degrades only its own card, not the page.
class _AdminDashboardScreenState extends State<AdminDashboardScreen>
    with AdminSearchQuery {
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

  // Raw data exactly as loaded; all numbers on screen are derived from
  // these lists in build(), never stored separately.
  List<AreaModel> _areas = const <AreaModel>[];
  List<ReservationModel> _weekReservations = const <ReservationModel>[];
  List<ReservationModel> _lastWeekReservations = const <ReservationModel>[];
  List<ReservationModel> _recentReservations = const <ReservationModel>[];
  Map<String, Map<String, String>> _spaceNumbersByArea =
      const <String, Map<String, String>>{};
  Map<String, UserModel> _driversById = const <String, UserModel>{};

  /// The instant every "today"/Active calculation is relative to. It is
  /// refreshed on each load so a long-open tab does not mix two days.
  DateTime _referenceNow = DateTime.now();

  @override
  void initState() {
    super.initState();
    unawaited(_loadAll());
  }

  /// Reloads areas and reservations together; used on open and after a
  /// new area is created from the header button.
  Future<void> _loadAll() async {
    _referenceNow = DateTime.now();
    await Future.wait<void>([_loadAreas(), _loadReservations()]);
  }

  /// Loads all parking areas for the occupancy card and quick actions.
  /// Errors land in [_areasError] and surface as a retry card, not a crash.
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

  /// Loads the three reservation sets the aggregates need, in parallel:
  /// this Saturday-to-Friday week, last week (for comparisons), and the
  /// 6 newest bookings overall for the recent-bookings table.
  ///
  /// Week ranges filter on the reservation start time; the recent list is
  /// ordered by creation time, so a just-made future booking shows first.
  /// Space numbers and driver profiles are then fetched for those 6 rows.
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

  /// Start of the Saturday-to-Friday week containing [day] (Egyptian work
  /// week), at local midnight. All weekly revenue buckets hang off this.
  DateTime _startOfSatWeek(DateTime day) {
    final daysSinceSat = (day.weekday + 1) % 7;
    return DateTime(day.year, day.month, day.day - daysSinceSat);
  }

  /// Local-calendar day comparison: revenue and "today" follow the admin's
  /// timezone, even though Firestore timestamps are stored in UTC.
  bool _isSameLocalDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Percent change versus the previous period for the KPI pills.
  ///
  /// Growth from zero has no meaningful percent, so it reports `isNew`
  /// (rendered as a "New" badge); zero versus zero reports neither, and
  /// the card hides the pill entirely.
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

  /// The one-hour window today with the most booking starts, e.g.
  /// "14:00 – 15:00", or null when nothing is booked today.
  ///
  /// Counts start hours only (not overlap), in local time; ties resolve
  /// to the earliest hour so the result is stable between rebuilds.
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

  /// The 3 busiest active areas right now, for the occupancy card.
  ///
  /// "Used" counts distinct spaces holding a currently Active booking
  /// (a set per area, so repeat bookings on one space count once), and
  /// ranking is by occupancy ratio first, so a small full area outranks
  /// a large mostly-empty one. Ties fall back to used, total, then name.
  List<AreaOccupancySummary> _computeTopAreas(
    List<AreaModel> activeAreas,
    DateTime nowUtc,
  ) {
    final activeSpaceIdsByArea = <String, Set<String>>{};
    // Bucket this week by the booking's local start day. Cancelled
    // bookings earn nothing and count nowhere, so they are skipped in
    // every aggregate below. Amounts stay in minor units (piastres)
    // until a card formats them, avoiding floating-point money math.
    for (final r in _weekReservations) {
      if (classifyBookingStatus(r, nowUtc) ==
          BookingDisplayStatus.active) {
        (activeSpaceIdsByArea[r.parkingAreaId] ??= <String>{}).add(r.spaceId);
      }
    }

    final summaries = activeAreas
        .map((area) {
          final areaId = area.id;
          final activeUsed = areaId == null
              ? 0
              : (activeSpaceIdsByArea[areaId]?.length ?? 0);
          // Clamp for display: stale totalSpaces must never render >100%.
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

  /// Opens the create-area dialog stamped with the signed-in admin as
  /// owner, then reloads everything so counts include the new area.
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

  /// Rail taps: Overview is already here, the rest delegate to the router
  /// callbacks injected into the widget.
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

  /// Derives every number on the page from the loaded lists, then lays
  /// out header, KPI cards, occupancy/quick actions, and recent bookings.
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

    // Only active areas count toward capacity and occupancy; inactive
    // areas stay visible on the Areas screen but not in these totals.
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

    // Same bucketing for last week; yesterday can fall in either list
    // (e.g. on Saturday), which is why both loops feed yesterday's count.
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

    // Today's split by display status: Active is running right now,
    // Upcoming starts later today, Completed already ended. Revenue is
    // the sum of today's non-cancelled booking totals.
    var activeCount = 0;
    var completedCount = 0;
    var upcomingCount = 0;
    var todayRevenueMinorUnits = 0;
    for (final r in todayNonCancelled) {
      todayRevenueMinorUnits += r.totalPriceMinorUnits;
      switch (classifyBookingStatus(r, nowUtc)) {
        case BookingDisplayStatus.active:
          activeCount++;
        case BookingDisplayStatus.completed:
          completedCount++;
        case BookingDisplayStatus.upcoming:
          upcomingCount++;
        case BookingDisplayStatus.cancelled:
          break;
      }
    }

    final thisWeekRevenueMinorUnits = dailyRevenue.fold<int>(0, (s, v) => s + v);
    final lastWeekRevenueMinorUnits =
        lastWeekDailyRevenue.fold<int>(0, (s, v) => s + v);
    final revenueDelta = _computeDelta(
      thisWeekRevenueMinorUnits,
      lastWeekRevenueMinorUnits,
    );
    final bookingsDelta = _computeDelta(
      todayNonCancelled.length,
      yesterdayNonCancelled.length,
    );

    final todayIndex = todayStart.difference(weekStart).inDays;
    // One bar/point per day, Saturday first, with today flagged so the
    // chart can stop the "this week" line at today instead of zeroing
    // the days that have not happened yet.
    final weeklyBars = List<DailyRevenueBar>.generate(
      7,
      (i) => DailyRevenueBar(
        label: _weekDayLabels[i],
        revenueMinorUnits: dailyRevenue[i],
        isToday: i == todayIndex,
      ),
      growable: false,
    );

    // Recent rows are enriched once, then filtered by the header search
    // (which, unlike the Reservations screen, also matches status names).
    final allRecentRows = AdminReservationHelpers.buildItems(
      reservations: _recentReservations,
      areasById: areasById,
      spaceNumbersByArea: _spaceNumbersByArea,
      driversById: _driversById,
      nowUtc: nowUtc,
      currentUser: FirebaseAuth.instance.currentUser,
    );
    final recentRows = allRecentRows
        .where((row) => row.matchesSearch(searchQuery, includeStatus: true))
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
