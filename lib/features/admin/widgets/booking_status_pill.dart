import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/booking_utils.dart';

export '../../../core/utils/booking_utils.dart'
    show BookingDisplayStatus, classifyBookingStatus;

/// Shared status pill badge rendered in Admin Overview and Reservations views.
class BookingStatusPill extends StatelessWidget {
  const BookingStatusPill({super.key, required this.status});

  final BookingDisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ({String label, Color dot, Color fill, Color text}) style =
        switch (status) {
          BookingDisplayStatus.active => (
            label: 'Active',
            dot: AppColors.statusActive,
            fill: AppColors.successSoft,
            text: AppColors.success,
          ),
          BookingDisplayStatus.upcoming => (
            label: 'Upcoming',
            dot: AppColors.primary,
            fill: AppColors.primarySoft,
            text: AppColors.primary,
          ),
          BookingDisplayStatus.completed => (
            label: 'Completed',
            dot: AppColors.statusCompleted,
            fill: AppColors.surfaceSubtle,
            text: AppColors.textSecondary,
          ),
          BookingDisplayStatus.cancelled => (
            label: 'Cancelled',
            dot: AppColors.danger,
            fill: AppColors.dangerSoft,
            text: AppColors.danger,
          ),
        };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: style.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            style.label,
            style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: style.text),
          ),
        ],
      ),
    );
  }
}
