// Bottom tab bar of the driver shell: Bookings, Explore, Profile.
// A compact white floating pill (flutter_floating_bottom_bar)
// hovering over the map instead of a docked bar. Display-only;
// HomeScreen owns the active tab and swaps the Bookings/Profile
// views over the map when this reports a tap. The bar never hides
// on scroll: it is the app's main navigation, so it must always
// be reachable.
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
/// Wraps [body] in a [BottomBar] so the white pill floats above
/// the screen content (the map shows behind it) with a margin
/// from the screen edges and the bottom safe area. The pill is
/// narrow and icon-only, hugging its three icons. The active tab
/// is brand blue with a thick underline indicator that springs
/// between tabs; inactive tabs are grey. Taps report the tab
/// enum, never a raw index, so HomeScreen switches on meaning,
/// not position.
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

  static const _pillSurface = BottomBarSurface.solid(
    color: Colors.white,
    shadows: [
      BoxShadow(color: Color(0x26000000), blurRadius: 24, offset: Offset(0, 8)),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return BottomBar(
      // Navigation must never disappear mid-demo or mid-drive:
      // disable the package's hide-on-scroll behaviour entirely.
      scrollBehavior: const BottomBarScrollBehavior(hideOnScroll: false),
      // Fully rounded, narrow pill hugging the three icons instead
      // of spanning the screen, floating clear of the edges and
      // the gesture bar.
      layout: const BottomBarLayout.adaptive(
        maxWidth: 310,
        offset: 16,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      theme: const BottomBarThemeData(
        // Solid white surface with a soft shadow so the pill lifts
        // off the map. scrollEdgeSurface matches so the pill never
        // changes colour when a list reaches its end.
        surface: _pillSurface,
        scrollEdgeSurface: _pillSurface,
        items: BottomBarItemThemeData(
          color: AppColors.textSecondary,
          selectedColor: AppColors.primary,
          iconSize: 26,
          selectedIconSize: 28,
          // Tight vertical padding keeps the pill short; the
          // horizontal padding sets the icon spacing.
          padding: EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          labelBehavior: BottomBarLabelBehavior.alwaysHide,
        ),
      ),
      body: body,
      child: BottomBarItems(
        selectedIndex: activeTab.index,
        onSelected: (index) => onTabSelected(DriverHomeTab.values[index]),
        // Thick, fixed-width underline so the active tab reads
        // clearly on the white pill.
        indicator: const BottomBarIndicator.underline(
          color: AppColors.primary,
          thickness: 4,
          width: 28,
        ),
        // Icon-only bar; labels stay in the items for semantics.
        labelBehavior: BottomBarLabelBehavior.alwaysHide,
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
