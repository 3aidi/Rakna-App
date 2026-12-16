// Step 4 of the booking sheet: the confirmation receipt.
// Display-only; the reservation already exists in Firestore when
// this shows. The driver reads the reference and total here, then
// either jumps to My Bookings or closes back to the map. A short
// confetti burst (confetti package) celebrates the confirmation;
// it is purely decorative and never blocks taps.
import 'package:confetti/confetti.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../../../data/models/space_model.dart';
import 'booking_sheet_widgets.dart';

/// Step 4 of the booking sheet: confirmed reservation receipt and shortcut to
/// My Bookings.
/// Shows the success check, the reservation reference (the Firestore
/// document id, quoted at the gate), and the booked area, space,
/// date, time, duration, and total. Payment is Pay at Parking, so
/// the receipt states the amount due on arrival, not a charge.
class BookingConfirmedStep extends StatefulWidget {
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
  State<BookingConfirmedStep> createState() => _BookingConfirmedStepState();
}

class _BookingConfirmedStepState extends State<BookingConfirmedStep> {
  // One celebratory burst when the receipt appears; the controller
  // stops on its own after the duration and is disposed with the step.
  late final ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController =
        ConfettiController(duration: const Duration(seconds: 3));
    _confettiController.play();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final totalText = BookingUtils.formatEgp(widget.reservation.totalPriceMinorUnits);
    final durationHours = widget.reservation.endTime
        .difference(widget.reservation.startTime)
        .inHours;

    return Stack(
      children: [
        Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: BookingCircleIconButton(
            icon: Icons.close,
            onTap: widget.onClose,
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
                Text(
                  'Booking Confirmed',
                  textAlign: TextAlign.center,
                  style: textTheme.headlineMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Your space is held for you. Pay $totalText at the gate when you arrive.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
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
                      Text(
                        'RESERVATION REFERENCE',
                        style: textTheme.labelSmall?.copyWith(fontSize: 10.5, fontWeight: FontWeight.w700, color: colors.onSurfaceVariant, letterSpacing: 0.8),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.reservation.id ?? '-',
                        style: textTheme.titleMedium?.copyWith(color: colors.primary),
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
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      BookingDetailRow(label: 'Parking area', value: widget.area.name),
                      BookingDetailRow(
                        label: 'Space',
                        value: widget.space.spaceNumber,
                      ),
                      BookingDetailRow(
                        label: 'Date',
                        value: BookingUtils.formatFullDate(
                          widget.reservation.startTime,
                        ),
                      ),
                      BookingDetailRow(
                        label: 'Time',
                        value: BookingUtils.formatTimeRange(
                          widget.reservation.startTime,
                          widget.reservation.endTime,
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
          onPressed: widget.onViewBookings,
        ),
      ],
        ),
        // Confetti rains from the top centre over the receipt.
        // IgnorePointer keeps every button tappable underneath.
        Align(
          alignment: Alignment.topCenter,
          child: IgnorePointer(
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              numberOfParticles: 24,
              emissionFrequency: 0.04,
              gravity: 0.25,
              colors: const [
                AppColors.primary,
                AppColors.successAccent,
                Colors.amber,
              ],
            ),
          ),
        ),
      ],
    );
  }
}
