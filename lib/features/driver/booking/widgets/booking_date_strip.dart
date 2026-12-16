// Combined date + time wheel for step 1 of the booking sheet,
// SpotHero-style: one iOS curved wheel with day, month, hour
// and minute columns instead of separate date/time controls.
// Display-only; BookingBottomSheet owns the values and every
// change reported here triggers its debounced availability
// check. Rendering is delegated to awesome_datetime_picker;
// only the styling and the 14-day window are ours.
import 'package:awesome_datetime_picker/awesome_datetime_picker.dart';
import 'package:flutter/material.dart' as flutter_material;
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// One combined date-time wheel over the sheet's 14-day window:
/// weekday + day, month, 24-hour hour and minute columns with
/// iOS magnification and a brand-blue selector band. Changes
/// are split back into the sheet's existing date/hour/minute
/// callbacks, firing only the ones that actually changed.
class BookingDateTimeWheel extends StatelessWidget {
  const BookingDateTimeWheel({
    super.key,
    required this.dateOptions,
    required this.todayDateOnly,
    required this.selectedDate,
    required this.selectedHour,
    required this.selectedMinute,
    required this.onDateSelected,
    required this.onHourChanged,
    required this.onMinuteChanged,
  });

  final List<DateTime> dateOptions;
  final DateTime todayDateOnly;
  final DateTime selectedDate;
  final int selectedHour;
  final int selectedMinute;
  final ValueChanged<DateTime> onDateSelected;
  final ValueChanged<int> onHourChanged;
  final ValueChanged<int> onMinuteChanged;

  AwesomeDateTime _value(DateTime date, int hour, int minute) {
    return AwesomeDateTime(
      date: AwesomeDate(year: date.year, month: date.month, day: date.day),
      time: AwesomeTime(hour: hour, minute: minute),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final lastDate = dateOptions.last;
    // The package builds flutter/material widgets, which need a
    // flutter Material ancestor; the app runs on material_ui,
    // so provide a transparent one here (same fix the old date
    // strip needed).
    return flutter_material.Material(
      type: flutter_material.MaterialType.transparency,
      child: AwesomeDateTimePicker(
        // 14-day window: today 00:00 through the last option
        // 23:59, so every hour stays pickable on every day.
        minDateTime: _value(todayDateOnly, 0, 0),
        maxDateTime: _value(lastDate, 23, 59),
        initialDateTime: _value(selectedDate, selectedHour, selectedMinute),
        // Day + month-text + year columns: the year wheel is
        // required for min/max limits to apply (no-year formats
        // ignore them) and keeps Dec -> Jan windows correct.
        // Weekday shown like SpotHero, 24-hour hour/minute at
        // 1-minute steps.
        dateFormat: AwesomeDateFormat.dMMy,
        showWeekday: true,
        timeFormat: AwesomeTimeFormat.Hm,
        minuteInterval: 1,
        looping: true,
        enableHapticFeedback: true,
        visibleItemCount: 5,
        itemHeight: 40,
        backgroundColor: Colors.transparent,
        selectorColor: AppColors.primaryTint,
        selectedTextStyle: (textTheme.titleMedium ?? const TextStyle())
            .copyWith(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
        unselectedTextStyle: (textTheme.bodyMedium ?? const TextStyle())
            .copyWith(fontSize: 16, color: AppColors.textSecondary),
        onChanged: (value) {
          final date = DateTime(
            value.date.year,
            value.date.month,
            value.date.day,
          );
          if (date != selectedDate) onDateSelected(date);
          if (value.time.hour != selectedHour) {
            onHourChanged(value.time.hour);
          }
          if (value.time.minute != selectedMinute) {
            onMinuteChanged(value.time.minute);
          }
        },
      ),
    );
  }
}
