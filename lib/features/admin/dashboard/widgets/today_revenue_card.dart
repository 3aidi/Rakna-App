import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';

/// One day's bar in the Saturday-to-Friday weekly revenue chart.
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

/// Row 1 left card (2fr): Today's revenue total, average, delta, and
/// Container-only 7-day Sat–Fri bar chart.
class TodayRevenueCard extends StatelessWidget {
  const TodayRevenueCard({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.todayRevenueMinorUnits,
    required this.todayBookingsCount,
    required this.deltaPercent,
    required this.weeklyBars,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final int todayRevenueMinorUnits;
  final int todayBookingsCount;
  final int? deltaPercent;
  final List<DailyRevenueBar> weeklyBars;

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

    final hasAnyWeekRevenue = weeklyBars.any(
      (bar) => bar.revenueMinorUnits > 0,
    );
    final totalFormatted = BookingUtils.formatEgp(todayRevenueMinorUnits);
    final amountOnly = totalFormatted.startsWith('EGP ')
        ? totalFormatted.substring(4)
        : totalFormatted;
    final avgMinorUnits = todayBookingsCount > 0
        ? (todayRevenueMinorUnits / todayBookingsCount).round()
        : 0;
    final avgFormatted = BookingUtils.formatEgp(avgMinorUnits);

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
            if (deltaPercent != null) _DeltaPill(percentChange: deltaPercent!),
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
        const SizedBox(height: 20),
        if (!hasAnyWeekRevenue)
          const StatusEmptyView(
            icon: Icons.bar_chart_rounded,
            title: 'No bookings yet today',
            compact: true,
            padding: EdgeInsets.symmetric(vertical: 28),
          )
        else
          _WeeklyBarChart(bars: weeklyBars),
      ],
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.percentChange});

  final int percentChange;

  @override
  Widget build(BuildContext context) {
    final isNegative = percentChange < 0;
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
            '${percentChange.abs()}%',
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

class _WeeklyBarChart extends StatelessWidget {
  const _WeeklyBarChart({required this.bars});

  static const double _barWidth = 44.0;
  static const double _trackHeight = 98.0;
  static const double _minActiveBarHeight = 16.0;

  final List<DailyRevenueBar> bars;

  @override
  Widget build(BuildContext context) {
    final maxRevenue = bars.fold<int>(
      0,
      (prev, bar) => math.max(prev, bar.revenueMinorUnits),
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: bars
          .map((bar) {
            final ratio = maxRevenue > 0
                ? bar.revenueMinorUnits / maxRevenue
                : 0.0;
            final barHeight = bar.revenueMinorUnits <= 0
                ? 0.0
                : math.max(_minActiveBarHeight, ratio * _trackHeight);

            return Tooltip(
              message:
                  '${bar.label}: ${BookingUtils.formatEgp(bar.revenueMinorUnits)}',
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: _barWidth,
                    height: _trackHeight,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    alignment: Alignment.bottomCenter,
                    child: barHeight > 0
                        ? Container(
                            width: _barWidth,
                            height: barHeight,
                            decoration: BoxDecoration(
                              color: bar.isToday
                                  ? AppColors.primary
                                  : AppColors.primaryTint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    bar.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: bar.isToday
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: bar.isToday
                          ? AppColors.primary
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            );
          })
          .toList(growable: false),
    );
  }
}
