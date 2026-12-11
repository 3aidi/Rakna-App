import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';

/// Sort options for the Admin Reservations table.
enum ReservationsSortOrder { newestFirst, oldestFirst }

/// Full-width summary strip card above the Reservations table displaying five
/// divider-separated metrics and a sort dropdown on the right.
class ReservationsSummaryStrip extends StatelessWidget {
  const ReservationsSummaryStrip({
    super.key,
    required this.activeCount,
    required this.upcomingCount,
    required this.completedCount,
    required this.revenueTodayMinorUnits,
    required this.avgStayLabel,
    required this.sortOrder,
    required this.onSortOrderChanged,
  });

  final int activeCount;
  final int upcomingCount;
  final int completedCount;
  final int revenueTodayMinorUnits;
  final String avgStayLabel;
  final ReservationsSortOrder sortOrder;
  final ValueChanged<ReservationsSortOrder> onSortOrderChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          _StatusMetricBlock(
            dotColor: AppColors.statusActive,
            label: 'Active',
            value: '$activeCount',
          ),
          const _StripDivider(),
          _StatusMetricBlock(
            dotColor: AppColors.primary,
            label: 'Upcoming',
            value: '$upcomingCount',
          ),
          const _StripDivider(),
          _StatusMetricBlock(
            dotColor: AppColors.statusCompleted,
            label: 'Completed',
            value: '$completedCount',
          ),
          const _StripDivider(),
          _StatusMetricBlock(
            label: 'Revenue today',
            value: BookingUtils.formatEgp(revenueTodayMinorUnits),
          ),
          const _StripDivider(),
          _StatusMetricBlock(label: 'Avg stay', value: avgStayLabel),
          const Spacer(),
          Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<ReservationsSortOrder>(
                value: sortOrder,
                isDense: true,
                icon: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
                items: const [
                  DropdownMenuItem(
                    value: ReservationsSortOrder.newestFirst,
                    child: Text('Newest first'),
                  ),
                  DropdownMenuItem(
                    value: ReservationsSortOrder.oldestFirst,
                    child: Text('Oldest first'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) onSortOrderChanged(value);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusMetricBlock extends StatelessWidget {
  const _StatusMetricBlock({
    this.dotColor,
    required this.label,
    required this.value,
  });

  final Color? dotColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dotColor != null) ...[
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _StripDivider extends StatelessWidget {
  const _StripDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 22,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      color: AppColors.cardBorder,
    );
  }
}
