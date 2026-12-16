// Overview KPI card for revenue: today's EGP total, average per booking,
// change versus last week, and a Saturday-to-Friday line chart comparing
// this week against last week (fl_chart).
// Money arrives in minor units (piastres) and is formatted only here.
import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';
import 'delta_pill.dart';

/// [isToday] marks where the "this week" line stops: future days are
/// absent from the chart rather than plotted as misleading zeros.
///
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

/// Revenue is attributed to the day a booking starts (local time) and
/// excludes cancelled bookings; the dashboard does that bucketing and
/// this card only renders the series it is handed.
///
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
      child: _buildContent(context),
    );
  }

  /// Loading, error-with-retry, or the headline figures plus chart.
  Widget _buildContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    if (isLoading) {
      return const StatusLoadingView(message: 'Loading revenue...');
    }

    if (errorMessage != null) {
      return StatusErrorView(message: errorMessage!, onRetry: onRetry);
    }

    final totalFormatted = BookingUtils.formatEgp(todayRevenueMinorUnits);
    // Split "EGP 1,250" so the currency renders smaller than the amount.
    final amountOnly = totalFormatted.startsWith('EGP ')
        ? totalFormatted.substring(4)
        : totalFormatted;
    // Average booking value today; guarded so a zero-booking day shows
    // the empty message instead of dividing by zero.
    final avgMinorUnits = todayBookingsCount > 0
        ? (todayRevenueMinorUnits / todayBookingsCount).round()
        : 0;
    final avgFormatted = BookingUtils.formatEgp(avgMinorUnits);

    // This week's line ends at today; last week's runs the full week,
    // which is what makes the dashed comparison readable mid-week.
    final todayIndex = weeklyBars.indexWhere((day) => day.isToday);
    final realizedEndIndex = todayIndex >= 0
        ? todayIndex
        : weeklyBars.length - 1;

    // Chart points convert piastres back to EGP (divide by 100) because
    // axis labels and tooltips speak whole pounds, not minor units.
    final thisWeekSpots = <FlSpot>[
      for (var i = 0; i <= realizedEndIndex && i < weeklyBars.length; i++)
        FlSpot(i.toDouble(), weeklyBars[i].revenueMinorUnits / 100.0),
    ];
    final lastWeekSpots = <FlSpot>[
      for (var i = 0; i < lastWeekValues.length; i++)
        FlSpot(i.toDouble(), lastWeekValues[i] / 100.0),
    ];

    // Scale the axis to the larger of the two weeks so neither line
    // clips, with a floor so an all-zero week still draws a sane grid.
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
            Text(
              "Today's revenue",
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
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
            Text(
              'EGP ',
              style: textTheme.titleMedium,
            ),
            Text(
              amountOnly,
              style: textTheme.displayMedium?.copyWith(letterSpacing: -0.5, fontFeatures: [FontFeature.tabularFigures()]),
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
          style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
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
                        style: textTheme.labelSmall?.copyWith(fontSize: 10.5, fontWeight: FontWeight.normal, color: AppColors.textHint, fontFeatures: [FontFeature.tabularFigures()]),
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
                          style: textTheme.labelSmall?.copyWith(
                            fontWeight: day.isToday
                                ? FontWeight.w700
                                : FontWeight.w400,
                            color: day.isToday
                                ? colors.primary
                                : colors.onSurfaceVariant,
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
                          textTheme.labelSmall!.copyWith(color: Colors.white),
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
              // Dashed grey = last week (reference), solid blue with a
              // soft fill = this week so far.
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

  /// Rounds the chart ceiling up to a clean gridline value (minimum 60,
  /// then multiples of 50) so axis labels stay round numbers.
  static double _niceMaxY(double rawMax) {
    if (rawMax <= 60) return 60;
    return ((rawMax / 50).ceil() * 50).toDouble();
  }
}

/// Chart legend entry: a dot for this week, a dash for last week,
/// mirroring how the two lines themselves are drawn.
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
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
          style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
        ),
      ],
    );
  }
}
