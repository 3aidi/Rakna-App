import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../data/models/reservation_model.dart';

/// Display classification used for Admin reservation status badges and filters.
enum DashboardBookingDisplayStatus { active, upcoming, completed, cancelled }

/// Classifies [reservation] relative to [nowUtc] into Active, Upcoming,
/// Completed, or Cancelled.
DashboardBookingDisplayStatus classifyAdminBookingStatus(
  ReservationModel reservation,
  DateTime nowUtc,
) {
  final effective = reservation.effectiveStatus(now: nowUtc);
  switch (effective) {
    case ReservationStatus.cancelled:
      return DashboardBookingDisplayStatus.cancelled;
    case ReservationStatus.completed:
      return DashboardBookingDisplayStatus.completed;
    case ReservationStatus.pending:
    case ReservationStatus.confirmed:
      if (reservation.startTime.isAfter(nowUtc)) {
        return DashboardBookingDisplayStatus.upcoming;
      }
      return DashboardBookingDisplayStatus.active;
  }
}

/// Shared status pill badge rendered in Admin Overview and Reservations views.
class BookingStatusPill extends StatelessWidget {
  const BookingStatusPill({super.key, required this.status});

  final DashboardBookingDisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ({String label, Color dot, Color fill, Color text}) style =
        switch (status) {
          DashboardBookingDisplayStatus.active => (
            label: 'Active',
            dot: AppColors.statusActive,
            fill: AppColors.successSoft,
            text: AppColors.success,
          ),
          DashboardBookingDisplayStatus.upcoming => (
            label: 'Upcoming',
            dot: AppColors.primary,
            fill: AppColors.primarySoft,
            text: AppColors.primary,
          ),
          DashboardBookingDisplayStatus.completed => (
            label: 'Completed',
            dot: AppColors.statusCompleted,
            fill: AppColors.surfaceSubtle,
            text: AppColors.textSecondary,
          ),
          DashboardBookingDisplayStatus.cancelled => (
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
