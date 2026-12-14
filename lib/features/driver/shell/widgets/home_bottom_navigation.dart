import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Available tabs in [HomeBottomNavigation].
enum DriverHomeTab { bookings, explore, profile }

/// Uniform 3-tab Driver Home bottom navigation bar aligned on a single baseline.
class HomeBottomNavigation extends StatelessWidget {
  const HomeBottomNavigation({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  static const double barHeight = 64;
  static const double exploreOverhang = 0;

  final DriverHomeTab activeTab;
  final ValueChanged<DriverHomeTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(top: BorderSide(color: AppColors.cardBorder)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: SizedBox(
          height: barHeight,
          child: Row(
            children: [
              Expanded(
                child: _NavTabItem(
                  icon: LucideIcons300.ticket,
                  label: 'Bookings',
                  isActive: activeTab == DriverHomeTab.bookings,
                  onTap: () => onTabSelected(DriverHomeTab.bookings),
                ),
              ),
              Expanded(
                child: _NavTabItem(
                  icon: LucideIcons300.compass,
                  label: 'Explore',
                  isActive: activeTab == DriverHomeTab.explore,
                  onTap: () => onTabSelected(DriverHomeTab.explore),
                ),
              ),
              Expanded(
                child: _NavTabItem(
                  icon: LucideIcons300.user,
                  label: 'Profile',
                  isActive: activeTab == DriverHomeTab.profile,
                  onTap: () => onTabSelected(DriverHomeTab.profile),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavTabItem extends StatelessWidget {
  const _NavTabItem({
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
    final color = isActive ? AppColors.primary : AppColors.textSecondary;

    return Semantics(
      button: true,
      selected: isActive,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isActive ? AppColors.primarySoft : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
