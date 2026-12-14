import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/reservation_model.dart';

/// Card displaying a single driver reservation with status badge, space label,
/// time range, EGP total, Pay-at-Parking cue, and optional Cancel action.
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
    final badge = _statusStyle(displayStatus ?? reservation.status);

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
                      style: const TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if ((areaAddress ?? '').trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        areaAddress!.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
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
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: badge.text,
                  ),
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
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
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
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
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
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                BookingUtils.formatEgp(reservation.totalPriceMinorUnits),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: AppColors.surfaceSubtle),
          const SizedBox(height: 8),
          Row(
            children: [
              const Text(
                'Pay at parking',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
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
                      : const Text(
                          'Cancel Reservation',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.danger,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
            ],
          ),
        ],
      ),
    );
  }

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
