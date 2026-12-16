// AppTheme: Rakna's visual system in one ThemeData.
// Both entry points (driver Android, admin web) install AppTheme.light()
// as their MaterialApp theme, so colors, Inter typography, and the
// look of dialogs/inputs/buttons are defined once, here — screens ask
// the theme for roles instead of restating styles per widget.
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Single source of truth for Rakna styling, shared by Driver and Admin.
///
/// Colors come from the [AppColors] palette mapped onto [ColorScheme] roles;
/// typography is Inter (via google_fonts) expressed as semantic
/// [TextTheme] roles sized to the
/// values the screens already used. Component themes preserve the previous
/// Material 3 defaults where framework widgets (dialogs, buttons, inputs)
/// relied on them, so migrating screens to theme roles does not change
/// their appearance.
///
/// Light theme only: the design has no dark variant, and forcing light
/// keeps map tiles, cards, and status colors exactly as designed.
class AppTheme {
  AppTheme._();

  /// Builds the shared light [ThemeData] for driver and admin apps.
  ///
  /// Called once per app at startup. Brand values come from
  /// [AppColors]; this method's job is mapping them onto Material
  /// roles (primary, surface, error, ...) and pinning component
  /// defaults, not inventing new colors.
  static ThemeData light() {
    const textPrimary = AppColors.textPrimary;

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: GoogleFonts.inter().fontFamily,
      scaffoldBackgroundColor: AppColors.surface,
      // Seeded from the brand indigo so any role not listed below is
      // still generated in-family; the explicit overrides then lock
      // the roles screens actually use to the exact AppColors tokens.
      // Surfaces are white cards on the pale `surface` scaffold, and
      // error/tertiary reuse the danger/success triplets from toasts.
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        primaryContainer: AppColors.primarySoft,
        onPrimaryContainer: textPrimary,
        secondary: AppColors.primaryDark,
        onSecondary: Colors.white,
        tertiary: AppColors.success,
        onTertiary: Colors.white,
        tertiaryContainer: AppColors.successSoft,
        onTertiaryContainer: AppColors.success,
        surface: Colors.white,
        onSurface: textPrimary,
        onSurfaceVariant: AppColors.textSecondary,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: Colors.white,
        surfaceContainerHigh: AppColors.surfaceLight,
        surfaceContainerHighest: AppColors.surfaceSubtle,
        outline: AppColors.borderStrong,
        outlineVariant: AppColors.border,
        error: AppColors.danger,
        onError: Colors.white,
        errorContainer: AppColors.dangerSoft,
        onErrorContainer: AppColors.danger,
      ),
      // Semantic roles at the sizes/weights the screens already used.
      // Height/letterSpacing are intentionally unset (except bodyLarge /
      // bodyMedium, which preserve the previous ambient defaults for
      // unstyled text and text inputs) so role styles merge with the
      // ambient DefaultTextStyle exactly as the inline styles did.
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 32,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
        displayMedium: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: textPrimary,
        ),
        displaySmall: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        headlineLarge: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        headlineMedium: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        headlineSmall: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.bold,
          color: textPrimary,
        ),
        titleSmall: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        bodyLarge: TextStyle(
          fontSize: 16,
          height: 24 / 16,
          letterSpacing: 0.5,
          color: textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          height: 20 / 14,
          letterSpacing: 0.25,
          color: textPrimary,
        ),
        bodySmall: TextStyle(fontSize: 13, color: textPrimary),
        labelLarge: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        labelMedium: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
        labelSmall: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      // Flat white dialogs/cards: no Material surface tint, one shared
      // 16px radius, hairline card border — the Parkway design look.
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        // Preserve the Material 3 defaults dialogs relied on before the
        // textTheme roles were resized to Rakna's scale.
        titleTextStyle: const TextStyle(
          fontSize: 24,
          height: 32 / 24,
          color: textPrimary,
        ),
        contentTextStyle: const TextStyle(
          fontSize: 14,
          height: 20 / 14,
          letterSpacing: 0.25,
          color: textPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      // Dark tooltip chip (admin web hover hints) with a short delay so
      // it does not flash while the pointer crosses the icon rail.
      tooltipTheme: TooltipThemeData(
        waitDuration: const Duration(milliseconds: 450),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.textPrimary,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.14),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        textStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: Colors.white,
        ),
      ),
      // Button themes pin only text size/shape; fill colors stay with
      // each button (PrimaryButton, retry, segmented filters) so the
      // same theme serves brand, danger, and neutral actions.
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          // Previous labelLarge default, preserved now that labelLarge is
          // Rakna's 13.5 semibold role.
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 20 / 14,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 20 / 14,
            letterSpacing: 0.1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            height: 20 / 14,
            letterSpacing: 0.1,
          ),
        ),
      ),
      // Inputs: white filled fields, grey border at rest, brand border
      // on focus, danger border on validation error — identical on
      // auth forms and admin area forms in both apps.
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
        labelStyle: const TextStyle(color: AppColors.textSecondary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
        ),
      ),
    );
  }
}
