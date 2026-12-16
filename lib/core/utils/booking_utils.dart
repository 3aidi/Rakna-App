// BookingUtils: the pure-Dart rules behind every reservation.
// Duration limits, overlap checks, pricing, status classification, and
// date/money formatting live here with no Flutter or Firebase imports,
// so the booking UI, the reservation repository, and admin screens all
// apply identical rules — and the logic is unit-testable as-is.
// Convention: instants are compared/stored in UTC and converted to
// local time only for display; money is integer minor units (piastres).
import 'package:intl/intl.dart';

import '../../data/models/reservation_model.dart';
import '../../data/models/space_model.dart';

/// Display classification for reservation status badges and filters, shared
/// by the Admin and Driver apps.
///
/// This is a display label derived from the stored status plus the
/// clock, not a stored field: a confirmed booking becomes `active`,
/// then `completed`, purely by time passing. Badges, filters, and
/// dashboard counts all classify through [classifyBookingStatus] so
/// driver and admin never disagree about what a booking is right now.
enum BookingDisplayStatus { active, upcoming, completed, cancelled }

/// Classifies [reservation] relative to [nowUtc] for display: Active while
/// running (`startTime <= now < endTime`), Upcoming before it starts,
/// Completed after it ends, Cancelled as stored.
///
/// [nowUtc] is injected rather than read from the clock so callers (and
/// tests) control 'now'. Note `effectiveStatus` already flips a
/// confirmed booking past its end to completed, so pending/confirmed
/// here only split into upcoming vs active by the start time.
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
///
/// Static-only (private constructor). Validation methods throw
/// [ArgumentError] on bad input instead of returning flags, so an
/// invalid booking cannot slip through a forgotten check; the
/// repository catches and maps these to user-facing errors.
class BookingUtils {
  BookingUtils._();

  // Bookings are whole hours only, 1..10: the duration picker, price
  // math, and validation all read these bounds from here.
  static const int minDurationHours = 1;
  static const int maxDurationHours = 10;

  // Formatters are built once and reused: constructing NumberFormat/
  // DateFormat is comparatively expensive and these run per list row.
  // 'en_US' pins digit grouping and month names regardless of device
  // locale, matching the app's English UI.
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
  /// Returns the value unchanged so callers can validate-and-assign in
  /// one expression; throws [ArgumentError] outside the bounds.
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
  /// Pure instant arithmetic: no date-only truncation, so a 22:00 start
  /// plus 4 hours correctly ends at 02:00 the next day.
  static DateTime calculateEndTime(DateTime startTime, int durationHours) {
    final validHours = validateDurationHours(durationHours);
    return startTime.add(Duration(hours: validHours));
  }

  /// Validates that [startTime] is not in the past relative to [now].
  ///
  /// Both instants are compared in UTC, with an optional [pastTolerance] for
  /// minor client clock/submit latency (defaults to zero for strict checks).
  /// The tolerance exists because a start time picked as 'now' can be
  /// a few seconds old by submit time; strict callers pass zero.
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
  /// The single gate the repository runs before writing: validates
  /// duration and start-in-future together and returns the normalized
  /// UTC interval to store, so stored times are never local-time based.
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
  /// Integer piastres end to end (rate x hours) means the total stored
  /// in Firestore and shown by [formatEgp] can never drift by rounding.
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
  /// Used when scanning existing bookings for conflicts: dead bookings
  /// must not keep a space blocked.
  static bool reservationBlocksAvailability(ReservationStatus status) {
    return status == ReservationStatus.pending ||
        status == ReservationStatus.confirmed;
  }


  /// Standard interval-overlap check:
  /// `existingStart < requestedEnd && existingEnd > requestedStart`.
  ///
  /// Back-to-back intervals (e.g. `09:00–11:00` and `11:00–13:00`) do NOT
  /// overlap.
  /// Half-open intervals `[start, end)`: touching endpoints share no
  /// instant, so the next driver can start the minute another ends.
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
  /// [bookedIntervals] are the blocking bookings already on the space
  /// (callers filter by [reservationBlocksAvailability] first). A null
  /// or blank [spaceId] is treated as unavailable, never as free.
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
  /// Returns a sorted copy; the caller's list order is left untouched.
  static List<SpaceModel> sortSpacesByNumber(List<SpaceModel> spaces) {
    final copy = List<SpaceModel>.from(spaces);
    copy.sort((a, b) => compareSpaceNumbers(a.spaceNumber, b.spaceNumber));
    return copy;
  }

  /// Compares two space labels alphanumerically (`A2` before `A10`).
  /// Splits each label into digit/non-digit runs and compares run by
  /// run, numbers numerically — plain string sort would put A10 first.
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
  /// Input is piastres (100 = EGP 1), matching how prices are stored.
  /// Whole pounds drop the decimals; fractional amounts keep two, and
  /// thousands are grouped (`EGP 1,250`). Display only — never parse
  /// this back into a number.
  static String formatEgp(int minorUnits) {
    final amount = minorUnits % 100 == 0
        ? _wholeEgpFormat.format(minorUnits ~/ 100)
        : _decimalEgpFormat.format(minorUnits / 100);
    return 'EGP $amount';
  }

  // Remaining formatters are display-only and convert to local time
  // first: storage/comparison stay UTC, the driver reads Egypt time.
  /// Formats duration label (`1 hour`, `2 hours`, ...).
  static String formatDuration(int hours) =>
      hours == 1 ? '1 hour' : '$hours hours';

  /// Formats [dateTime] in local Egypt 24-hour `HH:mm`.
  /// Zero-padded so time ranges align in tables and booking summaries.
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
  /// Drives the `(+1 day)` suffix so an overnight booking's end time
  /// is never mistaken for the same evening.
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
