// Step 3 of the booking sheet: review before confirming.
// Display-only summary of the chosen area, space, window, and total;
// Confirm, Back, Close, and Change-space all call back into
// BookingBottomSheet, which owns the actual reservation write.
import 'package:action_slider/action_slider.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/space_model.dart';
import 'booking_sheet_widgets.dart';

/// Step 3 of the booking sheet: reservation summary, Pay at Parking method,
/// total EGP display, error banner, and Confirm action.
/// The driver checks date, start/end, duration, hourly rate, and
/// space (tappable to change it), sees Pay at Parking as the payment
/// method, and confirms. While confirming, Back/Close/Change lock so
/// the sheet cannot change underneath the in-flight write, and a
/// failure (e.g. the space was just taken) shows as an error banner
/// above the Confirm button instead of leaving this step.
class BookingReviewStep extends StatelessWidget {
  const BookingReviewStep({
    super.key,
    required this.area,
    required this.space,
    required this.startLocal,
    required this.endLocal,
    required this.durationHours,
    required this.totalMinorUnits,
    required this.isConfirming,
    required this.confirmError,
    required this.onChangeSpace,
    required this.onConfirm,
    required this.onBack,
    required this.onClose,
  });

  final AreaModel area;
  final SpaceModel space;
  final DateTime startLocal;
  final DateTime endLocal;
  final int durationHours;
  final int totalMinorUnits;
  final bool isConfirming;
  final String? confirmError;
  final VoidCallback onChangeSpace;
  final VoidCallback onConfirm;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final crossesMidnight = BookingUtils.crossesMidnight(startLocal, endLocal);
    final totalText = BookingUtils.formatEgp(totalMinorUnits);
    final hourlyRateText = BookingUtils.formatEgp(area.hourlyRateMinorUnits);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BookingSheetHeader(
          title: 'Review Reservation',
          subtitle: 'Check the details before you confirm.',
          onBack: isConfirming ? null : onBack,
          onClose: isConfirming ? null : onClose,
        ),
        const SizedBox(height: 12),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceLight,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'P',
                          style: textTheme.titleMedium?.copyWith(color: colors.primary),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              area.name,
                              style: textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                            if (area.address.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                area.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          space.spaceNumber,
                          style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                BookingDetailRow(
                  label: 'Date',
                  value: BookingUtils.formatFullDate(startLocal),
                ),
                BookingDetailRow(
                  label: 'Start time',
                  value: BookingUtils.formatTime24h(startLocal),
                ),
                // Overnight bookings name the end date too, so an end
                // time smaller than the start does not look like a typo.
                BookingDetailRow(
                  label: 'End time',
                  value: crossesMidnight
                      ? '${BookingUtils.formatTime24h(endLocal)} (${BookingUtils.formatShortDate(endLocal)})'
                      : BookingUtils.formatTime24h(endLocal),
                ),
                BookingDetailRow(
                  label: 'Duration',
                  value: BookingUtils.formatDuration(durationHours),
                ),
                BookingDetailRow(label: 'Hourly rate', value: hourlyRateText),
                BookingDetailRow(
                  label: 'Space',
                  value: '${space.spaceNumber} · Change',
                  valueColor: AppColors.primary,
                  onValueTap: isConfirming ? null : onChangeSpace,
                ),
                const SizedBox(height: 14),
                Text(
                  'Payment Method',
                  style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.primary, width: 1.5),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.payments_outlined,
                        color: AppColors.primary,
                        size: 22,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Pay at Parking',
                              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            Text(
                              'Pay $totalText at the gate on arrival',
                              style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.check_circle,
                        color: AppColors.primary,
                        size: 22,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: textTheme.bodyMedium?.copyWith(fontSize: 15, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
                    ),
                    Text(
                      totalText,
                      style: textTheme.headlineSmall,
                    ),
                  ],
                ),
                if (confirmError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.dangerBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            confirmError!,
                            style: textTheme.labelMedium?.copyWith(color: colors.error),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Slide-to-confirm instead of a tap button: the deliberate
        // drag prevents accidental reservations. Stretch style:
        // brand-blue fill stretches behind the white rolling knob.
        _SlideToConfirmBooking(
          isConfirming: isConfirming,
          confirmError: confirmError,
          onConfirm: onConfirm,
        ),
      ],
    );
  }
}

/// Slide-to-confirm via action_slider (stretch + rolling icon):
/// the blue fill stretches behind the white knob like a snake.
/// Controller mirrors the parent state: loading during the write,
/// success on confirm, failure + reset so a failed booking can be
/// retried by sliding again.
class _SlideToConfirmBooking extends StatefulWidget {
  const _SlideToConfirmBooking({
    required this.isConfirming,
    required this.confirmError,
    required this.onConfirm,
  });
  final bool isConfirming;
  final String? confirmError;
  final VoidCallback onConfirm;
  @override
  State<_SlideToConfirmBooking> createState() => _SlideState();
}

class _SlideState extends State<_SlideToConfirmBooking> {
  final _controller = ActionSliderController();

  @override
  void didUpdateWidget(_SlideToConfirmBooking old) {
    super.didUpdateWidget(old);
    if (old.isConfirming && !widget.isConfirming) {
      if (widget.confirmError != null) {
        _controller.failure();
        Future.delayed(const Duration(milliseconds: 900), _controller.reset);
      } else {
        _controller.success();
      }
    }
  }

  Future<void> _action(ActionSliderController controller) async {
    controller.loading();
    widget.onConfirm();
    // Validation failures never flip isConfirming; reset next frame
    // so the knob does not spin forever.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.isConfirming && widget.confirmError != null) {
        controller.failure();
        Future.delayed(const Duration(milliseconds: 900), controller.reset);
      }
    });
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ActionSlider.standard(
      controller: _controller,
      sliderBehavior: SliderBehavior.stretch,
      iconAnimation: SliderIconAnimation.roll,
      width: constraints.maxWidth,
      height: 58,
      style: SliderStyle(
        backgroundColor: AppColors.primaryTint,
        toggleColor: AppColors.primary,
        borderRadius: BorderRadius.circular(999),
      ),
      icon: Container(
        width: 46,
        height: 46,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.keyboard_double_arrow_right,
          color: AppColors.primary,
        ),
      ),
      action: widget.isConfirming ? null : _action,
      child: const Text(
        'Slide to confirm booking',
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
