// Fixed left navigation rail shown on every admin screen: logo, the
// three sections (Overview, Areas, Bookings), log out, and the admin's
// initials avatar. Reports taps upward; owns no navigation or auth.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/rakna_logo.dart';

/// One value per admin screen; each screen passes its own section as
/// active and the router callbacks handle switching between them.
///
/// Top-level sections represented in the Admin Web Dashboard navigation rail.
enum AdminNavSection { dashboard, areas, reservations }

/// The active destination is highlighted; Log Out swaps its icon for a
/// spinner and disables while [isLoggingOut], preventing double sign-out.
///
/// Fixed 92px vertical navigation rail with icon-plus-label destinations.
class AdminIconRail extends StatelessWidget {
  const AdminIconRail({
    super.key,
    required this.activeSection,
    required this.adminInitials,
    required this.isLoggingOut,
    required this.onSectionSelected,
    required this.onLogOut,
  });

  /// Fixed rail width; the shell gives the remaining width to the body.
  static const double railWidth = 92.0;

  final AdminNavSection activeSection;
  final String adminInitials;
  final bool isLoggingOut;
  final ValueChanged<AdminNavSection> onSectionSelected;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: railWidth,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 22),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.cardBorder),
            ),
            alignment: Alignment.center,
            child: const RaknaLogo(size: 26),
          ),
          const SizedBox(height: 24),
          _RailNavButton(
            icon: LucideIcons300.layoutGrid,
            label: 'Overview',
            isActive: activeSection == AdminNavSection.dashboard,
            onTap: () => onSectionSelected(AdminNavSection.dashboard),
          ),
          const SizedBox(height: 10),
          _RailNavButton(
            icon: LucideIcons300.mapPin,
            label: 'Areas',
            isActive: activeSection == AdminNavSection.areas,
            onTap: () => onSectionSelected(AdminNavSection.areas),
          ),
          const SizedBox(height: 10),
          _RailNavButton(
            icon: LucideIcons300.calendarDays,
            label: 'Bookings',
            isActive: activeSection == AdminNavSection.reservations,
            onTap: () => onSectionSelected(AdminNavSection.reservations),
          ),
          const Spacer(),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 1, color: AppColors.cardBorder),
          ),
          const SizedBox(height: 14),
          InkWell(
            onTap: isLoggingOut ? null : onLogOut,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isLoggingOut)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textSecondary,
                      ),
                    )
                  else
                    const Icon(
                      LucideIcons300.logOut,
                      size: 19,
                      color: AppColors.textSecondary,
                    ),
                  const SizedBox(height: 4),
                  Text(
                    'Log Out',
                    style: textTheme.labelSmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              adminInitials,
              style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: colors.primary),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// One rail destination: icon over label, tinted when it is the active
/// section so the admin always sees where they are.
class _RailNavButton extends StatelessWidget {
  const _RailNavButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final fg = isActive ? AppColors.primary : AppColors.textSecondary;
    return Material(
      color: isActive ? AppColors.primaryTint : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 72,
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: fg),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                style: textTheme.labelSmall?.copyWith(
                  fontSize: 11,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
