// AppColors: the one palette both Rakna apps draw from.
// Driver (Android) and Admin (web) screens, AppTheme, toasts, and status
// views reference these tokens instead of hard-coding hex values, so a
// rebrand or contrast fix happens here once and propagates everywhere.
import 'package:material_ui/material_ui.dart';

/// Shared color tokens used across application features.
///
/// Static-only: the private constructor prevents instantiation; callers
/// read tokens as `AppColors.primary`. Raw values live here, while
/// AppTheme maps them onto Material `ColorScheme`/`TextTheme` roles.
class AppColors {
  AppColors._();

  // Brand / primary
  // The Rakna indigo. `primary` drives buttons, links, selected states,
  // and map markers; dark/light/gradientEnd are its pressed, hover, and
  // gradient partners, tint/soft are pale fills behind icons and badges.
  // `locationBlue` is deliberately a different blue: it marks the
  // driver's own GPS position, which must not read as a parking marker.
  static const Color primary = Color(0xFF3F46F9);
  static const Color primaryDark = Color(0xFF3340E8);
  static const Color primaryLight = Color(0xFF535BF8);
  static const Color primaryGradientEnd = Color(0xFF7B83FF);
  static const Color primaryTint = Color(0xFFE6E7FE);
  static const Color primarySoft = Color(0xFFEEF2FF);
  static const Color locationBlue = Color(0xFF2563EB);

  // Text
  // Four-step ink hierarchy: headings, body copy, secondary captions,
  // then hints/placeholders. Picking by role keeps contrast consistent.
  static const Color textPrimary = Color(0xFF111827);
  static const Color textBody = Color(0xFF374151);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);

  // Surfaces & borders
  // Page backgrounds (`surface`, admin `dashboardBackground`) sit one
  // step darker than white cards; the border scale separates hairlines
  // on cards from stronger dividers around inputs and tables.
  static const Color surface = Color(0xFFF6F7FB);
  static const Color dashboardBackground = Color(0xFFF5F6F8);
  static const Color surfaceLight = Color(0xFFF9FAFB);
  static const Color surfaceSubtle = Color(0xFFF3F4F6);
  static const Color cardBorder = Color(0xFFECEDF2);
  static const Color border = Color(0xFFE5E7EB);
  static const Color borderStrong = Color(0xFFD1D5DB);

  // Semantic status
  // Each meaning ships as a triplet: strong foreground for text/icons,
  // `Soft` background fill, and `Border` outline. Toasts, error banners,
  // and booking-status pills combine the three so states stay legible.
  // `statusActive`/`statusCompleted` color the booking status pills
  // specifically (live booking = green, finished = grey).
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color dangerBorder = Color(0xFFFECACA);

  static const Color success = Color(0xFF047857);
  static const Color successSoft = Color(0xFFECFDF5);
  static const Color successBorder = Color(0xFFA7F3D0);
  static const Color successAccent = Color(0xFF10B981);
  static const Color statusActive = Color(0xFF22C55E);
  static const Color statusCompleted = Color(0xFF9AA0A6);

  static const Color warning = Color(0xFFB45309);
  static const Color warningSoft = Color(0xFFFEF3C7);

  // Map markers
  // Aliases, not new hex values: markers follow the brand color if it
  // ever changes, and the selected pin darkens to show focus.
  static const Color markerDefault = primary;
  static const Color markerSelected = primaryDark;
}
