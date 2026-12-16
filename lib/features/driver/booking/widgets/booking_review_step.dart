// Step 3 of the booking sheet: review before confirming.
// Display-only summary of the chosen area, space, window, and total;
// Confirm, Back, Close, and Change-space all call back into
// BookingBottomSheet, which owns the actual reservation write.
import 'package:material_ui/material_ui.dart';
import 'package:sliding_action_button/sliding_action_button.dart';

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
        // drag prevents accidental reservations, styled in Rakna
        // colors (tint track, solid brand-blue knob).
        _SlideToConfirmBooking(
          isConfirming: isConfirming,
          confirmError: confirmError,
          onConfirm: onConfirm,
        ),
      ],
    );
  }
}

/// Rakna-styled slide-to-confirm control for the Review step.
///
/// Wraps sliding_action_button with the app palette: light primary
/// tint track, solid brand-blue circular knob with white chevrons,
/// dark label. Completing the slide fires the same [onConfirm] the
/// old Confirm button used; the knob then shows a loader while the
/// reservation write is in flight. If confirming ends without
/// leaving this step (validation or repository failure), the
/// slider resets so the driver can slide again.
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
  State<_SlideToConfirmBooking> createState() =>
      _SlideToConfirmBookingState();
}

class _SlideToConfirmBookingState extends State<_SlideToConfirmBooking> {
  final SlideToActionController _controller = SlideToActionController();

  @override
  void didUpdateWidget(_SlideToConfirmBooking oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Confirming finished but we are still on Review: it failed
    // (success swaps in the Confirmed step and unmounts us), so
    // reset the knob for another attempt.
    if (oldWidget.isConfirming && !widget.isConfirming) {
      _controller.reset();
    }
  }

  void _handleSlideCompleted() {
    if (widget.isConfirming) {
      _controller.reset();
      return;
    }
    _controller.loading();
    widget.onConfirm();
    // Validation failures never flip isConfirming on; if an error
    // is showing next frame and nothing is in flight, reset so the
    // slider is not stuck in its loading state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.isConfirming && widget.confirmError != null) {
        _controller.reset();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final labelStyle = textTheme.titleSmall?.copyWith(
      fontSize: 15,
      fontWeight: FontWeight.w600,
      color: AppColors.textPrimary,
    );
    return SlideToActionButton(
      slideToActionController: _controller,
      slideActionButtonType:
          SlideActionButtonType.slideActionWithLoaderButton,
      slideButtonShape: SlideButtonShape.circle,
      initialSlidingActionLabel: 'Slide to confirm booking',
      finalSlidingActionLabel: '✓ Confirmed',
      initialSlidingActionLabelTextStyle: labelStyle,
      finalSlidingActionLabelTextStyle: labelStyle,
      enabledTrackDecoration:
          SlideTrackDecoration.fromColor(AppColors.primaryTint),
      disabledTrackDecoration:
          SlideTrackDecoration.fromColor(AppColors.primaryTint),
      thumbEnabledColor: AppColors.primary,
      thumbDisabledColor: AppColors.primary,
      thumbIcon: const Icon(
        Icons.keyboard_double_arrow_right,
        color: Colors.white,
        size: 26,
      ),
      loaderColor: Colors.white,
      height: 58,
      thumbSize: 52,
      isEnabled: !widget.isConfirming,
      onSlideActionCompleted: _handleSlideCompleted,
    );
  }
}
