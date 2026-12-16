// Overview KPI card for today's booking volume: total, split by status,
// change versus yesterday, and the day's peak booking hour.
// All numbers are computed by the dashboard screen and passed in.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/status_views.dart';
import 'delta_pill.dart';

/// Counts exclude cancelled bookings. Active means running at load time,
/// Upcoming starts later today, Completed already ended; the three sum
/// to the headline total.
///
/// Row 1 right card (1fr): Today's bookings total, status split, and peak hour.
class TodayBookingsCard extends StatelessWidget {
  const TodayBookingsCard({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.totalCount,
    required this.activeCount,
    required this.completedCount,
    required this.upcomingCount,
    required this.deltaPercent,
    this.isNewDelta = false,
    required this.peakHourRange,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final int totalCount;
  final int activeCount;
  final int completedCount;
  final int upcomingCount;
  final int? deltaPercent;
  final bool isNewDelta;
  final String? peakHourRange;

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

  /// Loading, error-with-retry, or data; a zero-booking day swaps the
  /// status split for an empty message but keeps the peak-hour row.
  Widget _buildContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    if (isLoading) {
      return const StatusLoadingView(message: 'Loading bookings...');
    }

    if (errorMessage != null) {
      return StatusErrorView(message: errorMessage!, onRetry: onRetry);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              "Today's bookings",
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
            ),
            const Spacer(),
            if (isNewDelta || deltaPercent != null)
              DeltaPill(
                percentChange: deltaPercent,
                isNew: isNewDelta,
                comparisonSuffix: 'vs yesterday',
              ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '$totalCount',
          style: textTheme.displayMedium?.copyWith(letterSpacing: -0.5, fontFeatures: [FontFeature.tabularFigures()]),
        ),
        const SizedBox(height: 14),
        if (totalCount == 0)
          const StatusEmptyView(
            icon: LucideIcons300.calendar,
            title: 'No bookings yet today',
            compact: true,
            padding: EdgeInsets.symmetric(vertical: 16),
          )
        else ...[
          _BookingSplitRow(
            dotColor: AppColors.statusActive,
            label: 'Active',
            count: activeCount,
          ),
          const SizedBox(height: 10),
          _BookingSplitRow(
            dotColor: AppColors.statusCompleted,
            label: 'Completed',
            count: completedCount,
          ),
          const SizedBox(height: 10),
          _BookingSplitRow(
            dotColor: AppColors.primary,
            label: 'Upcoming',
            count: upcomingCount,
          ),
        ],
        const Spacer(),
        const SizedBox(height: 12),
        const Divider(height: 1, color: AppColors.cardBorder),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: AppColors.surfaceLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Text(
                'Peak hour',
                style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              const Spacer(),
              Text(
                peakHourRange ?? '—',
                style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One status line in the split: colored dot, label, right-aligned count.
/// Dot colors match the status pills used in the booking tables.
class _BookingSplitRow extends StatelessWidget {
  const _BookingSplitRow({
    required this.dotColor,
    required this.label,
    required this.count,
  });

  final Color dotColor;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Text(
          label,
          style: textTheme.bodySmall?.copyWith(fontSize: 13.5, color: colors.onSurfaceVariant),
        ),
        const Spacer(),
        Text(
          '$count',
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
