// Step 1 of the booking sheet: when and how long.
// Display-only; BookingBottomSheet owns the values and every
// change reported here triggers its debounced availability check,
// whose result comes back in as the badge inside the summary card.
//
// Layout is responsive: phones get one compact column (date,
// time wheels, 5x2 duration grid, merged summary), wide screens
// (tablet) get two columns — date + duration on the left, big
// time wheels + summary hero on the right — so no section sits
// in a sea of negative space.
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
/// wheels, 1–10 hour duration grid, EGP estimate, and live availability.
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

  /// Content width at/above which the two-column tablet layout
  /// kicks in. The sheet itself caps at 760 wide (see
  /// BookingBottomSheet.show), so this is ~680px of screen.
  static const double _wideBreakpoint = 640;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final startHHmm = BookingUtils.formatTime24h(startLocal);
    final endHHmm = BookingUtils.formatTime24h(endLocal);
    final crossesMidnight = BookingUtils.crossesMidnight(startLocal, endLocal);
    final estimatedTotal = BookingUtils.formatEgp(estimatedTotalMinorUnits);
    final hourlyRateText = BookingUtils.formatEgp(area.hourlyRateMinorUnits);

    // --- Sections, built once and arranged per breakpoint. ---

    Widget dateSection() {
      return Column(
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
        ],
      );
    }

    // Time wheels fill the whole box width (they used to be two
    // 72px columns floating in a full-width container). A shader
    // fade masks the top/bottom values; the selected value sits
    // larger on the soft highlight band. [big] is the tablet
    // hero size.
    Widget timeSection({required bool big}) {
      final wheelLabelStyle = textTheme.labelSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: AppColors.textHint,
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const BookingSectionTitle(
            title: 'Start Time',
            trailing: '24-hour',
          ),
          const SizedBox(height: 8),
          Container(
            height: big ? 168 : 122,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Highlight band behind the selected row.
                Positioned(
                  left: 4,
                  right: 4,
                  top: big ? 58 : 41,
                  child: IgnorePointer(
                    child: Container(
                      height: big ? 52 : 40,
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.primaryTint),
                      ),
                    ),
                  ),
                ),
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Hour',
                            textAlign: TextAlign.center,
                            style: wheelLabelStyle,
                          ),
                        ),
                        const SizedBox(width: 24),
                        Expanded(
                          child: Text(
                            'Min',
                            textAlign: TextAlign.center,
                            style: wheelLabelStyle,
                          ),
                        ),
                      ],
                    ),
                    Expanded(
                      child: ShaderMask(
                        // Fade values out at the top/bottom edges
                        // instead of cutting them off hard.
                        shaderCallback: (rect) => const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black,
                            Colors.black,
                            Colors.transparent,
                          ],
                          stops: [0, 0.28, 0.72, 1],
                        ).createShader(rect),
                        blendMode: BlendMode.dstIn,
                        child: Row(
                          children: [
                            Expanded(
                              child: _TimeWheelColumn(
                                controller: hourController,
                                itemCount: 24,
                                selectedValue: selectedHour,
                                onChanged: onHourChanged,
                                itemExtent: big ? 46 : 36,
                                selectedFontSize: big ? 32 : 24,
                              ),
                            ),
                            SizedBox(
                              width: 24,
                              child: Text(
                                ':',
                                textAlign: TextAlign.center,
                                style: textTheme.headlineMedium?.copyWith(
                                  fontSize: big ? 32 : 24,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Expanded(
                              child: _TimeWheelColumn(
                                controller: minuteController,
                                itemCount: 60,
                                selectedValue: selectedMinute,
                                onChanged: onMinuteChanged,
                                itemExtent: big ? 46 : 36,
                                selectedFontSize: big ? 32 : 24,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    // All 1-10h options visible in a 5x2 grid — no horizontal
    // scroll hiding 7h+ off the edge. Selection animates.
    Widget durationSection() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BookingSectionTitle(
            title: 'Parking Duration',
            trailing: BookingUtils.formatDuration(durationHours),
          ),
          const SizedBox(height: 8),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 8.0;
              final chipWidth = (constraints.maxWidth - spacing * 4) / 5;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (var hours = 1;
                      hours <= BookingUtils.maxDurationHours;
                      hours++)
                    GestureDetector(
                      onTap: () => onDurationChanged(hours),
                      child: AnimatedScale(
                        scale: durationHours == hours ? 1.04 : 1,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          width: chipWidth,
                          height: 46,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: durationHours == hours
                                ? AppColors.primary
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: durationHours == hours
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            boxShadow: durationHours == hours
                                ? [
                                    BoxShadow(
                                      color: AppColors.primary
                                          .withValues(alpha: 0.28),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            '${hours}h',
                            style: textTheme.bodyMedium?.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: durationHours == hours
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      );
    }

    // One merged summary card: estimated total on top, live
    // availability underneath a hairline. [hero] enlarges the
    // total for the tablet right column.
    Widget summaryCard({required bool hero}) {
      return Container(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: hero ? 16 : 12,
        ),
        decoration: BoxDecoration(
          color: AppColors.primarySoft,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primaryTint),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Estimated total',
                        style: textTheme.bodySmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${BookingUtils.formatDuration(durationHours)} × '
                        '$hourlyRateText/hour · ends $endHHmm'
                        '${crossesMidnight ? ' (+1 day)' : ''}',
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.normal,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  estimatedTotal,
                  style: textTheme.titleLarge?.copyWith(
                    fontSize: hero ? 30 : null,
                    fontWeight: FontWeight.bold,
                    color: colors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.primaryTint),
            const SizedBox(height: 8),
            BookingAvailabilityIndicator(
              embedded: true,
              isCheckingAvailability: isCheckingAvailability,
              availability: availability,
              availabilityError: availabilityError,
              startHHmm: startHHmm,
              endHHmm: endHHmm,
              crossesMidnight: crossesMidnight,
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BookingSheetHeader(
          title: 'Book a Parking Spot',
          subtitle: 'Pick a date, a start time and how long you need.',
          onClose: onClose,
        ),
        const SizedBox(height: 8),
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
                    style: textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textBody,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = constraints.maxWidth >= _wideBreakpoint;
              return SingleChildScrollView(
                child: wide
                    // Tablet: date + duration left, big time +
                    // summary hero right. Both columns start at
                    // the top; the sheet caps at 760 wide so
                    // nothing stretches into negative space.
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 11,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                dateSection(),
                                const SizedBox(height: 14),
                                durationSection(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 20),
                          Expanded(
                            flex: 10,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                timeSection(big: true),
                                const SizedBox(height: 14),
                                summaryCard(hero: true),
                              ],
                            ),
                          ),
                        ],
                      )
                    // Phone: one compact column, tight gaps.
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          dateSection(),
                          const SizedBox(height: 12),
                          timeSection(big: false),
                          const SizedBox(height: 12),
                          durationSection(),
                          const SizedBox(height: 12),
                          summaryCard(hero: false),
                        ],
                      ),
              );
            },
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
    required this.itemExtent,
    required this.selectedFontSize,
  });

  final FixedExtentScrollController controller;
  final int itemCount;
  final int selectedValue;
  final ValueChanged<int> onChanged;
  final double itemExtent;
  final double selectedFontSize;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return ListWheelScrollView.useDelegate(
      controller: controller,
      itemExtent: itemExtent,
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
                fontSize: isSelected
                    ? selectedFontSize
                    : selectedFontSize * 0.62,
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
