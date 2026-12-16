// Step 1 of the booking sheet: when and how long.
// Display-only; BookingBottomSheet owns the values and every
// change reported here triggers its debounced availability check,
// whose result comes back in as the badge under the price.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/reservation_repository.dart';
import 'booking_availability_indicator.dart';
import 'booking_date_strip.dart';
import 'booking_sheet_widgets.dart';

/// Step 1 of the booking sheet: combined date-time wheel, 1-10 hour
/// duration stepper, EGP estimate, and live availability line.
/// The driver picks date and 24-hour start time on one iOS wheel
/// and a 1-10 hour duration. The estimated
/// total updates live (duration x hourly rate, end date/time named),
/// and Continue stays disabled
/// while an availability check is running so the grid is never
/// built from a half-updated answer.
class BookingTimeStep extends StatelessWidget {
  const BookingTimeStep({
    super.key,
    required this.area,
    required this.todayDateOnly,
    required this.dateOptions,
    required this.selectedDate,
    required this.selectedHour,
    required this.selectedMinute,
    required this.durationHours,
    required this.startLocal,
    required this.endLocal,
    required this.estimatedTotalMinorUnits,
    required this.isCheckingAvailability,
    required this.availability,
    required this.availabilityError,
    required this.onDateSelected,
    required this.onHourChanged,
    required this.onMinuteChanged,
    required this.onDurationChanged,
    required this.onSeeSpacesPressed,
    required this.onClose,
  });

  final AreaModel area;
  final DateTime todayDateOnly;
  final List<DateTime> dateOptions;
  final DateTime selectedDate;
  final int selectedHour;
  final int selectedMinute;
  final int durationHours;
  final DateTime startLocal;
  final DateTime endLocal;
  final int estimatedTotalMinorUnits;
  final bool isCheckingAvailability;
  final SpaceAvailabilitySnapshot? availability;
  final String? availabilityError;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;
  final ValueChanged<int> onDurationChanged;
  final VoidCallback onSeeSpacesPressed;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final startHHmm = BookingUtils.formatTime24h(startLocal);
    final endHHmm = BookingUtils.formatTime24h(endLocal);
    final crossesMidnight = BookingUtils.crossesMidnight(startLocal, endLocal);
    final estimatedTotal = BookingUtils.formatEgp(estimatedTotalMinorUnits);
    final hourlyRateText = BookingUtils.formatEgp(area.hourlyRateMinorUnits);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BookingSheetHeader(
          title: 'Book a Parking Spot',
          subtitle: 'Pick a date, a start time and how long you need.',
          onClose: onClose,
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.location_on,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '${area.name} · ${area.address}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textBody),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const BookingSectionTitle(
                  title: 'Date & Time',
                  trailing: '24-hour',
                ),
                const SizedBox(height: 8),
                // One combined SpotHero-style wheel: day, month,
                // hour and minute columns in a single iOS picker.
                BookingDateTimeWheel(
                  dateOptions: dateOptions,
                  todayDateOnly: todayDateOnly,
                  selectedDate: selectedDate,
                  selectedHour: selectedHour,
                  selectedMinute: selectedMinute,
                  onDateSelected: onDateSelected,
                  onHourChanged: onHourChanged,
                  onMinuteChanged: onMinuteChanged,
                ),
                const SizedBox(height: 14),
                const BookingSectionTitle(
                  title: 'Duration',
                  trailing: '1-10 hours',
                ),
                const SizedBox(height: 10),
                // Stepper instead of pills: every duration 1-10 is
                // reachable, nothing hides behind a sideways scroll.
                Row(
                  children: [
                    _StepperButton(
                      icon: Icons.remove,
                      filled: false,
                      onTap: durationHours > BookingUtils.minDurationHours
                          ? () => onDurationChanged(durationHours - 1)
                          : null,
                    ),
                    Expanded(
                      child: Text(
                        BookingUtils.formatDuration(durationHours),
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    _StepperButton(
                      icon: Icons.add,
                      filled: true,
                      onTap: durationHours < BookingUtils.maxDurationHours
                          ? () => onDurationChanged(durationHours + 1)
                          : null,
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // One summary card: total on the left, end moment on
                // the right. Availability sits under it as one line.
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Total',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              estimatedTotal,
                              style: textTheme.titleLarge?.copyWith(
                                fontSize: 24,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '$hourlyRateText/hour',
                              style: textTheme.labelSmall?.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 1,
                        height: 52,
                        color: AppColors.primaryTint,
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.schedule,
                                size: 18,
                                color: AppColors.primary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Ends $endHHmm',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            BookingUtils.formatShortDate(endLocal),
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                BookingAvailabilityIndicator(
                  isCheckingAvailability: isCheckingAvailability,
                  availability: availability,
                  availabilityError: availabilityError,
                  startHHmm: startHHmm,
                  endHHmm: endHHmm,
                  crossesMidnight: crossesMidnight,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        PrimaryButton(
          label: 'Continue',
          disabledAlpha: 0.45,
          onPressed: isCheckingAvailability ? null : onSeeSpacesPressed,
        ),
      ],
    );
  }
}

/// Round minus/plus button for the duration stepper.
/// Minus is an outlined white circle, plus a filled brand-blue one,
/// matching the approved mockup. A null [onTap] (at the 1h / 10h
/// bound) greys the button out and makes it inert.
class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final IconData icon;
  final bool filled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Material(
      color: filled
          ? (enabled ? AppColors.primary : AppColors.border)
          : Colors.white,
      shape: CircleBorder(
        side: filled
            ? BorderSide.none
            : const BorderSide(color: AppColors.borderStrong),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(
            icon,
            size: 22,
            color: filled
                ? Colors.white
                : (enabled
                      ? AppColors.textPrimary
                      : AppColors.textHint),
          ),
        ),
      ),
    );
  }
}
