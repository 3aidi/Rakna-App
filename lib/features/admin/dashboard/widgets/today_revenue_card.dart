import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';

/// One day's value in the Saturday-to-Friday weekly revenue series.
class DailyRevenueBar {
  const DailyRevenueBar({
    required this.label,
    required this.revenueMinorUnits,
    required this.isToday,
  });

  final String label;
  final int revenueMinorUnits;
  final bool isToday;
}

/// Row 1 left card (2fr): Today's revenue total, average, weekly delta pill,
/// and two-week Sat–Fri CustomPainter line chart.
class TodayRevenueCard extends StatelessWidget {
  const TodayRevenueCard({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.todayRevenueMinorUnits,
    required this.todayBookingsCount,
    required this.deltaPercent,
    this.isNewDelta = false,
    required this.weeklyBars,
    required this.lastWeekValues,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final int todayRevenueMinorUnits;
  final int todayBookingsCount;
  final int? deltaPercent;
  final bool isNewDelta;
  final List<DailyRevenueBar> weeklyBars;
  final List<int> lastWeekValues;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 274),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    if (isLoading) {
      return const StatusLoadingView(message: 'Loading revenue...');
    }

    if (errorMessage != null) {
      return StatusErrorView(message: errorMessage!, onRetry: onRetry);
    }

    final totalFormatted = BookingUtils.formatEgp(todayRevenueMinorUnits);
    final amountOnly = totalFormatted.startsWith('EGP ')
        ? totalFormatted.substring(4)
        : totalFormatted;
    final avgMinorUnits = todayBookingsCount > 0
        ? (todayRevenueMinorUnits / todayBookingsCount).round()
        : 0;
    final avgFormatted = BookingUtils.formatEgp(avgMinorUnits);

    final thisWeekValues = weeklyBars
        .map((day) => day.revenueMinorUnits)
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              "Today's revenue",
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            const Spacer(),
            if (isNewDelta || deltaPercent != null)
              _DeltaPill(percentChange: deltaPercent, isNew: isNewDelta),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            const Text(
              'EGP ',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            Text(
              amountOnly,
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          todayBookingsCount == 0
              ? 'No bookings yet today'
              : '$todayBookingsCount '
                    '${todayBookingsCount == 1 ? 'booking' : 'bookings'} · '
                    'avg $avgFormatted',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        const Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            _LegendItem(color: AppColors.primary, label: 'This week'),
            SizedBox(width: 16),
            _LegendItem(color: AppColors.primaryTint, label: 'Last week'),
          ],
        ),
        const SizedBox(height: 6),
        LayoutBuilder(
          builder: (context, constraints) {
            return SizedBox(
              width: constraints.maxWidth,
              height: 140,
              child: CustomPaint(
                painter: _TwoWeekRevenuePainter(
                  thisWeekValues: thisWeekValues,
                  lastWeekValues: lastWeekValues,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 6),
        Row(
          children: weeklyBars
              .map(
                (day) => Expanded(
                  child: Center(
                    child: Text(
                      day.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: day.isToday
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              )
              .toList(growable: false),
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.percentChange, this.isNew = false});

  final int? percentChange;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    if (isNew) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.successSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'New',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.success,
          ),
        ),
      );
    }

    final value = percentChange!;
    final isNegative = value < 0;
    final bgColor = isNegative ? AppColors.dangerSoft : AppColors.successSoft;
    final fgColor = isNegative ? AppColors.danger : AppColors.success;
    final icon = isNegative
        ? Icons.keyboard_arrow_down_rounded
        : Icons.keyboard_arrow_up_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fgColor),
          const SizedBox(width: 2),
          Text(
            '${value.abs()}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _TwoWeekRevenuePainter extends CustomPainter {
  const _TwoWeekRevenuePainter({
    required this.thisWeekValues,
    required this.lastWeekValues,
  });

  static const double _verticalPadding = 12.0;
  static const double _strokeWidth = 2.0;
  static const double _dotRadius = 4.0;

  final List<int> thisWeekValues;
  final List<int> lastWeekValues;

  @override
  void paint(Canvas canvas, Size size) {
    final slotCount = math.max(thisWeekValues.length, lastWeekValues.length);
    if (slotCount == 0 || size.width <= 0 || size.height <= 0) return;

    final slotWidth = size.width / slotCount;
    final baselineY = size.height - _verticalPadding;
    final plotHeight = math.max(0.0, size.height - (_verticalPadding * 2));

    var maxValue = 0;
    for (final v in thisWeekValues) {
      if (v > maxValue) maxValue = v;
    }
    for (final v in lastWeekValues) {
      if (v > maxValue) maxValue = v;
    }

    final lastWeekPaint = Paint()
      ..color = AppColors.primaryTint
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    if (maxValue <= 0) {
      final flatPath = Path()
        ..moveTo(slotWidth * 0.5, baselineY)
        ..lineTo(slotWidth * (slotCount - 0.5), baselineY);
      canvas.drawPath(flatPath, lastWeekPaint);
      return;
    }

    Offset pointFor(int index, int value) {
      final x = slotWidth * (index + 0.5);
      final normalized = (value / maxValue).clamp(0.0, 1.0);
      final y = baselineY - (normalized * plotHeight);
      return Offset(x, y);
    }

    if (lastWeekValues.isNotEmpty) {
      final lastPath = Path();
      for (var i = 0; i < lastWeekValues.length; i++) {
        final pt = pointFor(i, lastWeekValues[i]);
        if (i == 0) {
          lastPath.moveTo(pt.dx, pt.dy);
        } else {
          lastPath.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(lastPath, lastWeekPaint);
    }

    if (thisWeekValues.isNotEmpty) {
      final thisWeekPaint = Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final dotPaint = Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.fill;

      final thisPath = Path();
      final points = <Offset>[];
      for (var i = 0; i < thisWeekValues.length; i++) {
        final pt = pointFor(i, thisWeekValues[i]);
        points.add(pt);
        if (i == 0) {
          thisPath.moveTo(pt.dx, pt.dy);
        } else {
          thisPath.lineTo(pt.dx, pt.dy);
        }
      }
      canvas.drawPath(thisPath, thisWeekPaint);
      for (final pt in points) {
        canvas.drawCircle(pt, _dotRadius, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TwoWeekRevenuePainter oldDelegate) {
    if (oldDelegate.thisWeekValues.length != thisWeekValues.length ||
        oldDelegate.lastWeekValues.length != lastWeekValues.length) {
      return true;
    }
    for (var i = 0; i < thisWeekValues.length; i++) {
      if (oldDelegate.thisWeekValues[i] != thisWeekValues[i]) return true;
    }
    for (var i = 0; i < lastWeekValues.length; i++) {
      if (oldDelegate.lastWeekValues[i] != lastWeekValues[i]) return true;
    }
    return false;
  }
}
