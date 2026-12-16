// Colored status badge (dot plus label) shown on every booking row in
// the admin tables: green Active, blue Upcoming, grey Completed,
// red Cancelled. Colors come from the shared AppColors palette.
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/booking_utils.dart';

// Re-exported so admin files get the status type and its classifier from
// this one import, next to the pill that renders them. The classifier
// derives status from booking times versus now; it is never stored.
export '../../../core/utils/booking_utils.dart'
    show BookingDisplayStatus, classifyBookingStatus;

/// Purely presentational: callers pass the already-classified status.
/// Active means the booking is running now, Upcoming that it starts
/// later, Completed that it ended, Cancelled that the driver cancelled.
///
/// Shared status pill badge rendered in Admin Overview and Reservations views.
class BookingStatusPill extends StatelessWidget {
  const BookingStatusPill({super.key, required this.status});

  final BookingDisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    // Exhaustive switch over the status enum: adding a status anywhere
    // forces a matching pill style here at compile time.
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
