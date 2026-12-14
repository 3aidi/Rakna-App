import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/primary_button.dart';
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
                    decoration: AppDecorations.primarySoftCircle,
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
                  style: AppTextStyles.s22BoldPrimary,
                ),
                const SizedBox(height: 6),
                Text(
                  'Your space is held for you. Pay $totalText at the gate when you arrive.',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.s13Secondary,
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: AppDecorations.surfaceSubtle14,
                  child: Column(
                    children: [
                      const Text(
                        'RESERVATION REFERENCE',
                        style: AppTextStyles.s105w700SecondaryLs08,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        reservation.id ?? '-',
                        style: AppTextStyles.s16BoldBrand,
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
                  decoration: AppDecorations.surfaceLight14Border,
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
        PrimaryButton(
          label: 'View My Bookings',
          onPressed: onViewBookings,
        ),
      ],
    );
  }
}
