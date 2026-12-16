// Bottom tab bar of the driver shell: Bookings, Explore, Profile.
// A solid white floating capsule (flutter_floating_bottom_bar),
// iOS-style: icon over a small label inside the pill, with a
// soft-tinted capsule behind the active tab. Not glass — fully
// opaque. Display-only;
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
/// Wraps [body] in a [BottomBar] so the solid white capsule
/// floats above the screen content (the map shows around it)
/// with a margin from the screen edges and the bottom safe
/// area. Each tab is an icon over a small label; the active tab
/// sits inside a soft brand-tint capsule that springs between
/// tabs, its icon and label in brand blue, inactive tabs grey.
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
      // Fully rounded capsule with side margins instead of
      // spanning the screen, floating clear of the edges and
      // the gesture bar. Wider than the icon-only version so
      // each tab's label and active capsule have room.
      layout: const BottomBarLayout.adaptive(
        maxWidth: 340,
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
          iconSize: 24,
          selectedIconSize: 26,
          // Small labels under the icons, like the reference:
          // grey when inactive, brand blue and semibold when the
          // active capsule covers the tab.
          labelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
          selectedLabelStyle: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
          iconLabelGap: 2,
          // Padding gives the active capsule breathing room
          // inside the bar instead of touching its edges.
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          labelBehavior: BottomBarLabelBehavior.alwaysShow,
        ),
      ),
      body: body,
      child: BottomBarItems(
        selectedIndex: activeTab.index,
        onSelected: (index) => onTabSelected(DriverHomeTab.values[index]),
        // Soft brand-tint capsule inset inside the bar, wrapping
        // the active tab's icon and label and springing between
        // tabs. foregroundColor is the covered content's colour,
        // so the active icon and label turn brand blue.
        indicator: const BottomBarIndicator.pill(
          color: AppColors.primaryTint,
          foregroundColor: AppColors.primary,
          inset: EdgeInsets.all(4),
        ),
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
