import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/repositories/reservation_repository.dart';
import 'booking_sheet_widgets.dart';

/// Step 1 of the booking sheet: date strip, 24h minute-precise start time
/// wheels, 1–10 hour duration pills, EGP estimate, and live availability badge.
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

  bool _isPastDate(DateTime day) => day.isBefore(todayDateOnly);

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
                SizedBox(
                  height: 66,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: dateOptions.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
    final textTheme = Theme.of(context).textTheme;
                      final day = dateOptions[index];
                      final isPast = _isPastDate(day);
                      final isToday = day == todayDateOnly;
                      final isSelected =
                          !isPast &&
                          day.year == selectedDate.year &&
                          day.month == selectedDate.month &&
                          day.day == selectedDate.day;

                      return GestureDetector(
                        onTap: isPast ? null : () => onDateSelected(day),
                        child: Container(
                          width: 54,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : (isPast
                                      ? AppColors.surfaceLight
                                      : Colors.white),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : (isPast
                                        ? AppColors.surfaceSubtle
                                        : AppColors.border),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                isToday
                                    ? 'Today'
                                    : BookingUtils.formatWeekday(day),
                                style: textTheme.labelSmall?.copyWith(fontSize: 11, color: isSelected ? Colors.white.withValues(alpha: 0.9) : (isPast ? AppColors.borderStrong : AppColors.textSecondary)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${day.day}',
                                style: textTheme.titleMedium?.copyWith(color: isSelected ? Colors.white : (isPast ? AppColors.borderStrong : AppColors.textPrimary)),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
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
                _buildAvailabilityIndicator(
                  context,
                  startHHmm,
                  endHHmm,
                  crossesMidnight,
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

  Widget _buildAvailabilityIndicator(
    BuildContext context,
    String startHHmm,
    String endHHmm,
    bool crossesMidnight,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final rangeText = crossesMidnight
        ? '$startHHmm – $endHHmm (+1d)'
        : '$startHHmm – $endHHmm';

    if (isCheckingAvailability) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Checking availability...',
                style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }

    if (availabilityError != null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.dangerBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, size: 16, color: AppColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                availabilityError!,
                style: textTheme.labelMedium?.copyWith(color: colors.error),
              ),
            ),
          ],
        ),
      );
    }

    final snapshot = availability;
    if (snapshot == null) {
      return const SizedBox.shrink();
    }

    if (!snapshot.hasAvailableSpaces) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.dangerBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_busy, size: 16, color: AppColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'No spaces available',
                style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: colors.error),
              ),
            ),
            Text(
              rangeText,
              style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: colors.error),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.successBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.successAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${snapshot.availableCount} of ${snapshot.totalCount} spaces available',
              style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: colors.tertiary),
            ),
          ),
          Text(
            rangeText,
            style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: colors.tertiary),
          ),
        ],
      ),
    );
  }
}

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
