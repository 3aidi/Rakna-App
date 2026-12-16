// One row of the Manage Parking Areas table.
// Presentational only: edit/delete intent is reported upward and the
// areas screen owns the dialog, confirmation, and repository calls.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';

/// Shows name, address, hourly rate, space count, Active/Inactive pill,
/// and Edit/Delete buttons. While this area is deleting, both buttons
/// disable and Delete shows a spinner so the action cannot double-fire.
///
/// One parking-area row in the Admin Areas table.
class AdminAreaRow extends StatelessWidget {
  const AdminAreaRow({
    super.key,
    required this.area,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  final AreaModel area;
  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // Stored rate is minor units (piastres); format to EGP for display.
    final rateLabel =
        '${BookingUtils.formatEgp(area.hourlyRateMinorUnits)} / hr';
    final isActive = area.status == ParkingAreaStatus.active;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              area.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 4,
            child: Text(
              area.address,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, color: colors.onSurfaceVariant),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              rateLabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(fontFeatures: [FontFeature.tabularFigures()]),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                '${area.totalSpaces}',
                style: textTheme.labelLarge?.copyWith(fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ),
          ),
          const SizedBox(width: 24),
          Expanded(
            flex: 3,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? AppColors.successSoft
                      : AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  isActive ? 'Active' : 'Inactive',
                  style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: isActive ? AppColors.success : AppColors.textSecondary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 5,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: isDeleting ? null : onEdit,
                  icon: const Icon(LucideIcons300.pencil, size: 14),
                  label: const Text('Edit'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: isDeleting ? null : onDelete,
                  icon: isDeleting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.danger,
                          ),
                        )
                      : const Icon(
                          LucideIcons300.trash2,
                          size: 15,
                          color: AppColors.danger,
                        ),
                  label: Text(
                    'Delete',
                    style: textTheme.bodyMedium?.copyWith(color: colors.error),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.dangerSoft,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  }
