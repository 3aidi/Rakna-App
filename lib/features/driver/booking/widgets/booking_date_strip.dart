// Horizontal date picker for step 1 of the booking sheet.
// Display-only: the sheet owns the selected date and passes the
// 14 day options in; taps report back through onDateSelected.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';

/// Horizontal date picker strip for the booking time step.
/// One pill per day: weekday (or "Today") over the day number.
/// The selected day is filled blue; past days are greyed out and
/// untappable, though the sheet only generates today onwards, so
/// that is a safety net rather than a state drivers normally see.
class BookingDateStrip extends StatelessWidget {
  const BookingDateStrip({
    super.key,
    required this.dateOptions,
    required this.todayDateOnly,
    required this.selectedDate,
    required this.onDateSelected,
  });

  final List<DateTime> dateOptions;
  final DateTime todayDateOnly;
  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 66,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: dateOptions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
        final textTheme = Theme.of(context).textTheme;
          final day = dateOptions[index];
          final isPast = day.isBefore(todayDateOnly);
          final isToday = day == todayDateOnly;
          final isSelected =
              !isPast &&
              day.year == selectedDate.year &&
              day.month == selectedDate.month &&
              day.day == selectedDate.day;

          return GestureDetector(
            onTap: isPast ? null : () => onDateSelected(day),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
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
    );
  }
}
