import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/theme/app_theme.dart';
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
        selectedLabelTextStyle: AppTextStyles.s11w600Brand,
        unselectedLabelTextStyle: AppTextStyles.s11w500Secondary,
        leading: Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 24),
          child: Container(
            width: 42,
            height: 42,
            decoration: AppDecorations.white12CardBorder,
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
                          style: AppTextStyles.s11w500Secondary,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  width: 36,
                  height: 36,
                  decoration: AppDecorations.primarySoftCircle,
                  alignment: Alignment.center,
                  child: Text(
                    adminInitials,
                    style: AppTextStyles.s12w700Brand,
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
