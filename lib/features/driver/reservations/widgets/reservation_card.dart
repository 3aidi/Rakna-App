import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/reservation_model.dart';

/// Card displaying a single driver reservation with status badge, space label,
/// time range, EGP total, and optional pre-start Cancel action.
class ReservationCard extends StatelessWidget {
  const ReservationCard({
    super.key,
    required this.reservation,
    required this.areaName,
    required this.spaceNumber,
    required this.isCancelling,
    this.displayStatus,
    this.onCancel,
  });

  final ReservationModel reservation;
  final String areaName;
  final String spaceNumber;
  final bool isCancelling;
  final ReservationStatus? displayStatus;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final badge = _statusStyle(displayStatus ?? reservation.status);

    return Container(
      key: Key('reservation_card_${reservation.id ?? ''}'),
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
                child: Text(
                  areaName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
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
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                BookingUtils.formatTimeRange(
                  reservation.startTime,
                  reservation.endTime,
                ),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                BookingUtils.formatEgp(reservation.totalPriceMinorUnits),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          if (onCancel != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppColors.surfaceSubtle),
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: Key('cancel_reservation_${reservation.id ?? ''}'),
                onPressed: isCancelling ? null : onCancel,
                child: isCancelling
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Cancel Reservation',
                        style: TextStyle(
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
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
          fill: const Color(0xFFECFDF5),
          text: const Color(0xFF047857),
        );
      case ReservationStatus.pending:
        return (
          label: 'Pending',
          fill: const Color(0xFFFEF3C7),
          text: const Color(0xFFB45309),
        );
      case ReservationStatus.cancelled:
        return (
          label: 'Cancelled',
          fill: const Color(0xFFFEF2F2),
          text: const Color(0xFFDC2626),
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
