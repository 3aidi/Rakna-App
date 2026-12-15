import 'package:intl/intl.dart';

import '../../data/models/reservation_model.dart';
import '../../data/models/space_model.dart';

/// Display classification for reservation status badges and filters, shared
/// by the Admin and Driver apps.
enum BookingDisplayStatus { active, upcoming, completed, cancelled }

/// Classifies [reservation] relative to [nowUtc] for display: Active while
/// running (`startTime <= now < endTime`), Upcoming before it starts,
/// Completed after it ends, Cancelled as stored.
BookingDisplayStatus classifyBookingStatus(
  ReservationModel reservation,
  DateTime nowUtc,
) {
  final effective = reservation.effectiveStatus(now: nowUtc);
  switch (effective) {
    case ReservationStatus.cancelled:
      return BookingDisplayStatus.cancelled;
    case ReservationStatus.completed:
      return BookingDisplayStatus.completed;
    case ReservationStatus.pending:
    case ReservationStatus.confirmed:
      if (reservation.startTime.isAfter(nowUtc)) {
        return BookingDisplayStatus.upcoming;
      }
      return BookingDisplayStatus.active;
  }
}

/// Pure-Dart booking calculations, validation rules, and formatting helpers.
class BookingUtils {
  BookingUtils._();

  static const int minDurationHours = 1;
  static const int maxDurationHours = 10;

  static final NumberFormat _wholeEgpFormat = NumberFormat('#,##0', 'en_US');
  static final NumberFormat _decimalEgpFormat = NumberFormat(
    '#,##0.00',
    'en_US',
  );
  static final DateFormat _shortDateFormat = DateFormat('EEE, d MMM', 'en_US');
  static final DateFormat _fullDateFormat = DateFormat(
    'EEE, d MMM yyyy',
    'en_US',
  );
  static final DateFormat _monthYearFormat = DateFormat('MMM yyyy', 'en_US');
  static final DateFormat _weekdayFormat = DateFormat('EEE', 'en_US');
  static final DateFormat _time12hFormat = DateFormat('h:mm a', 'en_US');

  /// Validates that [durationHours] is within `1..10`.
  static int validateDurationHours(int durationHours) {
    if (durationHours < minDurationHours || durationHours > maxDurationHours) {
      throw ArgumentError.value(
        durationHours,
        'durationHours',
        'must be between $minDurationHours and $maxDurationHours hours',
      );
    }
    return durationHours;
  }

  /// Calculates the reservation end timestamp by adding [durationHours] to
  /// [startTime], naturally supporting bookings that cross midnight.
  static DateTime calculateEndTime(DateTime startTime, int durationHours) {
    final validHours = validateDurationHours(durationHours);
    return startTime.add(Duration(hours: validHours));
  }

  /// Validates that [startTime] is not in the past relative to [now].
  ///
  /// Both instants are compared in UTC, with an optional [pastTolerance] for
  /// minor client clock/submit latency (defaults to zero for strict checks).
  static bool isStartTimeInPast(
    DateTime startTime, {
    DateTime? now,
    Duration pastTolerance = Duration.zero,
  }) {
    final referenceUtc = (now ?? DateTime.now()).toUtc();
    final earliestAllowed = referenceUtc.subtract(pastTolerance);
    return startTime.toUtc().isBefore(earliestAllowed);
  }

  /// Validates booking timing and duration, throwing [ArgumentError] on
  /// invalid input.
  static ({DateTime startUtc, DateTime endUtc}) validateBookingInterval({
    required DateTime startTime,
    required int durationHours,
    DateTime? now,
    Duration pastTolerance = Duration.zero,
  }) {
    final validHours = validateDurationHours(durationHours);
    final startUtc = startTime.toUtc();
    if (isStartTimeInPast(startUtc, now: now, pastTolerance: pastTolerance)) {
      throw ArgumentError.value(
        startTime,
        'startTime',
        'Start time cannot be in the past.',
      );
    }
    final endUtc = calculateEndTime(startUtc, validHours);
    if (!endUtc.isAfter(startUtc)) {
      throw ArgumentError.value(
        endUtc,
        'endTime',
        'End time must be after start time.',
      );
    }
    return (startUtc: startUtc, endUtc: endUtc);
  }

  /// Calculates total reservation price in minor units (piastres) using exact
  /// integer multiplication: `hourlyRateMinorUnits * durationHours`.
  static int calculateTotalPriceMinorUnits({
    required int hourlyRateMinorUnits,
    required int durationHours,
  }) {
    if (hourlyRateMinorUnits < 0) {
      throw ArgumentError.value(
        hourlyRateMinorUnits,
        'hourlyRateMinorUnits',
        'must be non-negative',
      );
    }
    final validHours = validateDurationHours(durationHours);
    return hourlyRateMinorUnits * validHours;
  }

  /// Returns `true` if a reservation with [status] blocks availability.
  ///
  /// Only `pending` and `confirmed` reservations block intervals; `cancelled`
  /// and `completed` reservations do not.
  static bool reservationBlocksAvailability(ReservationStatus status) {
    return status == ReservationStatus.pending ||
        status == ReservationStatus.confirmed;
  }


  /// Standard interval-overlap check:
  /// `existingStart < requestedEnd && existingEnd > requestedStart`.
  ///
  /// Back-to-back intervals (e.g. `09:00–11:00` and `11:00–13:00`) do NOT
  /// overlap.
  static bool intervalsOverlap({
    required DateTime existingStart,
    required DateTime existingEnd,
    required DateTime requestedStart,
    required DateTime requestedEnd,
  }) {
    final exStart = existingStart.toUtc();
    final exEnd = existingEnd.toUtc();
    final reqStart = requestedStart.toUtc();
    final reqEnd = requestedEnd.toUtc();
    return exStart.isBefore(reqEnd) && exEnd.isAfter(reqStart);
  }

  /// Returns `true` if [space] has no active blocking interval overlapping
  /// `[requestedStart, requestedEnd)`.
  static bool isSpaceFreeForInterval({
    required String? spaceId,
    required Iterable<({DateTime startTime, DateTime endTime})> bookedIntervals,
    required DateTime requestedStart,
    required DateTime requestedEnd,
  }) {
    if (spaceId == null || spaceId.trim().isEmpty) return false;
    for (final slot in bookedIntervals) {
      if (intervalsOverlap(
        existingStart: slot.startTime,
        existingEnd: slot.endTime,
        requestedStart: requestedStart,
        requestedEnd: requestedEnd,
      )) {
        return false;
      }
    }
    return true;
  }

  /// Sorts spaces cleanly in natural human order (e.g. `A01`, `A02`, `A10`).
  static List<SpaceModel> sortSpacesByNumber(List<SpaceModel> spaces) {
    final copy = List<SpaceModel>.from(spaces);
    copy.sort((a, b) => compareSpaceNumbers(a.spaceNumber, b.spaceNumber));
    return copy;
  }

  /// Compares two space labels alphanumerically (`A2` before `A10`).
  static int compareSpaceNumbers(String a, String b) {
    final pattern = RegExp(r'(\d+|\D+)');
    final partsA = pattern.allMatches(a).map((m) => m.group(0)!).toList();
    final partsB = pattern.allMatches(b).map((m) => m.group(0)!).toList();
    final minLen = partsA.length < partsB.length
        ? partsA.length
        : partsB.length;

    for (var i = 0; i < minLen; i++) {
      final numA = int.tryParse(partsA[i]);
      final numB = int.tryParse(partsB[i]);
      final cmp = (numA != null && numB != null)
          ? numA.compareTo(numB)
          : partsA[i].toLowerCase().compareTo(partsB[i].toLowerCase());
      if (cmp != 0) return cmp;
    }
    return partsA.length.compareTo(partsB.length);
  }

  /// Formats [minorUnits] as `EGP 60` or `EGP 12.50`.
  static String formatEgp(int minorUnits) {
    final amount = minorUnits % 100 == 0
        ? _wholeEgpFormat.format(minorUnits ~/ 100)
        : _decimalEgpFormat.format(minorUnits / 100);
    return 'EGP $amount';
  }

  /// Formats duration label (`1 hour`, `2 hours`, ...).
  static String formatDuration(int hours) =>
      hours == 1 ? '1 hour' : '$hours hours';

  /// Formats [dateTime] in local Egypt 24-hour `HH:mm`.
  static String formatTime24h(DateTime dateTime) {
    final local = dateTime.toLocal();
    final h = local.hour.toString().padLeft(2, '0');
    final m = local.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  /// Formats [dateTime] as `Mon, 7 Dec`.
  static String formatShortDate(DateTime dateTime) =>
      _shortDateFormat.format(dateTime.toLocal());

  /// Formats [dateTime] as `Mon, 7 Dec 2026`.
  static String formatFullDate(DateTime dateTime) =>
      _fullDateFormat.format(dateTime.toLocal());

  /// Formats [dateTime] as `Dec 2026`.
  static String formatMonthYear(DateTime dateTime) =>
      _monthYearFormat.format(dateTime.toLocal());

  /// Formats [dateTime] weekday (`Mon`, `Tue`, ...).
  static String formatWeekday(DateTime dateTime) =>
      _weekdayFormat.format(dateTime.toLocal());

  /// Returns `true` if [startTime] and [endTime] land on different local dates.
  static bool crossesMidnight(DateTime startTime, DateTime endTime) {
    final s = startTime.toLocal();
    final e = endTime.toLocal();
    return s.year != e.year || s.month != e.month || s.day != e.day;
  }

  /// Formats an interval such as `09:37 – 11:37` or `22:00 – 02:00 (+1 day)`.
  static String formatTimeRange(DateTime startTime, DateTime endTime) {
    final startText = formatTime24h(startTime);
    final endText = formatTime24h(endTime);
    if (crossesMidnight(startTime, endTime)) {
      return '$startText – $endText (+1 day)';
    }
    return '$startText – $endText';
  }

  /// Formats a 12-hour interval with AM/PM (`2:30 AM – 4:30 AM`).
  static String formatTimeRange12h(DateTime startTime, DateTime endTime) {
    final startText = _time12hFormat.format(startTime.toLocal());
    final endText = _time12hFormat.format(endTime.toLocal());
    if (crossesMidnight(startTime, endTime)) {
      return '$startText – $endText (+1 day)';
    }
    return '$startText – $endText';
  }
}
