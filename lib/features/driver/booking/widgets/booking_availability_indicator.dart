// Availability badge for step 1 of the driver booking sheet.
// Pure display: BookingBottomSheet runs the Firestore availability
// check and passes the result in; this file only turns that state
// into the colored banner the driver reads before picking a space.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../data/repositories/reservation_repository.dart';

/// Live availability badge for the booking time step.
/// Shows one state at a time, in priority order: checking (spinner),
/// check failed (error text), no free spaces, or "X of Y spaces
/// available". Before the first check returns it renders nothing, so
/// the sheet never flashes an empty or guessed banner.
class BookingAvailabilityIndicator extends StatelessWidget {
  const BookingAvailabilityIndicator({
    super.key,
    required this.isCheckingAvailability,
    required this.availability,
    required this.availabilityError,
    required this.startHHmm,
    required this.endHHmm,
    required this.crossesMidnight,
    this.embedded = false,
  });

  final bool isCheckingAvailability;
  final SpaceAvailabilitySnapshot? availability;
  final String? availabilityError;
  final String startHHmm;
  final String endHHmm;
  final bool crossesMidnight;

  /// True when rendered inside the summary card: drops this
  /// badge's own background/border/padding so the merged card
  /// reads as one surface instead of a card inside a card.
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // Overnight windows label the end (+1d) so 23:00 - 01:00 does not
    // read as ending before it starts.
    final rangeText = crossesMidnight
        ? '$startHHmm – $endHHmm (+1d)'
        : '$startHHmm – $endHHmm';

    if (isCheckingAvailability) {
      return Container(
        padding: embedded
            ? const EdgeInsets.symmetric(vertical: 2)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: embedded
            ? null
            : BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Checking availability...',
                style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }

    if (availabilityError != null) {
      return Container(
        padding: embedded
            ? const EdgeInsets.symmetric(vertical: 2)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: embedded
            ? null
            : BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.dangerBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, size: 16, color: AppColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                availabilityError!,
                style: textTheme.labelMedium?.copyWith(color: colors.error),
              ),
            ),
          ],
        ),
      );
    }

    // No result and no error yet: stay invisible instead of guessing.
    final snapshot = availability;
    if (snapshot == null) {
      return const SizedBox.shrink();
    }

    if (!snapshot.hasAvailableSpaces) {
      return Container(
        padding: embedded
            ? const EdgeInsets.symmetric(vertical: 2)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: embedded
            ? null
            : BoxDecoration(
          color: AppColors.dangerSoft,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.dangerBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.event_busy, size: 16, color: AppColors.danger),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'No spaces available',
                style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: colors.error),
              ),
            ),
            Text(
              rangeText,
              style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: colors.error),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: embedded
            ? const EdgeInsets.symmetric(vertical: 2)
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: embedded
            ? null
            : BoxDecoration(
        color: AppColors.successSoft,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.successBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: AppColors.successAccent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${snapshot.availableCount} of ${snapshot.totalCount} spaces available',
              style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: colors.tertiary),
            ),
          ),
          Text(
            rangeText,
            style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: colors.tertiary),
          ),
        ],
      ),
    );
  }
  }
