import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/space_model.dart';
import 'booking_sheet_widgets.dart';

/// Step 3 of the booking sheet: reservation summary, Pay at Parking method,
/// total EGP display, error banner, and Confirm action.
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
                    color: const Color(0xFFF9FAFB),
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
                        child: const Text(
                          'P',
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              area.name,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (area.address.trim().isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                area.address,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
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
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          space.spaceNumber,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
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
                const Text(
                  'Payment Method',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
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
                            const Text(
                              'Pay at Parking',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            Text(
                              'Pay $totalText at the gate on arrival',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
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
                    const Text(
                      'Total',
                      style: TextStyle(
                        fontSize: 15,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      totalText,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (confirmError != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('booking_confirm_error'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: BookingSheetColors.errorFill,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: BookingSheetColors.errorBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: BookingSheetColors.errorText,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            confirmError!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: BookingSheetColors.errorText,
                              fontWeight: FontWeight.w600,
                            ),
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
        BookingPrimaryButton(
          buttonKey: const Key('booking_confirm_button'),
          label: 'Confirm Reservation',
          isLoading: isConfirming,
          disabledAlpha: 0.6,
          onPressed: onConfirm,
        ),
      ],
    );
  }
}
