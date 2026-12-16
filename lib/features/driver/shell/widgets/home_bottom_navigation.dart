// Bottom tab bar of the driver shell: Bookings, Explore, Profile.
// Display-only; HomeScreen owns the active tab and swaps the
// Bookings/Profile views over the map when this reports a tap.
import 'package:flutter_snake_navigationbar/flutter_snake_navigationbar.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Available tabs in [HomeBottomNavigation].
/// Declaration order is the visual order and the bar index, so
/// Explore sits in the middle as the home tab.
enum DriverHomeTab { bookings, explore, profile }

/// Uniform 3-tab Driver Home bottom navigation bar powered by
/// [SnakeNavigationBar.color].
/// Snake-style bar: a blue indicator slides under the active tab,
/// labels always visible. Taps report the tab enum, never a raw
/// index, so HomeScreen switches on meaning, not position.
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
