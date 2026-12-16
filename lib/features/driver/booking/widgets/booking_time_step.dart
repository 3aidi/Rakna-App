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

/// Step 1 of the booking sheet: date strip, 24h minute-precise start time
/// wheels, 1–10 hour duration pills, EGP estimate, and live availability badge.
/// The driver picks a date from the strip, a 24-hour start time on
/// hour/minute wheels, and a 1-10 hour duration. The estimated
/// total updates live (duration x hourly rate, end time named, +1
/// day flagged overnight), and "See Available Spaces" stays disabled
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
    required this.hourController,
    required this.minuteController,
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
  final FixedExtentScrollController hourController;
  final FixedExtentScrollController minuteController;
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
    final colors = Theme.of(context).colorScheme;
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
                BookingSectionTitle(
                  title: 'Select Date',
                  trailing: BookingUtils.formatMonthYear(selectedDate),
                ),
                const SizedBox(height: 8),
                BookingDateStrip(
                  dateOptions: dateOptions,
                  todayDateOnly: todayDateOnly,
                  selectedDate: selectedDate,
                  onDateSelected: onDateSelected,
                ),
                const SizedBox(height: 14),
                const BookingSectionTitle(
                  title: 'Start Time',
                  trailing: '24-hour',
                ),
                const SizedBox(height: 8),
                Container(
                  height: 112,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        left: 12,
                        right: 12,
                        child: IgnorePointer(
                          child: Container(
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppColors.primaryTint,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            width: 72,
                            child: Column(
                              children: [
                                Text(
                                  'Hour',
                                  style: textTheme.labelSmall?.copyWith(fontSize: 10.5, color: AppColors.textHint),
                                ),
                                Expanded(
                                  child: _TimeWheelColumn(
                                    controller: hourController,
                                    itemCount: 24,
                                    selectedValue: selectedHour,
                                    onChanged: onHourChanged,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: EdgeInsets.fromLTRB(8, 14, 8, 0),
                            child: Text(
                              ':',
                              style: textTheme.headlineSmall,
                            ),
                          ),
                          SizedBox(
                            width: 72,
                            child: Column(
                              children: [
                                Text(
                                  'Min',
                                  style: textTheme.labelSmall?.copyWith(fontSize: 10.5, color: AppColors.textHint),
                                ),
                                Expanded(
                                  child: _TimeWheelColumn(
                                    controller: minuteController,
                                    itemCount: 60,
                                    selectedValue: selectedMinute,
                                    onChanged: onMinuteChanged,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                BookingSectionTitle(
                  title: 'Parking Duration',
                  trailing: BookingUtils.formatDuration(durationHours),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: BookingUtils.maxDurationHours,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
    final textTheme = Theme.of(context).textTheme;
                      final hours = index + 1;
                      final selected = durationHours == hours;
                      return GestureDetector(
                        onTap: () => onDurationChanged(hours),
                        child: Container(
                          width: 48,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected ? AppColors.primary : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                          ),
                          child: Text(
                            '${hours}h',
                            style: textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.bold, color: selected ? Colors.white : AppColors.textPrimary),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Estimated total',
                              style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${BookingUtils.formatDuration(durationHours)} × $hourlyRateText/hour · ends $endHHmm${crossesMidnight ? ' (+1 day)' : ''}',
                              style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.normal, color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        estimatedTotal,
                        style: textTheme.titleLarge?.copyWith(color: colors.primary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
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
          label: 'See Available Spaces →',
          disabledAlpha: 0.45,
          onPressed: isCheckingAvailability ? null : onSeeSpacesPressed,
        ),
      ],
    );
  }
}

/// One scrolling wheel (hours 0-23 or minutes 0-59). The centered
/// value is the selection, drawn larger and blue; the sheet owns
/// the controller so the wheel position survives step changes.
class _TimeWheelColumn extends StatelessWidget {
  const _TimeWheelColumn({
    required this.controller,
    required this.itemCount,
    required this.selectedValue,
    required this.onChanged,
  });

  final FixedExtentScrollController controller;
  final int itemCount;
  final int selectedValue;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: 30,
      physics: const FixedExtentScrollPhysics(),
      perspective: 0.002,
      diameterRatio: 1.5,
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: itemCount,
        builder: (context, index) {
          final isSelected = index == selectedValue;
          return Center(
            child: Text(
              index.toString().padLeft(2, '0'),
              style: textTheme.titleLarge?.copyWith(
                fontSize: isSelected ? 18 : 13.5,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isSelected ? colors.primary : AppColors.textHint,
              ),
            ),
          );
        },
      ),
    );
  }
}
