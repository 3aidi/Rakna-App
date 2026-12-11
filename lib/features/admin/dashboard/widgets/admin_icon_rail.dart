import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top-level sections represented in the Admin Web Dashboard icon rail.
enum AdminNavSection {
  dashboard,
  areas,
  reservations,
  drivers,
  reports,
  settings,
}

/// Fixed 88px vertical icon rail for the Admin Web Dashboard.
class AdminIconRail extends StatelessWidget {
  const AdminIconRail({
    super.key,
    required this.activeSection,
    required this.adminInitials,
    required this.isLoggingOut,
    required this.onSectionSelected,
    required this.onLogOut,
  });

  static const double railWidth = 88.0;

  final AdminNavSection activeSection;
  final String adminInitials;
  final bool isLoggingOut;
  final ValueChanged<AdminNavSection> onSectionSelected;
  final VoidCallback onLogOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: railWidth,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const Text(
              'R',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 28),
          _RailNavButton(
            icon: Icons.grid_view_rounded,
            tooltip: 'Overview',
            isActive: activeSection == AdminNavSection.dashboard,
            onTap: () => onSectionSelected(AdminNavSection.dashboard),
          ),
          const SizedBox(height: 12),
          _RailNavButton(
            icon: Icons.location_on_outlined,
            tooltip: 'Parking Areas',
            isActive: activeSection == AdminNavSection.areas,
            onTap: () => onSectionSelected(AdminNavSection.areas),
          ),
          const SizedBox(height: 12),
          _RailNavButton(
            icon: Icons.calendar_today_outlined,
            tooltip: 'Reservations',
            isActive: activeSection == AdminNavSection.reservations,
            onTap: () => onSectionSelected(AdminNavSection.reservations),
          ),
          const SizedBox(height: 12),
          _RailNavButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'Drivers',
            isActive: activeSection == AdminNavSection.drivers,
            onTap: () => onSectionSelected(AdminNavSection.drivers),
          ),
          const SizedBox(height: 12),
          _RailNavButton(
            icon: Icons.bar_chart_rounded,
            tooltip: 'Reports',
            isActive: activeSection == AdminNavSection.reports,
            onTap: () => onSectionSelected(AdminNavSection.reports),
          ),
          const SizedBox(height: 12),
          _RailNavButton(
            icon: Icons.settings_outlined,
            tooltip: 'Settings',
            isActive: activeSection == AdminNavSection.settings,
            onTap: () => onSectionSelected(AdminNavSection.settings),
          ),
          const Spacer(),
          Tooltip(
            message: 'Log Out',
            child: InkWell(
              onTap: isLoggingOut ? null : onLogOut,
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Center(
                  child: isLoggingOut
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textSecondary,
                          ),
                        )
                      : const Icon(
                          Icons.logout_rounded,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Tooltip(
            message: 'Admin Account',
            child: Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(
                adminInitials,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _RailNavButton extends StatelessWidget {
  const _RailNavButton({
    required this.icon,
    required this.tooltip,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isActive ? AppColors.primaryTint : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 21,
              color: isActive ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
