import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/models/space_model.dart';
import 'booking_sheet_widgets.dart';

/// Step 4 of the booking sheet: confirmed reservation receipt and shortcut to
/// My Bookings.
class BookingConfirmedStep extends StatelessWidget {
  const BookingConfirmedStep({
    super.key,
    required this.area,
    required this.space,
    required this.reservation,
    required this.onViewBookings,
    required this.onClose,
  });

  final AreaModel area;
  final SpaceModel space;
  final ReservationModel reservation;
  final VoidCallback onViewBookings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final totalText = BookingUtils.formatEgp(reservation.totalPriceMinorUnits);
    final durationHours = reservation.endTime
        .difference(reservation.startTime)
        .inHours;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: BookingCircleIconButton(
            key: const Key('booking_done_close_button'),
            icon: Icons.close,
            onTap: onClose,
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 64,
                    height: 64,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      color: AppColors.primary,
                      size: 34,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Booking Confirmed',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Your space is held for you. Pay $totalText at the gate when you arrive.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        'RESERVATION REFERENCE',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reservation.id ?? '-',
                        key: const Key('booking_confirmed_reference'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      BookingDetailRow(label: 'Parking area', value: area.name),
                      BookingDetailRow(
                        label: 'Space',
                        value: space.spaceNumber,
                      ),
                      BookingDetailRow(
                        label: 'Date',
                        value: BookingUtils.formatFullDate(
                          reservation.startTime,
                        ),
                      ),
                      BookingDetailRow(
                        label: 'Time',
                        value: BookingUtils.formatTimeRange(
                          reservation.startTime,
                          reservation.endTime,
                        ),
                      ),
                      BookingDetailRow(
                        label: 'Duration',
                        value: BookingUtils.formatDuration(durationHours),
                      ),
                      BookingDetailRow(label: 'Total', value: totalText),
                      const BookingDetailRow(
                        label: 'Payment',
                        value: 'Pay at Parking',
                        showDivider: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        BookingPrimaryButton(
          buttonKey: const Key('booking_view_my_bookings_button'),
          label: 'View My Bookings',
          onPressed: onViewBookings,
        ),
      ],
    );
  }
}
