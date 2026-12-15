import 'package:flutter_snake_navigationbar/flutter_snake_navigationbar.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Available tabs in [HomeBottomNavigation].
enum DriverHomeTab { bookings, explore, profile }

/// Uniform 3-tab Driver Home bottom navigation bar powered by
/// [SnakeNavigationBar.color].
class HomeBottomNavigation extends StatelessWidget {
  const HomeBottomNavigation({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
  });

  final DriverHomeTab activeTab;
  final ValueChanged<DriverHomeTab> onTabSelected;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: SnakeNavigationBar.color(
          behaviour: SnakeBarBehaviour.pinned,
          snakeShape: SnakeShape.indicator,
          snakeViewColor: AppColors.primary,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          backgroundColor: Colors.white,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          currentIndex: activeTab.index,
          onTap: (index) => onTabSelected(DriverHomeTab.values[index]),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(LucideIcons300.ticket),
              label: 'Bookings',
            ),
            BottomNavigationBarItem(
              icon: Icon(LucideIcons300.compass),
              label: 'Explore',
            ),
            BottomNavigationBarItem(
              icon: Icon(LucideIcons300.user),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
