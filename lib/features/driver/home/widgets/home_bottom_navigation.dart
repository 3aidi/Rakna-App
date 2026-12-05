import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Available tabs in [HomeBottomNavigation].
enum DriverHomeTab { bookings, explore, profile }

/// Custom Driver Home bottom navigation bar with a raised circular Explore action.
class HomeBottomNavigation extends StatelessWidget {
  const HomeBottomNavigation({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  static const double barHeight = 64;
  static const double exploreButtonDiameter = 60;
  static const double exploreOverhang = 26;

  final DriverHomeTab activeTab;
  final ValueChanged<DriverHomeTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final totalHeight = barHeight + exploreOverhang + bottomInset;
    final isExploreActive = activeTab == DriverHomeTab.explore;
    final isBookingsActive = activeTab == DriverHomeTab.bookings;
    final isProfileActive = activeTab == DriverHomeTab.profile;

    return SizedBox(
      key: const Key('home_bottom_navigation'),
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: barHeight + bottomInset,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                border: const Border(
                  top: BorderSide(color: AppColors.surfaceSubtle),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomInset),
                child: Row(
                  children: [
                    Expanded(
                      child: _SideNavItem(
                        key: const Key('nav_bookings_button'),
                        icon: Icons.confirmation_number_outlined,
                        label: 'Bookings',
                        isActive: isBookingsActive,
                        onTap: () => onTabSelected(DriverHomeTab.bookings),
                      ),
                    ),
                    const Expanded(child: SizedBox.shrink()),
                    Expanded(
                      child: _SideNavItem(
                        key: const Key('nav_profile_button'),
                        icon: Icons.person_outline,
                        label: 'Profile',
                        isActive: isProfileActive,
                        onTap: () => onTabSelected(DriverHomeTab.profile),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            bottom: bottomInset,
            child: Row(
              children: [
                const Expanded(child: SizedBox.shrink()),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: isExploreActive,
                    label: 'Explore',
                    child: GestureDetector(
                      key: const Key('nav_explore_button'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTabSelected(DriverHomeTab.explore),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Container(
                            key: const Key('nav_explore_circle'),
                            width: exploreButtonDiameter,
                            height: exploreButtonDiameter,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 3.5,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.explore,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Explore',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isExploreActive
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color: isExploreActive
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SideNavItem extends StatelessWidget {
  const _SideNavItem({
    super.key,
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
        child: SizedBox(
          height: HomeBottomNavigation.barHeight,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
