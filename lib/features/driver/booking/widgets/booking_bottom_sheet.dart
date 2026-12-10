import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/models/space_model.dart';
import '../../../../data/repositories/reservation_repository.dart';
import 'booking_confirmed_step.dart';
import 'booking_review_step.dart';
import 'booking_spaces_step.dart';
import 'booking_time_step.dart';

enum _BookingStep {
  timeSelection,
  availableSpaces,
  review,
  confirmed,
  noSpacesAvailable,
}

/// Five-state expandable bottom sheet guiding the driver from time selection
/// and numbered space selection through review and Firestore confirmation.
class BookingBottomSheet extends StatefulWidget {
  const BookingBottomSheet({
    super.key,
    required this.area,
    required this.reservationRepository,
    required this.driverId,
    this.currentTime,
  });

  final AreaModel area;
  final ReservationRepository reservationRepository;
  final String? driverId;

  /// Optional clock override for deterministic widget tests.
  final DateTime? currentTime;

  /// Opens the expandable booking sheet over the Explore map.
  ///
  /// Returns `true` when the user completes a booking and taps
  /// "View My Bookings".
  static Future<bool?> show(
    BuildContext context, {
    required AreaModel area,
    required ReservationRepository reservationRepository,
    required String? driverId,
    DateTime? currentTime,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: false,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.14),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.50,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => BookingBottomSheet(
          area: area,
          reservationRepository: reservationRepository,
          driverId: driverId,
          currentTime: currentTime,
        ),
      ),
    );
  }

  @override
  State<BookingBottomSheet> createState() => _BookingBottomSheetState();
}

class _BookingBottomSheetState extends State<BookingBottomSheet> {
  static const Duration _availabilityDebounceDuration = Duration(
    milliseconds: 300,
  );

  late final FixedExtentScrollController _hourController;
  late final FixedExtentScrollController _minuteController;

  late DateTime _todayDateOnly;
  late List<DateTime> _dateOptions;
  late DateTime _selectedDate;
  late int _selectedHour;
  late int _selectedMinute;
  int _durationHours = 1;

  _BookingStep _step = _BookingStep.timeSelection;
  Timer? _availabilityDebounce;
  int _availabilityRequestId = 0;
  bool _isCheckingAvailability = false;
  SpaceAvailabilitySnapshot? _availability;
  String? _availabilityError;
  ({String areaId, DateTime startLocal, int durationHours})?
  _lastAvailabilityQuery;
  ({String areaId, DateTime startLocal, int durationHours})?
  _inFlightAvailabilityQuery;

  SpaceModel? _selectedSpace;
  bool _isConfirming = false;
  String? _confirmError;
  ReservationModel? _confirmedReservation;

  @override
  void initState() {
    super.initState();
    final nowLocal = (widget.currentTime ?? DateTime.now()).toLocal();
    _todayDateOnly = DateTime(nowLocal.year, nowLocal.month, nowLocal.day);
    // Include 2 disabled past days + Today + 13 upcoming days.
    _dateOptions = List<DateTime>.generate(
      16,
      (index) => _todayDateOnly.add(Duration(days: index - 2)),
      growable: false,
    );

    final defaultStart = nowLocal.add(const Duration(minutes: 15));
    _selectedDate = DateTime(
      defaultStart.year,
      defaultStart.month,
      defaultStart.day,
    );
    _selectedHour = defaultStart.hour;
    _selectedMinute = defaultStart.minute;

    _hourController = FixedExtentScrollController(initialItem: _selectedHour);
    _minuteController = FixedExtentScrollController(
      initialItem: _selectedMinute,
    );

    unawaited(_refreshAvailabilityPreview());
  }

  @override
  void dispose() {
    _availabilityDebounce?.cancel();
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  DateTime _nowLocal() => (widget.currentTime ?? DateTime.now()).toLocal();

  DateTime _selectedStartLocal() => DateTime(
    _selectedDate.year,
    _selectedDate.month,
    _selectedDate.day,
    _selectedHour,
    _selectedMinute,
  );

  DateTime _selectedEndLocal() =>
      BookingUtils.calculateEndTime(_selectedStartLocal(), _durationHours);

  bool _isStartInPast() => BookingUtils.isStartTimeInPast(
    _selectedStartLocal(),
    now: _nowLocal(),
    pastTolerance: const Duration(minutes: 1),
  );

  int _estimatedTotalMinorUnits() => BookingUtils.calculateTotalPriceMinorUnits(
    hourlyRateMinorUnits: widget.area.hourlyRateMinorUnits,
    durationHours: _durationHours,
  );

  void _scheduleAvailabilityPreview() {
    _availabilityDebounce?.cancel();
    _availabilityDebounce = Timer(_availabilityDebounceDuration, () {
      if (!mounted) return;
      unawaited(_refreshAvailabilityPreview());
    });
  }

  Future<SpaceAvailabilitySnapshot?> _refreshAvailabilityPreview({
    bool force = false,
  }) async {
    _availabilityDebounce?.cancel();

    final areaId = widget.area.id;
    if (areaId == null || areaId.trim().isEmpty) {
      _lastAvailabilityQuery = null;
      _inFlightAvailabilityQuery = null;
      if (mounted) {
        setState(() {
          _availabilityError = 'Parking area identifier is missing.';
          _isCheckingAvailability = false;
        });
      }
      return null;
    }

    if (_isStartInPast()) {
      _lastAvailabilityQuery = null;
      _inFlightAvailabilityQuery = null;
      if (mounted) {
        setState(() {
          _availability = null;
          _availabilityError = 'Start time cannot be in the past.';
          _isCheckingAvailability = false;
        });
      }
      return null;
    }

    final startLocal = _selectedStartLocal();
    final query = (
      areaId: areaId,
      startLocal: startLocal,
      durationHours: _durationHours,
    );

    if (!force) {
      if (_availability != null &&
          _availabilityError == null &&
          _lastAvailabilityQuery == query) {
        return _availability;
      }
      if (_isCheckingAvailability && _inFlightAvailabilityQuery == query) {
        return null;
      }
    }

    final reqId = ++_availabilityRequestId;
    _inFlightAvailabilityQuery = query;
    if (mounted) {
      setState(() {
        _isCheckingAvailability = true;
        _availabilityError = null;
      });
    }

    try {
      final snapshot = await widget.reservationRepository
          .getAvailabilityForArea(
            parkingAreaId: areaId,
            startTime: startLocal,
            durationHours: query.durationHours,
          );
      if (!mounted || reqId != _availabilityRequestId) return null;
      _lastAvailabilityQuery = query;
      _inFlightAvailabilityQuery = null;
      setState(() {
        _availability = snapshot;
        _isCheckingAvailability = false;
        _availabilityError = null;
        if (_selectedSpace != null &&
            snapshot.takenSpaceIds.contains(_selectedSpace!.id)) {
          _selectedSpace = null;
        }
      });
      return snapshot;
    } on ReservationRepositoryException catch (e) {
      if (!mounted || reqId != _availabilityRequestId) return null;
      _lastAvailabilityQuery = null;
      _inFlightAvailabilityQuery = null;
      setState(() {
        _isCheckingAvailability = false;
        _availabilityError = e.message;
      });
      return null;
    } catch (_) {
      if (!mounted || reqId != _availabilityRequestId) return null;
      _lastAvailabilityQuery = null;
      _inFlightAvailabilityQuery = null;
      setState(() {
        _isCheckingAvailability = false;
        _availabilityError = 'Could not check space availability.';
      });
      return null;
    }
  }

  Future<void> _onSeeAvailableSpacesPressed() async {
    _availabilityDebounce?.cancel();
    if (_isStartInPast()) {
      setState(() => _availabilityError = 'Start time cannot be in the past.');
      return;
    }

    final snapshot = await _refreshAvailabilityPreview(force: true);
    if (!mounted || snapshot == null) return;

    if (!snapshot.hasAvailableSpaces) {
      setState(() {
        _selectedSpace = null;
        _step = _BookingStep.noSpacesAvailable;
      });
      return;
    }

    setState(() {
      _confirmError = null;
      _step = _BookingStep.availableSpaces;
    });
  }

  Future<void> _onConfirmReservationPressed() async {
    if (_isConfirming) return;
    final areaId = widget.area.id;
    final space = _selectedSpace;
    final spaceId = space?.id;
    final driverId = widget.driverId?.trim() ?? '';

    if (driverId.isEmpty) {
      setState(() {
        _confirmError = 'Please sign in before confirming a reservation.';
      });
      return;
    }
    if (areaId == null || space == null || spaceId == null) {
      setState(() {
        _confirmError = 'Please select a parking space before confirming.';
      });
      return;
    }
    if (_isStartInPast()) {
      setState(() {
        _confirmError = 'Start time cannot be in the past. Please update time.';
      });
      return;
    }

    setState(() {
      _isConfirming = true;
      _confirmError = null;
    });

    try {
      final created = await widget.reservationRepository.createReservation(
        driverId: driverId,
        parkingAreaId: areaId,
        spaceId: spaceId,
        startTime: _selectedStartLocal(),
        durationHours: _durationHours,
      );
      if (!mounted) return;
      setState(() {
        _isConfirming = false;
        _confirmedReservation = created;
        _step = _BookingStep.confirmed;
      });
    } on ReservationConflictException catch (e) {
      if (!mounted) return;
      setState(() {
        _isConfirming = false;
        _confirmError = e.message;
        _selectedSpace = null;
      });
      unawaited(_refreshAvailabilityPreview(force: true));
    } on ReservationRepositoryException catch (e) {
      if (!mounted) return;
      setState(() {
        _isConfirming = false;
        _confirmError = e.message;
      });
    } on ArgumentError catch (e) {
      if (!mounted) return;
      setState(() {
        _isConfirming = false;
        _confirmError = e.message?.toString() ?? 'Invalid booking details.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isConfirming = false;
        _confirmError = 'Could not confirm reservation. Please try again.';
      });
    }
  }

  void _closeSheet([bool viewBookings = false]) {
    Navigator.of(context).pop(viewBookings);
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;

    return Container(
      key: const Key('booking_bottom_sheet'),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 18,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 10, 20, bottomPadding + 16),
        child: Column(
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD1D5DB),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(child: _buildCurrentStep()),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_step) {
      case _BookingStep.timeSelection:
        return _buildTimeStep();
      case _BookingStep.availableSpaces:
        return _buildSpacesStep();
      case _BookingStep.review:
        final space = _selectedSpace;
        if (space == null) return _buildSpacesStep();
        return BookingReviewStep(
          area: widget.area,
          space: space,
          startLocal: _selectedStartLocal(),
          endLocal: _selectedEndLocal(),
          durationHours: _durationHours,
          totalMinorUnits: _estimatedTotalMinorUnits(),
          isConfirming: _isConfirming,
          confirmError: _confirmError,
          onChangeSpace: () =>
              setState(() => _step = _BookingStep.availableSpaces),
          onConfirm: _onConfirmReservationPressed,
          onBack: () => setState(() => _step = _BookingStep.availableSpaces),
          onClose: _closeSheet,
        );
      case _BookingStep.confirmed:
        final reservation = _confirmedReservation;
        final space = _selectedSpace;
        if (reservation == null || space == null) return _buildTimeStep();
        return BookingConfirmedStep(
          area: widget.area,
          space: space,
          reservation: reservation,
          onViewBookings: () => _closeSheet(true),
          onClose: _closeSheet,
        );
      case _BookingStep.noSpacesAvailable:
        return _buildNoSpacesStep();
    }
  }

  Widget _buildTimeStep() {
    return BookingTimeStep(
      area: widget.area,
      todayDateOnly: _todayDateOnly,
      dateOptions: _dateOptions,
      selectedDate: _selectedDate,
      selectedHour: _selectedHour,
      selectedMinute: _selectedMinute,
      durationHours: _durationHours,
      startLocal: _selectedStartLocal(),
      endLocal: _selectedEndLocal(),
      estimatedTotalMinorUnits: _estimatedTotalMinorUnits(),
      hourController: _hourController,
      minuteController: _minuteController,
      isCheckingAvailability: _isCheckingAvailability,
      availability: _availability,
      availabilityError: _availabilityError,
      onDateSelected: (day) {
        if (day == _selectedDate) return;
        setState(() => _selectedDate = day);
        _scheduleAvailabilityPreview();
      },
      onHourChanged: (value) {
        if (value == _selectedHour) return;
        setState(() => _selectedHour = value);
        _scheduleAvailabilityPreview();
      },
      onMinuteChanged: (value) {
        if (value == _selectedMinute) return;
        setState(() => _selectedMinute = value);
        _scheduleAvailabilityPreview();
      },
      onDurationChanged: (hours) {
        if (hours == _durationHours) return;
        setState(() => _durationHours = hours);
        _scheduleAvailabilityPreview();
      },
      onSeeSpacesPressed: _onSeeAvailableSpacesPressed,
      onClose: _closeSheet,
    );
  }

  Widget _buildSpacesStep() {
    final snapshot = _availability;
    if (snapshot == null) return _buildNoSpacesStep();
    return BookingSpacesStep(
      area: widget.area,
      snapshot: snapshot,
      startLocal: _selectedStartLocal(),
      endLocal: _selectedEndLocal(),
      selectedSpace: _selectedSpace,
      onSpaceSelected: (space) => setState(() => _selectedSpace = space),
      onEditTime: () => setState(() => _step = _BookingStep.timeSelection),
      onContinue: () => setState(() {
        _confirmError = null;
        _step = _BookingStep.review;
      }),
      onBack: () => setState(() => _step = _BookingStep.timeSelection),
      onClose: _closeSheet,
    );
  }

  Widget _buildNoSpacesStep() {
    return BookingNoSpacesStep(
      area: widget.area,
      startLocal: _selectedStartLocal(),
      endLocal: _selectedEndLocal(),
      onChangeTime: () => setState(() => _step = _BookingStep.timeSelection),
      onClose: _closeSheet,
    );
  }
}
