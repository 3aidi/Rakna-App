// Overview shortcut card: two large tiles jumping to the Parking Areas
// and Reservations screens, each subtitled with live counts.
// Navigation itself is delegated upward through callbacks.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';

/// Counts are passed in from the dashboard's already-loaded data, so the
/// subtitles ("Manage 3 areas and their 60 spaces") cost no extra query.
///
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
    final textTheme = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            'Quick actions',
            style: textTheme.titleLarge?.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _QuickActionTile(
                  icon: LucideIcons300.mapPin,
                  iconBackground: AppColors.primaryTint,
                  iconColor: AppColors.primary,
                  title: 'Parking Areas',
                  subtitle:
                      'Manage $activeAreasCount '
                      '${activeAreasCount == 1 ? 'area and its' : 'areas and their'} '
                      '$totalSpaces ${totalSpaces == 1 ? 'space' : 'spaces'}',
                  onTap: onOpenParkingAreas,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _QuickActionTile(
                  icon: LucideIcons300.calendarCheck,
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
    );
  }
}

/// One tappable tile: icon, title, count subtitle, and chevron affordance.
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
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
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
                      style: textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                LucideIcons300.chevronRight,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
