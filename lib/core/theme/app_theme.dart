import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';

/// Parkway design tokens carried by [ThemeData] (audit B1).
///
/// This is the runtime token source widgets should consume via
/// `context.tokens`. [AppColors]/[AppDimensions] remain as the const
/// value definitions (needed for const constructors and as the single
/// place hex values are declared); the theme folds them into
/// [ColorScheme], component themes, and this extension so built-in
/// widgets and new code read tokens from the theme instead of
/// restating literals.
class AppTokens extends ThemeExtension<AppTokens> {
  const AppTokens({
    required this.primaryDark,
    required this.primaryLight,
    required this.primaryGradientEnd,
    required this.primaryTint,
    required this.primarySoft,
    required this.locationBlue,
    required this.textBody,
    required this.textHint,
    required this.dashboardBackground,
    required this.surfaceLight,
    required this.surfaceSubtle,
    required this.cardBorder,
    required this.borderStrong,
    required this.dangerSoft,
    required this.dangerBorder,
    required this.success,
    required this.successSoft,
    required this.successBorder,
    required this.successAccent,
    required this.statusActive,
    required this.statusCompleted,
    required this.warning,
    required this.warningSoft,
    required this.pageHorizontalPadding,
    required this.spacingMd,
    required this.spacingLg,
    required this.radiusMd,
    required this.primaryButtonHeight,
  });

  static const AppTokens light = AppTokens(
    primaryDark: AppColors.primaryDark,
    primaryLight: AppColors.primaryLight,
    primaryGradientEnd: AppColors.primaryGradientEnd,
    primaryTint: AppColors.primaryTint,
    primarySoft: AppColors.primarySoft,
    locationBlue: AppColors.locationBlue,
    textBody: AppColors.textBody,
    textHint: AppColors.textHint,
    dashboardBackground: AppColors.dashboardBackground,
    surfaceLight: AppColors.surfaceLight,
    surfaceSubtle: AppColors.surfaceSubtle,
    cardBorder: AppColors.cardBorder,
    borderStrong: AppColors.borderStrong,
    dangerSoft: AppColors.dangerSoft,
    dangerBorder: AppColors.dangerBorder,
    success: AppColors.success,
    successSoft: AppColors.successSoft,
    successBorder: AppColors.successBorder,
    successAccent: AppColors.successAccent,
    statusActive: AppColors.statusActive,
    statusCompleted: AppColors.statusCompleted,
    warning: AppColors.warning,
    warningSoft: AppColors.warningSoft,
    pageHorizontalPadding: AppDimensions.pageHorizontalPadding,
    spacingMd: AppDimensions.spacingMd,
    spacingLg: AppDimensions.spacingLg,
    radiusMd: AppDimensions.radiusMd,
    primaryButtonHeight: AppDimensions.primaryButtonHeight,
  );

  final Color primaryDark;
  final Color primaryLight;
  final Color primaryGradientEnd;
  final Color primaryTint;
  final Color primarySoft;
  final Color locationBlue;
  final Color textBody;
  final Color textHint;
  final Color dashboardBackground;
  final Color surfaceLight;
  final Color surfaceSubtle;
  final Color cardBorder;
  final Color borderStrong;
  final Color dangerSoft;
  final Color dangerBorder;
  final Color success;
  final Color successSoft;
  final Color successBorder;
  final Color successAccent;
  final Color statusActive;
  final Color statusCompleted;
  final Color warning;
  final Color warningSoft;
  final double pageHorizontalPadding;
  final double spacingMd;
  final double spacingLg;
  final double radiusMd;
  final double primaryButtonHeight;

  @override
  AppTokens copyWith({
    Color? primaryDark,
    Color? primaryLight,
    Color? primaryGradientEnd,
    Color? primaryTint,
    Color? primarySoft,
    Color? locationBlue,
    Color? textBody,
    Color? textHint,
    Color? dashboardBackground,
    Color? surfaceLight,
    Color? surfaceSubtle,
    Color? cardBorder,
    Color? borderStrong,
    Color? dangerSoft,
    Color? dangerBorder,
    Color? success,
    Color? successSoft,
    Color? successBorder,
    Color? successAccent,
    Color? statusActive,
    Color? statusCompleted,
    Color? warning,
    Color? warningSoft,
    double? pageHorizontalPadding,
    double? spacingMd,
    double? spacingLg,
    double? radiusMd,
    double? primaryButtonHeight,
  }) {
    return AppTokens(
      primaryDark: primaryDark ?? this.primaryDark,
      primaryLight: primaryLight ?? this.primaryLight,
      primaryGradientEnd: primaryGradientEnd ?? this.primaryGradientEnd,
      primaryTint: primaryTint ?? this.primaryTint,
      primarySoft: primarySoft ?? this.primarySoft,
      locationBlue: locationBlue ?? this.locationBlue,
      textBody: textBody ?? this.textBody,
      textHint: textHint ?? this.textHint,
      dashboardBackground: dashboardBackground ?? this.dashboardBackground,
      surfaceLight: surfaceLight ?? this.surfaceLight,
      surfaceSubtle: surfaceSubtle ?? this.surfaceSubtle,
      cardBorder: cardBorder ?? this.cardBorder,
      borderStrong: borderStrong ?? this.borderStrong,
      dangerSoft: dangerSoft ?? this.dangerSoft,
      dangerBorder: dangerBorder ?? this.dangerBorder,
      success: success ?? this.success,
      successSoft: successSoft ?? this.successSoft,
      successBorder: successBorder ?? this.successBorder,
      successAccent: successAccent ?? this.successAccent,
      statusActive: statusActive ?? this.statusActive,
      statusCompleted: statusCompleted ?? this.statusCompleted,
      warning: warning ?? this.warning,
      warningSoft: warningSoft ?? this.warningSoft,
      pageHorizontalPadding:
          pageHorizontalPadding ?? this.pageHorizontalPadding,
      spacingMd: spacingMd ?? this.spacingMd,
      spacingLg: spacingLg ?? this.spacingLg,
      radiusMd: radiusMd ?? this.radiusMd,
      primaryButtonHeight: primaryButtonHeight ?? this.primaryButtonHeight,
    );
  }

  @override
  AppTokens lerp(ThemeExtension<AppTokens>? other, double t) {
    if (other is! AppTokens) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t) ?? a;
    double d(double a, double b) => a + (b - a) * t;
    return AppTokens(
      primaryDark: c(primaryDark, other.primaryDark),
      primaryLight: c(primaryLight, other.primaryLight),
      primaryGradientEnd: c(primaryGradientEnd, other.primaryGradientEnd),
      primaryTint: c(primaryTint, other.primaryTint),
      primarySoft: c(primarySoft, other.primarySoft),
      locationBlue: c(locationBlue, other.locationBlue),
      textBody: c(textBody, other.textBody),
      textHint: c(textHint, other.textHint),
      dashboardBackground: c(dashboardBackground, other.dashboardBackground),
      surfaceLight: c(surfaceLight, other.surfaceLight),
      surfaceSubtle: c(surfaceSubtle, other.surfaceSubtle),
      cardBorder: c(cardBorder, other.cardBorder),
      borderStrong: c(borderStrong, other.borderStrong),
      dangerSoft: c(dangerSoft, other.dangerSoft),
      dangerBorder: c(dangerBorder, other.dangerBorder),
      success: c(success, other.success),
      successSoft: c(successSoft, other.successSoft),
      successBorder: c(successBorder, other.successBorder),
      successAccent: c(successAccent, other.successAccent),
      statusActive: c(statusActive, other.statusActive),
      statusCompleted: c(statusCompleted, other.statusCompleted),
      warning: c(warning, other.warning),
      warningSoft: c(warningSoft, other.warningSoft),
      pageHorizontalPadding: d(
        pageHorizontalPadding,
        other.pageHorizontalPadding,
      ),
      spacingMd: d(spacingMd, other.spacingMd),
      spacingLg: d(spacingLg, other.spacingLg),
      radiusMd: d(radiusMd, other.radiusMd),
      primaryButtonHeight: d(primaryButtonHeight, other.primaryButtonHeight),
    );
  }
}

/// Theme token accessors for widgets (audit B1).
extension AppThemeContext on BuildContext {
  AppTokens get tokens =>
      Theme.of(this).extension<AppTokens>() ?? AppTokens.light;

  ColorScheme get colorScheme => Theme.of(this).colorScheme;

  TextTheme get textTheme => Theme.of(this).textTheme;
}

/// Shared light theme removing Material 3 lavender surface tint and
/// setting Inter typography. Parkway tokens are folded into
/// [ColorScheme], component themes, and [AppTokens] (audit B1) so
/// built-in widgets consume the theme without per-widget restatement.
class AppTheme {
  AppTheme._();

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.surface,
      extensions: const <ThemeExtension<dynamic>>[AppTokens.light],
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        brightness: Brightness.light,
        primary: AppColors.primary,
        onPrimary: Colors.white,
        primaryContainer: AppColors.primaryTint,
        onPrimaryContainer: AppColors.primary,
        secondary: AppColors.primaryDark,
        onSecondary: Colors.white,
        secondaryContainer: AppColors.primarySoft,
        onSecondaryContainer: AppColors.textPrimary,
        tertiary: AppColors.success,
        onTertiary: Colors.white,
        tertiaryContainer: AppColors.successSoft,
        onTertiaryContainer: AppColors.success,
        surface: Colors.white,
        onSurface: AppColors.textPrimary,
        onSurfaceVariant: AppColors.textSecondary,
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: Colors.white,
        surfaceContainer: Colors.white,
        surfaceContainerHigh: AppColors.surfaceLight,
        surfaceContainerHighest: AppColors.surfaceSubtle,
        outline: AppColors.border,
        outlineVariant: AppColors.cardBorder,
        error: AppColors.danger,
        onError: Colors.white,
        errorContainer: AppColors.dangerSoft,
        onErrorContainer: AppColors.danger,
      ),
    );

    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: AppColors.textPrimary,
        displayColor: AppColors.textPrimary,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          side: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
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
      dividerTheme: const DividerThemeData(
        color: AppColors.cardBorder,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: AppColors.textBody),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: Colors.white,
        indicatorColor: AppColors.primaryTint,
        selectedIconTheme: const IconThemeData(color: AppColors.primary),
        unselectedIconTheme: const IconThemeData(
          color: AppColors.textSecondary,
        ),
        selectedLabelTextStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
        unselectedLabelTextStyle: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: AppColors.textSecondary,
        textColor: AppColors.textPrimary,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: AppColors.primarySoft,
        side: const BorderSide(color: AppColors.border),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.textBody,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        showCheckmark: false,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textPrimary,
          backgroundColor: Colors.white,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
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
