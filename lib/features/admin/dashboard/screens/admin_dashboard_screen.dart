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

  String get _adminInitials => _initialsFromName(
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
    final weekEnd = weekStart.add(const Duration(days: 7));
    final lastWeekStart = weekStart.subtract(const Duration(days: 7));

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
        _loadSpaceNumbersFor(recentList),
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

  Future<Map<String, Map<String, String>>> _loadSpaceNumbersFor(
    List<ReservationModel> reservations,
  ) async {
    final uniqueAreaIds = reservations
        .map((r) => r.parkingAreaId)
        .toSet()
        .toList(growable: false);
    if (uniqueAreaIds.isEmpty) {
      return const <String, Map<String, String>>{};
    }

    final lookup = <String, Map<String, String>>{};
    await Future.wait(
      uniqueAreaIds.map((areaId) async {
        try {
          final spaces = await widget.spaceRepository.getSpacesForArea(areaId);
          lookup[areaId] = <String, String>{
            for (final space in spaces)
              if (space.id != null) space.id!: space.spaceNumber,
          };
        } catch (_) {
          // Best-effort lookup; falls back to shortened space ID in the table.
        }
      }),
    );
    return lookup;
  }

  /// Returns the Saturday 00:00 local start of the Sat–Fri week containing [day].
  DateTime _startOfSatWeek(DateTime day) {
    final daysSinceSat = (day.weekday + 1) % 7;
    return DateTime(day.year, day.month, day.day - daysSinceSat);
  }

  bool _isSameLocalDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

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
              _shortId(reservation.spaceId);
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
            initials = _initialsFromName(profile.displayName, profile.email);
          } else if (isCurrentUser) {
            driverName = (currentUser?.displayName?.trim().isNotEmpty ?? false)
                ? currentUser!.displayName!.trim()
                : 'Admin';
            driverSubtitle = currentUser?.email ?? reservation.driverId;
            initials = _adminInitials;
          } else {
            driverName = 'Driver ${_shortId(reservation.driverId)}';
            driverSubtitle = reservation.driverId;
            initials = _initialsFromUid(reservation.driverId);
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

  String _shortId(String value) {
    final trimmed = value.trim();
    if (trimmed.length <= 6) return trimmed;
    return trimmed.substring(0, 6);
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

  Future<void> _handleAddArea() async {
    final ownerUid = _adminUid;
    if (ownerUid == null || ownerUid.trim().isEmpty) {
      _showSnackBar('Please sign in again to add a parking area.');
      return;
    }

    AreaModel? createdArea;
    final saved = await AreaFormDialog.show(
      context,
      onSubmit: (values) async {
        createdArea ??= await widget.adminAreaRepository.createArea(
          name: values.name,
          address: values.address,
          latitude: values.latitude,
          longitude: values.longitude,
          hourlyRateEgp: values.hourlyRateEgp,
          ownerAdminId: ownerUid,
        );
        final areaId = createdArea!.id;
        final spaceCount = values.numberOfSpaces ?? 0;
        if (areaId != null && spaceCount > 0) {
          final spaceNumbers = List<String>.generate(
            spaceCount,
            (index) => 'A${(index + 1).toString().padLeft(2, '0')}',
            growable: false,
          );
          await widget.spaceRepository.createSpacesBatch(
            areaId: areaId,
            spaceNumbers: spaceNumbers,
          );
        }
      },
    );

    if (saved == true && mounted) {
      _showSnackBar('Parking area created.');
      await _loadAll();
    } else if (createdArea != null && mounted) {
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
    final todayStart = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    final yesterdayStart = todayStart.subtract(const Duration(days: 1));
    final weekStart = _startOfSatWeek(todayStart);
    final lastWeekStart = weekStart.subtract(const Duration(days: 7));

    // Areas metrics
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

    // This week & last week non-cancelled reservations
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

      final dayDiff = DateTime(
        localStart.year,
        localStart.month,
        localStart.day,
      ).difference(weekStart).inDays;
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

      final dayDiff = DateTime(
        localStart.year,
        localStart.month,
        localStart.day,
      ).difference(lastWeekStart).inDays;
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

    final revenueDelta = _computeDelta(
      thisWeekRevenueMinorUnits,
      lastWeekRevenueMinorUnits,
    );
    final bookingsDelta = _computeDelta(
      todayNonCancelled.length,
      yesterdayNonCancelled.length,
    );
    final peakHourRange = _computePeakHourRange(todayNonCancelled);
    final topAreas = _computeTopAreas(activeAreas, nowUtc);
    final recentRows = _buildRecentRows(areasById, nowUtc);

    final email = _adminEmail?.trim() ?? '';
    final dateText = _headerDateFormat.format(nowLocal);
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
                          peakHourRange: peakHourRange,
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
                          activeAreasCount: activeAreas.length,
                          totalSpaces: totalSpaces,
                          topAreas: topAreas,
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        flex: 2,
                        child: QuickActionsCard(
                          activeAreasCount: activeAreas.length,
                          totalSpaces: totalSpaces,
                          todayBookingsCount: todayNonCancelled.length,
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
