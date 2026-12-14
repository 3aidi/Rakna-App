import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/primary_button.dart';
import '../../../../core/widgets/status_views.dart';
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
          decoration: AppDecorations.surfaceSubtle12,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${BookingUtils.formatShortDate(startLocal)} · ${BookingUtils.formatTimeRange(startLocal, endLocal)}',
                  style: AppTextStyles.s13w600Primary,
                ),
              ),
              GestureDetector(
                onTap: onEditTime,
                child: const Text(
                  'Edit',
                  style: AppTextStyles.s13BoldBrand,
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
              fill: AppColors.successSoft,
              border: AppColors.successBorder,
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
                bg = AppColors.successSoft;
                borderColor = AppColors.successBorder;
                textColor = AppColors.success;
              }

              return Semantics(
                button: !isTaken,
                enabled: !isTaken,
                selected: isSelected,
                label: 'Space ${space.spaceNumber}',
                child: GestureDetector(
                  onTap: isTaken ? null : () => onSpaceSelected(space),
                  child: Container(
                    decoration: AppDecorations.bordered(bg, 10, borderColor, borderWidth: 1.2),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        space.spaceNumber,
                        style: AppTextStyles.s13Bold.copyWith(color: textColor),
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
              style: AppTextStyles.s13Secondary,
            ),
          )
        else
          PrimaryButton(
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
          child: StatusEmptyView(
            icon: Icons.event_busy_outlined,
            iconBackgroundColor: AppColors.dangerSoft,
            iconColor: AppColors.danger,
            iconContainerSize: 68,
            iconSize: 34,
            title: 'No Spaces Available',
            subtitle:
                'All spaces at ${area.name} are booked during this interval.',
            extra: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: AppDecorations.dangerSoft12DangerBorder,
              child: Text(
                '${BookingUtils.formatShortDate(startLocal)} · ${BookingUtils.formatTimeRange(startLocal, endLocal)}',
                style: AppTextStyles.s13w700Danger,
              ),
            ),
          ),
        ),
        PrimaryButton(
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
          decoration: AppDecorations.bordered(fill, 4, border),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: AppTextStyles.s12Secondary,
        ),
      ],
    );
  }
}
