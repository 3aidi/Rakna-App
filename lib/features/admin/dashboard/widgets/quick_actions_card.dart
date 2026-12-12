import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';

/// Row 2 right card (2fr): Quick action navigation tiles.
class QuickActionsCard extends StatelessWidget {
  const QuickActionsCard({
    super.key,
    required this.activeAreasCount,
    required this.totalSpaces,
    required this.todayBookingsCount,
    required this.onOpenParkingAreas,
    required this.onOpenReservations,
  });

  final int activeAreasCount;
  final int totalSpaces;
  final int todayBookingsCount;
  final VoidCallback onOpenParkingAreas;
  final VoidCallback onOpenReservations;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 220),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Quick actions',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.location_on_outlined,
                    iconBackground: AppColors.primaryTint,
                    iconColor: AppColors.primary,
                    title: 'Parking Areas',
                    subtitle:
                        'Manage $activeAreasCount '
                        '${activeAreasCount == 1 ? 'area' : 'areas'} and their '
                        '$totalSpaces ${totalSpaces == 1 ? 'space' : 'spaces'}',
                    onTap: onOpenParkingAreas,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _QuickActionTile(
                    icon: Icons.calendar_today_outlined,
                    iconBackground: AppColors.successSoft,
                    iconColor: AppColors.statusActive,
                    title: 'Reservations',
                    subtitle:
                        '$todayBookingsCount booked today across '
                        '$activeAreasCount '
                        '${activeAreasCount == 1 ? 'area' : 'areas'}',
                    onTap: onOpenReservations,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 34),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: iconBackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: 22, color: iconColor),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
