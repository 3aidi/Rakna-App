import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/status_views.dart';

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
            const Text(
              "Today's bookings",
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
        Text(
          '$totalCount',
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 18),
        if (totalCount == 0)
          const StatusEmptyView(
            icon: Icons.calendar_today_outlined,
            title: 'No bookings yet today',
            compact: true,
            padding: EdgeInsets.symmetric(vertical: 20),
          )
        else ...[
          _BookingSplitRow(
            dotColor: AppColors.statusActive,
            label: 'Active',
            count: activeCount,
          ),
          const SizedBox(height: 12),
          _BookingSplitRow(
            dotColor: AppColors.statusCompleted,
            label: 'Completed',
            count: completedCount,
          ),
          const SizedBox(height: 12),
          _BookingSplitRow(
            dotColor: AppColors.primary,
            label: 'Upcoming',
            count: upcomingCount,
          ),
        ],
        const SizedBox(height: 16),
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
              const Text(
                'Peak hour',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const Spacer(),
              Text(
                peakHourRange ?? '—',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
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
          style: const TextStyle(
            fontSize: 13.5,
            color: AppColors.textSecondary,
          ),
        ),
        const Spacer(),
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
