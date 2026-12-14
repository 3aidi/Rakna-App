import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';
import 'delta_pill.dart';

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
/// and two-week comparison line chart powered by fl_chart.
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
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: _buildContent(),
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

    final todayIndex = weeklyBars.indexWhere((day) => day.isToday);
    final realizedEndIndex = todayIndex >= 0
        ? todayIndex
        : weeklyBars.length - 1;

    final thisWeekSpots = <FlSpot>[
      for (var i = 0; i <= realizedEndIndex && i < weeklyBars.length; i++)
        FlSpot(i.toDouble(), weeklyBars[i].revenueMinorUnits / 100.0),
    ];
    final lastWeekSpots = <FlSpot>[
      for (var i = 0; i < lastWeekValues.length; i++)
        FlSpot(i.toDouble(), lastWeekValues[i] / 100.0),
    ];

    var maxEgp = 10.0;
    for (final spot in thisWeekSpots) {
      maxEgp = math.max(maxEgp, spot.y);
    }
    for (final spot in lastWeekSpots) {
      maxEgp = math.max(maxEgp, spot.y);
    }
    final chartMaxY = _niceMaxY(maxEgp);
    final yInterval = chartMaxY / 2;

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
              DeltaPill(
                percentChange: deltaPercent,
                isNew: isNewDelta,
                comparisonSuffix: 'vs last wk',
              ),
          ],
        ),
        const SizedBox(height: 6),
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
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                letterSpacing: -0.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            const _LegendItem(color: AppColors.primary, label: 'This week'),
            const SizedBox(width: 14),
            const _LegendItem(
              color: Color(0xFF94A3B8),
              label: 'Last week',
              dashed: true,
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          todayBookingsCount == 0
              ? 'No bookings yet today'
              : '$todayBookingsCount '
                    '${todayBookingsCount == 1 ? 'booking' : 'bookings'} · '
                    'avg $avgFormatted',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 122,
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: math.max(0, weeklyBars.length - 1).toDouble(),
              minY: 0,
              maxY: chartMaxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: yInterval,
                getDrawingHorizontalLine: (_) => const FlLine(
                  color: AppColors.surfaceSubtle,
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 44,
                    interval: yInterval,
                    getTitlesWidget: (value, meta) => Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Text(
                        'EGP ${value.round()}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textHint,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: 1,
                    getTitlesWidget: (value, meta) {
                      final idx = value.round();
                      if (idx < 0 || idx >= weeklyBars.length) {
                        return const SizedBox.shrink();
                      }
                      final day = weeklyBars[idx];
                      return Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          day.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: day.isToday
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: day.isToday
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (_) => AppColors.textPrimary,
                  getTooltipItems: (spots) => spots
                      .map(
                        (s) => LineTooltipItem(
                          'EGP ${s.y.round()}',
                          const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              lineBarsData: [
                if (lastWeekSpots.isNotEmpty)
                  LineChartBarData(
                    spots: lastWeekSpots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: const Color(0xFF94A3B8),
                    barWidth: 2,
                    dashArray: const [5, 4],
                    dotData: const FlDotData(show: false),
                  ),
                if (thisWeekSpots.isNotEmpty)
                  LineChartBarData(
                    spots: thisWeekSpots,
                    isCurved: true,
                    preventCurveOverShooting: true,
                    color: AppColors.primary,
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          AppColors.primary.withValues(alpha: 0.16),
                          AppColors.primary.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 3.5,
                        color: AppColors.primary,
                        strokeWidth: 1.5,
                        strokeColor: Colors.white,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static double _niceMaxY(double rawMax) {
    if (rawMax <= 60) return 60;
    return ((rawMax / 50).ceil() * 50).toDouble();
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({
    required this.color,
    required this.label,
    this.dashed = false,
  });

  final Color color;
  final String label;
  final bool dashed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: dashed ? 12 : 8,
          height: dashed ? 2 : 8,
          decoration: BoxDecoration(
            color: color,
            shape: dashed ? BoxShape.rectangle : BoxShape.circle,
            borderRadius: dashed ? BorderRadius.circular(1) : null,
          ),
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
