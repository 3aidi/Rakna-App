import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/rakna_logo.dart';

/// Top-level sections represented in the Admin Web Dashboard navigation rail.
enum AdminNavSection { dashboard, areas, reservations }

/// Fixed 92px vertical navigation rail with icon-plus-label destinations,
/// built on material_ui [NavigationRail] (audit B4).
class AdminIconRail extends StatelessWidget {
  const AdminIconRail({
    super.key,
    required this.activeSection,
    required this.adminInitials,
    required this.isLoggingOut,
    required this.onSectionSelected,
    required this.onLogOut,
  });

  static const double railWidth = 92.0;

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
      child: NavigationRail(
        minWidth: railWidth,
        backgroundColor: Colors.white,
        labelType: NavigationRailLabelType.all,
        groupAlignment: -1.0,
        indicatorColor: AppColors.primaryTint,
        selectedIndex: activeSection.index,
        onDestinationSelected: (index) =>
            onSectionSelected(AdminNavSection.values[index]),
        selectedIconTheme: const IconThemeData(
          color: AppColors.primary,
          size: 20,
        ),
        unselectedIconTheme: const IconThemeData(
          color: AppColors.textSecondary,
          size: 20,
        ),
        selectedLabelTextStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
        unselectedLabelTextStyle: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
        leading: Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 24),
          child: Container(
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
        ),
        trailing: Expanded(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Divider(height: 1, color: AppColors.cardBorder),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: isLoggingOut ? null : onLogOut,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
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
                        const Text(
                          'Log Out',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                          ),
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
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        destinations: const [
          NavigationRailDestination(
            icon: Icon(LucideIcons300.layoutGrid),
            label: Text('Overview'),
          ),
          NavigationRailDestination(
            icon: Icon(LucideIcons300.mapPin),
            label: Text('Areas'),
          ),
          NavigationRailDestination(
            icon: Icon(LucideIcons300.calendarDays),
            label: Text('Bookings'),
          ),
        ],
      ),
    );
  }
}
