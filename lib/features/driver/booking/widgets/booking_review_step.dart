// Step 3 of the booking sheet: review before confirming.
// Display-only summary of the chosen area, space, window, and total;
// Confirm, Back, Close, and Change-space all call back into
// BookingBottomSheet, which owns the actual reservation write.
import 'package:flutter/services.dart';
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

/// Hand-rolled slide-to-confirm: brand-blue fill grows behind the
/// knob as the driver drags and the label fades. Past 85% it snaps
/// home, buzzes, spins, and fires [onConfirm]; a failure while still
/// on Review resets it for another attempt.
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

class _SlideToConfirmBookingState extends State<_SlideToConfirmBooking>
    with SingleTickerProviderStateMixin {
  static const double _trackHeight = 58;
  static const double _knobSize = 52;
  static const double _inset = 3;
  static const double _confirmThreshold = 0.85;

  late final AnimationController _snapController;
  Animation<double>? _snapAnimation;

  double _progress = 0; // Knob position, 0 (start) to 1 (end).
  bool _completed = false; // Locks drag + shows spinner once fired.

  @override
  void initState() {
    super.initState();
    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..addListener(() {
        final animation = _snapAnimation;
        if (animation != null) {
          setState(() => _progress = animation.value);
        }
      });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(_SlideToConfirmBooking oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Still on Review after confirming = failure (success unmounts
    // us), so slide the knob home for another attempt.
    if (oldWidget.isConfirming && !widget.isConfirming && _completed) {
      _reset();
    }
  }

  bool get _locked => _completed || widget.isConfirming;

  void _animateTo(double target) {
    _snapAnimation = Tween<double>(begin: _progress, end: target).animate(
      CurvedAnimation(parent: _snapController, curve: Curves.easeOutCubic),
    );
    _snapController.forward(from: 0);
  }

  void _reset() {
    setState(() => _completed = false);
    _animateTo(0);
  }

  void _complete() {
    setState(() => _completed = true);
    _animateTo(1);
    HapticFeedback.mediumImpact();
    widget.onConfirm();
    // Validation failures never flip isConfirming on; reset next
    // frame if an error shows and nothing is in flight.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !widget.isConfirming && widget.confirmError != null) {
        _reset();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final travel = constraints.maxWidth - _knobSize - (_inset * 2);
        final knobLeft = _inset + (_progress * travel);
        // Fill reaches the knob's right edge: blue grows with drag.
        final fillWidth = knobLeft + _knobSize;
        final labelOpacity = (1 - (_progress * 1.6)).clamp(0.0, 1.0);

        return Semantics(
          button: true,
          label: 'Slide to confirm booking',
          onTap: _locked ? null : _complete,
          child: GestureDetector(
            onHorizontalDragStart: (_) {
              if (!_locked) _snapController.stop();
            },
            onHorizontalDragUpdate: (details) {
              if (_locked || travel <= 0) return;
              setState(() {
                _progress =
                    (_progress + (details.delta.dx / travel)).clamp(0.0, 1.0);
              });
            },
            onHorizontalDragEnd: (_) {
              if (_locked) return;
              if (_progress >= _confirmThreshold) {
                _complete();
              } else {
                _animateTo(0);
              }
            },
            onHorizontalDragCancel: () {
              if (!_locked) _animateTo(0);
            },
            child: Container(
              height: _trackHeight,
              decoration: BoxDecoration(
                color: AppColors.primaryTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Stack(
                  children: [
                    // Growing brand-blue fill behind the knob.
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      width: fillWidth,
                      child: const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              AppColors.primaryDark,
                              AppColors.primary,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Center(
                      child: Opacity(
                        opacity: labelOpacity,
                        child: Text(
                          'Slide to confirm booking',
                          style: textTheme.titleSmall?.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: knobLeft,
                      top: _inset,
                      child: Container(
                        width: _knobSize,
                        height: _knobSize,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.35),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        alignment: Alignment.center,
                        child: _completed
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.keyboard_double_arrow_right,
                                color: Colors.white,
                                size: 26,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
