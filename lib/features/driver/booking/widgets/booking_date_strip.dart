// Horizontal date picker for step 1 of the booking sheet.
// Display-only: the sheet owns the selected date and passes the
// 14 day window in; taps report back through onDateSelected.
// Rendering is delegated to date_picker_timeline for the premium
// timeline tiles (weekday, day number, month) with a blue
// selected pill; only the styling is ours.
import 'package:date_picker_timeline/date_picker_timeline.dart';
import 'package:flutter/material.dart' as flutter_material;
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Horizontal date timeline for the booking time step.
/// One tile per day over the sheet's 14-day window starting
/// today; the selected day is a solid brand-blue pill with white
/// text, other days are dark text on the sheet's white surface.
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
    final textTheme = Theme.of(context).textTheme;
    // The package builds flutter/material InkResponse tiles,
    // which need a flutter Material ancestor; the app runs on
    // material_ui, so provide a transparent one here.
    return flutter_material.Material(
      type: flutter_material.MaterialType.transparency,
      child: DatePicker(
      todayDateOnly,
      initialSelectedDate: selectedDate,
      daysCount: dateOptions.length,
      width: 60,
      height: 80,
      selectionColor: AppColors.primary,
      selectedTextColor: Colors.white,
      // Theme-derived styles so the tiles keep the app's Inter
      // font instead of the package default.
      monthTextStyle: (textTheme.labelSmall ?? const TextStyle()).copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
      dayTextStyle: (textTheme.labelSmall ?? const TextStyle()).copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
      dateTextStyle: (textTheme.titleLarge ?? const TextStyle()).copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      ),
      // Normalize to a plain calendar day so the sheet's
      // equality check and booking math see the same shape
      // the old strip produced.
        onDateChange: (date) =>
            onDateSelected(DateTime(date.year, date.month, date.day)),
      ),
    );
  }
}
