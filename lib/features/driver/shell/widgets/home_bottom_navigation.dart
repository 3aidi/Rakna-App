// Bottom tab bar of the driver shell: Bookings, Explore, Profile.
// A black floating pill (flutter_floating_bottom_bar) hovering over
// the map instead of a docked bar. Display-only; HomeScreen owns
// the active tab and swaps the Bookings/Profile views over the map
// when this reports a tap. The bar never hides on scroll: it is
// the app's main navigation, so it must always be reachable.
import 'package:flutter_floating_bottom_bar/flutter_floating_bottom_bar.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Available tabs in [HomeBottomNavigation].
/// Declaration order is the visual order and the bar index, so
/// Explore sits in the middle as the home tab.
enum DriverHomeTab { bookings, explore, profile }

/// Floating 3-tab Driver Home bottom navigation bar.
///
/// Wraps [body] in a [BottomBar] so the black pill floats above the
/// screen content (the map shows behind it) with a margin from the
/// screen edges and the bottom safe area. The active tab is brand
/// blue with an underline indicator that springs between tabs;
/// inactive tabs are grey. Small labels stay visible under every
/// icon so first-time users never have to guess what an icon means.
/// Taps report the tab enum, never a raw index, so HomeScreen
/// switches on meaning, not position.
class HomeBottomNavigation extends StatelessWidget {
  const HomeBottomNavigation({
    super.key,
    required this.activeTab,
    required this.onTabSelected,
    required this.body,
  });

  final DriverHomeTab activeTab;
  final ValueChanged<DriverHomeTab> onTabSelected;

  /// Screen content the pill floats above (map + tab views).
  /// Scrollable content inside it should reserve clearance with
  /// [BottomBarBodyPadding] so nothing hides under the pill.
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return BottomBar(
      // Navigation must never disappear mid-demo or mid-drive:
      // disable the package's hide-on-scroll behaviour entirely.
      scrollBehavior: const BottomBarScrollBehavior(hideOnScroll: false),
      // Fully rounded pill, capped width on wide screens, floating
      // clear of the edges and the gesture bar.
      layout: const BottomBarLayout.adaptive(
        maxWidth: 420,
        offset: 16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      theme: const BottomBarThemeData(
        // Solid near-black surface, like the reference design.
        // scrollEdgeSurface matches so the pill never changes
        // colour when a list reaches its end.
        surface: BottomBarSurface.solid(color: Color(0xFF111318)),
        scrollEdgeSurface: BottomBarSurface.solid(color: Color(0xFF111318)),
        items: BottomBarItemThemeData(
          color: Color(0xFF9CA3AF),
          selectedColor: AppColors.primary,
          iconSize: 24,
          labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
          selectedLabelStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
          labelBehavior: BottomBarLabelBehavior.alwaysShow,
        ),
      ),
      body: body,
      child: BottomBarItems(
        selectedIndex: activeTab.index,
        onSelected: (index) => onTabSelected(DriverHomeTab.values[index]),
        indicator: const BottomBarIndicator.underline(),
        labelBehavior: BottomBarLabelBehavior.alwaysShow,
        children: const [
          BottomBarItem(
            icon: Icon(LucideIcons300.ticket),
            label: Text('Bookings'),
          ),
          BottomBarItem(
            icon: Icon(LucideIcons300.compass),
            label: Text('Explore'),
          ),
          BottomBarItem(
            icon: Icon(LucideIcons300.user),
            label: Text('Profile'),
          ),
        ],
      ),
    );
  }
}
