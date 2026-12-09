import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/space_model.dart';
import '../../../../data/repositories/reservation_repository.dart';
import 'booking_sheet_widgets.dart';

/// Step 2 of the booking sheet: numbered 5-column parking space grid showing
/// Available, Taken, and Selected states.
class BookingSpacesStep extends StatelessWidget {
  const BookingSpacesStep({
    super.key,
    required this.area,
    required this.snapshot,
    required this.startLocal,
    required this.endLocal,
    required this.selectedSpace,
    required this.onSpaceSelected,
    required this.onEditTime,
    required this.onContinue,
    required this.onBack,
    required this.onClose,
  });

  final AreaModel area;
  final SpaceAvailabilitySnapshot snapshot;
  final DateTime startLocal;
  final DateTime endLocal;
  final SpaceModel? selectedSpace;
  final ValueChanged<SpaceModel> onSpaceSelected;
  final VoidCallback onEditTime;
  final VoidCallback onContinue;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BookingSheetHeader(
          title: 'Available Spaces',
          subtitle:
              '${snapshot.availableCount} of ${snapshot.totalCount} spaces free at ${area.name}',
          onBack: onBack,
          onClose: onClose,
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${BookingUtils.formatShortDate(startLocal)} · ${BookingUtils.formatTimeRange(startLocal, endLocal)}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              GestureDetector(
                key: const Key('booking_edit_time_button'),
                onTap: onEditTime,
                child: const Text(
                  'Edit',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Wrap(
          spacing: 14,
          runSpacing: 6,
          children: [
            _LegendDot(
              label: 'Available',
              fill: BookingSheetColors.availableFill,
              border: BookingSheetColors.availableBorder,
            ),
            _LegendDot(
              label: 'Taken',
              fill: AppColors.surfaceSubtle,
              border: AppColors.border,
            ),
            _LegendDot(
              label: 'Selected',
              fill: AppColors.primary,
              border: AppColors.primary,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: GridView.builder(
            key: const Key('booking_spaces_grid'),
            itemCount: snapshot.spaces.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1,
            ),
            itemBuilder: (context, index) {
              final space = snapshot.spaces[index];
              final isTaken =
                  space.id == null || snapshot.takenSpaceIds.contains(space.id);
              final isSelected = !isTaken && selectedSpace?.id == space.id;

              final Color bg;
              final Color borderColor;
              final Color textColor;
              if (isSelected) {
                bg = AppColors.primary;
                borderColor = AppColors.primary;
                textColor = Colors.white;
              } else if (isTaken) {
                bg = AppColors.surfaceSubtle;
                borderColor = AppColors.border;
                textColor = AppColors.textHint;
              } else {
                bg = BookingSheetColors.availableFill;
                borderColor = BookingSheetColors.availableBorder;
                textColor = BookingSheetColors.availableText;
              }

              return Semantics(
                button: !isTaken,
                enabled: !isTaken,
                selected: isSelected,
                label: 'Space ${space.spaceNumber}',
                child: GestureDetector(
                  key: Key('booking_space_tile_${space.spaceNumber}'),
                  onTap: isTaken ? null : () => onSpaceSelected(space),
                  child: Container(
                    decoration: BoxDecoration(
                      color: bg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: borderColor, width: 1.2),
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        space.spaceNumber,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 10),
        if (selectedSpace == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Tap a free space to review your booking',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          )
        else
          BookingPrimaryButton(
            buttonKey: const Key('booking_continue_review_button'),
            label: 'Continue with ${selectedSpace!.spaceNumber}',
            onPressed: onContinue,
          ),
      ],
    );
  }
}

/// Fallback view displayed when zero parking spaces are free for the chosen
/// time window.
class BookingNoSpacesStep extends StatelessWidget {
  const BookingNoSpacesStep({
    super.key,
    required this.area,
    required this.startLocal,
    required this.endLocal,
    required this.onChangeTime,
    required this.onClose,
  });

  final AreaModel area;
  final DateTime startLocal;
  final DateTime endLocal;
  final VoidCallback onChangeTime;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BookingSheetHeader(
          title: 'No Spaces Available',
          subtitle: 'Try another time window or date.',
          onBack: onChangeTime,
          onClose: onClose,
        ),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: const BoxDecoration(
                    color: BookingSheetColors.errorFill,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.event_busy_outlined,
                    size: 34,
                    color: BookingSheetColors.errorText,
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'No Spaces Available',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'All spaces at ${area.name} are booked during this interval.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: BookingSheetColors.errorFill,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: BookingSheetColors.errorBorder),
                  ),
                  child: Text(
                    '${BookingUtils.formatShortDate(startLocal)} · ${BookingUtils.formatTimeRange(startLocal, endLocal)}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: BookingSheetColors.errorText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        BookingPrimaryButton(
          buttonKey: const Key('booking_change_time_button'),
          label: 'Change Date or Time',
          onPressed: onChangeTime,
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({
    required this.label,
    required this.fill,
    required this.border,
  });

  final String label;
  final Color fill;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: border),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
