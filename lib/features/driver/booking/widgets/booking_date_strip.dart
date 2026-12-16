// Combined date + time wheel for step 1 of the booking sheet,
// SpotHero-style: one iOS curved wheel with a day column
// ("Wed 16 Dec"), an hour column and a minute column instead
// of separate date/time controls. Display-only;
// BookingBottomSheet owns the values and every change reported
// here triggers its debounced availability check.
//
// Hand-rolled on ListWheelScrollView because
// awesome_datetime_picker requires a year wheel for its
// date-time picker, and a year column makes no sense over a
// 14-day booking window. The day column only ever lists the
// sheet's date options, so the window is enforced by
// construction: there is nothing outside it to select.
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart'
    show
        FixedExtentScrollController,
        FixedExtentScrollPhysics,
        ListWheelChildBuilderDelegate,
        ListWheelScrollView;
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// One combined date-time wheel over the sheet's 14-day window:
/// weekday + day + month, 24-hour hour and minute columns with
/// iOS magnification and a brand-blue selector band. Changes
/// are split back into the sheet's existing date/hour/minute
/// callbacks, firing only the ones that actually changed.
class BookingDateTimeWheel extends StatefulWidget {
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

  @override
  State<BookingDateTimeWheel> createState() => _BookingDateTimeWheelState();
}

class _BookingDateTimeWheelState extends State<BookingDateTimeWheel> {
  static const double _itemHeight = 40;
  static const int _visibleItems = 5;

  late int _dayIndex = widget.dateOptions
      .indexOf(widget.selectedDate)
      .clamp(0, widget.dateOptions.length - 1);
  late int _hour = widget.selectedHour;
  late int _minute = widget.selectedMinute;

  late final FixedExtentScrollController _dayController =
      FixedExtentScrollController(initialItem: _dayIndex);
  late final FixedExtentScrollController _hourController =
      FixedExtentScrollController(initialItem: _hour);
  late final FixedExtentScrollController _minuteController =
      FixedExtentScrollController(initialItem: _minute);

  @override
  void dispose() {
    _dayController.dispose();
    _hourController.dispose();
    _minuteController.dispose();
    super.dispose();
  }

  void _onDayChanged(int index) {
    if (index == _dayIndex) return;
    setState(() => _dayIndex = index);
    HapticFeedback.selectionClick();
    widget.onDateSelected(widget.dateOptions[index]);
  }

  void _onHourChanged(int index) {
    final hour = index % 24;
    if (hour == _hour) return;
    setState(() => _hour = hour);
    HapticFeedback.selectionClick();
    widget.onHourChanged(hour);
  }

  void _onMinuteChanged(int index) {
    final minute = index % 60;
    if (minute == _minute) return;
    setState(() => _minute = minute);
    HapticFeedback.selectionClick();
    widget.onMinuteChanged(minute);
  }

  TextStyle _style(BuildContext context, bool selected) {
    final textTheme = Theme.of(context).textTheme;
    if (selected) {
      return (textTheme.titleMedium ?? const TextStyle()).copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      );
    }
    return (textTheme.bodyMedium ?? const TextStyle()).copyWith(
      fontSize: 16,
      color: AppColors.textSecondary,
    );
  }

  Widget _column({
    required FixedExtentScrollController controller,
    required ValueChanged<int> onChanged,
    required Widget Function(BuildContext context, int index) builder,
    int? childCount,
  }) {
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: _itemHeight,
      physics: const FixedExtentScrollPhysics(),
      diameterRatio: 1.5,
      perspective: 0.01,
      magnification: 1.1,
      useMagnifier: true,
      overAndUnderCenterOpacity: 0.55,
      onSelectedItemChanged: onChanged,
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: childCount,
        builder: builder,
      ),
    );
  }

  Widget _item(BuildContext context, String label, bool selected) {
    return Center(
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _style(context, selected),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dayFormat = DateFormat('EEE d MMM');
    return SizedBox(
      height: _itemHeight * _visibleItems,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Selector band behind the centered row, spanning all
          // three columns so it reads as one wheel.
          IgnorePointer(
            child: Container(
              height: _itemHeight,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Row(
            children: [
              // Day column: only the 14 bookable dates exist, so
              // no month or year wheel is needed at all.
              Expanded(
                flex: 3,
                child: _column(
                  controller: _dayController,
                  onChanged: _onDayChanged,
                  childCount: widget.dateOptions.length,
                  builder: (context, index) => _item(
                    context,
                    dayFormat.format(widget.dateOptions[index]),
                    index == _dayIndex,
                  ),
                ),
              ),
              // Hour and minute loop forever (23 -> 00, 59 -> 00)
              // via an unbounded delegate and modulo values.
              Expanded(
                child: _column(
                  controller: _hourController,
                  onChanged: _onHourChanged,
                  builder: (context, index) => _item(
                    context,
                    (index % 24).toString().padLeft(2, '0'),
                    index % 24 == _hour,
                  ),
                ),
              ),
              Expanded(
                child: _column(
                  controller: _minuteController,
                  onChanged: _onMinuteChanged,
                  builder: (context, index) => _item(
                    context,
                    (index % 60).toString().padLeft(2, '0'),
                    index % 60 == _minute,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
