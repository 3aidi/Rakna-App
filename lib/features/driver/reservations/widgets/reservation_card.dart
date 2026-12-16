// One reservation card in My Bookings.
// Display-only: MyBookingsView resolves the area name and space
// number and decides whether Cancel is offered; this card just
// presents them and reports the cancel tap.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/reservation_model.dart';

/// Card displaying a single driver reservation with status badge, space label,
/// time range, EGP total, Pay-at-Parking cue, and optional Cancel action.
/// Area name/address, status pill, space chip, date, time range,
/// EGP total, and "Pay at parking", with a Cancel action when
/// [onCancel] is given (upcoming bookings only). While cancelling,
/// the action becomes a spinner so it cannot be tapped twice.
class ReservationCard extends StatelessWidget {
  const ReservationCard({
    super.key,
    required this.reservation,
    required this.areaName,
    this.areaAddress,
    required this.spaceNumber,
    required this.isCancelling,
    this.displayStatus,
    this.onCancel,
  });

  final ReservationModel reservation;
  final String areaName;
  final String? areaAddress;
  final String spaceNumber;
  final bool isCancelling;
  final ReservationStatus? displayStatus;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // A booking running right now (start <= now < end) shows a
    // green "Active" pill instead of its stored status, so the
    // driver can tell at a glance which reservation they are in.
    // Otherwise the effective status (a confirmed booking past its
    // end reads Completed) decides the pill.
    final badge =
        classifyBookingStatus(reservation, DateTime.now().toUtc()) ==
            BookingDisplayStatus.active
        ? (
            label: 'Active',
            fill: AppColors.successSoft,
            text: AppColors.success,
          )
        : _statusStyle(displayStatus ?? reservation.status);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      areaName,
                      style: textTheme.titleMedium?.copyWith(fontSize: 16.5),
                    ),
                    if ((areaAddress ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        areaAddress!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onSurfaceVariant),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: badge.fill,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  badge.label,
                  style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.bold, color: badge.text),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Space $spaceNumber',
                  style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.bold, color: colors.primary),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons300.calendar,
                      size: 13.5,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text(
                        BookingUtils.formatFullDate(reservation.startTime),
                        style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    const Icon(
                      LucideIcons300.clock,
                      size: 13.5,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        BookingUtils.formatTimeRange12h(
                          reservation.startTime,
                          reservation.endTime,
                        ),
                        style: textTheme.labelLarge?.copyWith(fontFeatures: [FontFeature.tabularFigures()]),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                BookingUtils.formatEgp(reservation.totalPriceMinorUnits),
                style: textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.bold, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.surfaceSubtle),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                'Pay at parking',
                style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
              ),
              const Spacer(),
              if (onCancel != null)
                TextButton(
                  onPressed: isCancelling ? null : onCancel,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: isCancelling
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          'Cancel Reservation',
                          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: colors.error),
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Pill label and colors per stored/effective status: Confirmed
  /// green, Pending amber, Cancelled red, Completed grey.
  ({String label, Color fill, Color text}) _statusStyle(
    ReservationStatus status,
  ) {
    switch (status) {
      case ReservationStatus.confirmed:
        return (
          label: 'Confirmed',
          fill: AppColors.successSoft,
          text: AppColors.success,
        );
      case ReservationStatus.pending:
        return (
          label: 'Pending',
          fill: AppColors.warningSoft,
          text: AppColors.warning,
        );
      case ReservationStatus.cancelled:
        return (
          label: 'Cancelled',
          fill: AppColors.dangerSoft,
          text: AppColors.danger,
        );
      case ReservationStatus.completed:
        return (
          label: 'Completed',
          fill: AppColors.surfaceSubtle,
          text: AppColors.textSecondary,
        );
    }
  }
}
