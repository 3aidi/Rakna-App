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

/// Named text-style tokens (audit B1 deletion pass).
///
/// Systematic scale: `s<size><weight><color>[extras]`, e.g.
/// [s135w600Primary] is 13.5/w600/textPrimary. Values are copied
/// verbatim from the inline styles they replaced, so visuals are
/// identical; being `static const`, they preserve const contexts.
/// Dynamic variants use `.copyWith(...)` on the closest base style.
// dart format off
class AppTextStyles {
  AppTextStyles._();
  static const s105HintTabular = TextStyle(fontSize: 10.5, color: AppColors.textHint, fontFeatures: [FontFeature.tabularFigures()]);
  static const s105w600Hint = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: AppColors.textHint);
  static const s105w700SecondaryLs08 = TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 0.8);
  static const s115 = TextStyle(fontSize: 11.5);
  static const s115Bold = TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold);
  static const s115Secondary = TextStyle(fontSize: 11.5, color: AppColors.textSecondary);
  static const s115w500Secondary = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const s115w600 = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600);
  static const s115w600SecondaryLs04 = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary, letterSpacing: 0.4);
  static const s115w600Success = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.success);
  static const s115w600White = TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white);
  static const s11w500Secondary = TextStyle(fontSize: 11, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const s11w600 = TextStyle(fontSize: 11, fontWeight: FontWeight.w600);
  static const s11w600Brand = TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.primary);
  static const s11w700Brand = TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary);
  static const s125Hint = TextStyle(fontSize: 12.5, color: AppColors.textHint);
  static const s125Secondary = TextStyle(fontSize: 12.5, color: AppColors.textSecondary);
  static const s125w600 = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600);
  static const s125w600Danger = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.danger);
  static const s125w600SecondaryTabular = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: AppColors.textSecondary, fontFeatures: [FontFeature.tabularFigures()]);
  static const s125w700Danger = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.danger);
  static const s125w700Success = TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.success);
  static const s12BoldBrand = TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary);
  static const s12Secondary = TextStyle(fontSize: 12, color: AppColors.textSecondary);
  static const s12w500Secondary = TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const s12w600 = TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
  static const s12w600Body = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textBody);
  static const s12w600Brand = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary);
  static const s12w600Danger = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.danger);
  static const s12w600Secondary = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textSecondary);
  static const s12w600Success = TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.success);
  static const s12w700Brand = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.primary);
  static const s12w700Primary = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static const s12w700SecondaryLs11 = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: AppColors.textSecondary, letterSpacing: 1.1);
  static const s13 = TextStyle(fontSize: 13);
  static const s135Body = TextStyle(fontSize: 13.5, color: AppColors.textBody);
  static const s135Primary = TextStyle(fontSize: 13.5, color: AppColors.textPrimary);
  static const s135Secondary = TextStyle(fontSize: 13.5, color: AppColors.textSecondary);
  static const s135SecondaryTabular = TextStyle(fontSize: 13.5, color: AppColors.textSecondary, fontFeatures: [FontFeature.tabularFigures()]);
  static const s135w500Secondary = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const s135w600 = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600);
  static const s135w600Primary = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const s135w600PrimaryTabular = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary, fontFeatures: [FontFeature.tabularFigures()]);
  static const s135w700 = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700);
  static const s135w700PrimaryTabular = TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontFeatures: [FontFeature.tabularFigures()]);
  static const s13Body = TextStyle(fontSize: 13, color: AppColors.textBody);
  static const s13Bold = TextStyle(fontSize: 13, fontWeight: FontWeight.bold);
  static const s13BoldBrand = TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary);
  static const s13BoldWhite = TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white);
  static const s13Danger = TextStyle(fontSize: 13, color: AppColors.danger);
  static const s13Secondary = TextStyle(fontSize: 13, color: AppColors.textSecondary);
  static const s13SecondaryH13 = TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.3);
  static const s13w500Danger = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.danger);
  static const s13w500Primary = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textPrimary);
  static const s13w500Secondary = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const s13w500SecondaryH12 = TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.textSecondary, height: 1.2);
  static const s13w600Danger = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.danger);
  static const s13w600Primary = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const s13w600Secondary = TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textSecondary);
  static const s13w700Danger = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.danger);
  static const s13w700Primary = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static const s13w700Tabular = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]);
  static const s14Body = TextStyle(fontSize: 14, color: AppColors.textBody);
  static const s14BoldArgb = TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color.fromARGB(255, 13, 19, 190));
  static const s14BoldBrand = TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary);
  static const s14BoldPrimary = TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const s14Hint = TextStyle(fontSize: 14, color: AppColors.textHint);
  static const s14Secondary = TextStyle(fontSize: 14, color: AppColors.textSecondary);
  static const s14SecondaryH145 = TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.45);
  static const s14w500PrimaryH135 = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary, height: 1.35);
  static const s14w500Secondary = TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const s14w600 = TextStyle(fontSize: 14, fontWeight: FontWeight.w600);
  static const s14w600Primary = TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppColors.textPrimary);
  static const s14w700Primary = TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static const s155w600 = TextStyle(fontSize: 15.5, fontWeight: FontWeight.w600);
  static const s15Bold = TextStyle(fontSize: 15, fontWeight: FontWeight.bold);
  static const s15BoldBrand = TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary);
  static const s15BoldPrimary = TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const s15BoldPrimaryTabular = TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.textPrimary, fontFeatures: [FontFeature.tabularFigures()]);
  static const s15BorderStrongH15 = TextStyle(fontSize: 15, color: AppColors.borderStrong, height: 1.5);
  static const s15Primary = TextStyle(fontSize: 15, color: AppColors.textPrimary);
  static const s15Secondary = TextStyle(fontSize: 15, color: AppColors.textSecondary);
  static const s15w500Secondary = TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: AppColors.textSecondary);
  static const s165BoldPrimary = TextStyle(fontSize: 16.5, fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const s16Bold = TextStyle(fontSize: 16, fontWeight: FontWeight.bold);
  static const s16BoldBrand = TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.primary);
  static const s16w700Primary = TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static const s17w700Primary = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static const s17w700PrimaryTabular = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.textPrimary, fontFeatures: [FontFeature.tabularFigures()]);
  static const s18Bold = TextStyle(fontSize: 18, fontWeight: FontWeight.bold);
  static const s18BoldBrand = TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.primary);
  static const s18BoldPrimary = TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const s18BoldPrimaryH12 = TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.2);
  static const s18w700Primary = TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.textPrimary);
  static const s19BoldPrimary = TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const s20BoldPrimary = TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const s20w800BrandLsM03 = TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.primary, letterSpacing: -0.3);
  static const s22BoldPrimary = TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const s22BoldPrimaryH12 = TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.2);
  static const s22w700PrimaryH115 = TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.15);
  static const s28BoldBlack = TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black);
  static const s28BoldWhiteLs05 = TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5);
  static const s28w700PrimaryH115 = TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: AppColors.textPrimary, height: 1.15);
  static const s30w800Primary = TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.textPrimary);
  static const s30w800PrimaryLsM05Tabular = TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppColors.textPrimary, letterSpacing: -0.5, fontFeatures: [FontFeature.tabularFigures()]);
  static const s32BoldWhiteH125 = TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white, height: 1.25);
  static const sBoldBrand = TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary);
  static const sBoldPrimary = TextStyle(fontWeight: FontWeight.bold, color: AppColors.textPrimary);
  static const sBoldWhite = TextStyle(fontWeight: FontWeight.bold, color: Colors.white);
  static const sDanger = TextStyle(color: AppColors.danger);
  static const sHint = TextStyle(color: AppColors.textHint);
  static const sSecondary = TextStyle(color: AppColors.textSecondary);
  static const sTabular = TextStyle(fontFeatures: const [FontFeature.tabularFigures()]);
  static const sw600Brand = TextStyle(fontWeight: FontWeight.w600, color: AppColors.primary);
  static const sw600Danger = TextStyle(fontWeight: FontWeight.w600, color: AppColors.danger);
}
/// Named decoration tokens + helpers (audit B1 deletion pass).
///
/// Const tokens are named `<color><radius>[<borderColor>Border]`;
/// helpers cover dynamic colors. Values verbatim from the inline
/// decorations they replaced.
class AppDecorations {
  AppDecorations._();
  static BoxDecoration circle(Color color) =>
      BoxDecoration(color: color, shape: BoxShape.circle);

  static BoxDecoration rounded(Color color, double radius) =>
      BoxDecoration(color: color, borderRadius: BorderRadius.circular(radius));

  static BoxDecoration bordered(
    Color color,
    double radius,
    Color borderColor, {
    double borderWidth = 1,
  }) => BoxDecoration(
    color: color,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: borderColor, width: borderWidth),
  );

  static const borderStrong2 = BoxDecoration(color: AppColors.borderStrong, borderRadius: BorderRadius.circular(2));
  static const brand10 = BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(10));
  static const dangerSoft10DangerBorder = BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.dangerBorder));
  static const dangerSoft12DangerBorder = BoxDecoration(color: AppColors.dangerSoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.dangerBorder));
  static const outline10CardBorder = BoxDecoration(borderRadius: BorderRadius.circular(10), border: Border.all(color: AppColors.cardBorder));
  static const outline12Border = BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.border));
  static const outline14CardBorder = BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.cardBorder));
  static const outline8Border = BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: AppColors.border));
  static const outlineCircleCardBorder = BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.cardBorder));
  static const outlineRadiusMdBorder = BoxDecoration(borderRadius: BorderRadius.circular(AppDimensions.radiusMd), border: Border.all(color: AppColors.border));
  static const primarySoft10 = BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10));
  static const primarySoft10PrimaryTintBorder = BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(10), border: Border.all( color: AppColors.primaryTint, ));
  static const primarySoft12 = BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(12));
  static const primarySoft14 = BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14));
  static const primarySoft14BrandBorderW15 = BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.primary, width: 1.5));
  static const primarySoft8 = BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(8));
  static const primarySoftCircle = BoxDecoration(color: AppColors.primarySoft, shape: BoxShape.circle);
  static const primaryTintCircle = BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle);
  static const statusActiveCircle = BoxDecoration(color: AppColors.statusActive, shape: BoxShape.circle);
  static const successAccentCircle = BoxDecoration(color: AppColors.successAccent, shape: BoxShape.circle);
  static const successSoft12SuccessBorder = BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.successBorder));
  static const successSoft20 = BoxDecoration(color: AppColors.successSoft, borderRadius: BorderRadius.circular(20));
  static const surfaceLight10 = BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(10));
  static const surfaceLight14Border = BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.border));
  static const surfaceSubtle12 = BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(12));
  static const surfaceSubtle14 = BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(14));
  static const surfaceSubtle20 = BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(20));
  static const surfaceSubtle8 = BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(8));
  static const surfaceSubtleCircle = BoxDecoration(color: AppColors.surfaceSubtle, shape: BoxShape.circle);
  static const white12CardBorder = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.cardBorder));
  static const white22CardBorder = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: AppColors.cardBorder));
  static const whiteRadiusMdBorder = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppDimensions.radiusMd), border: Border.all(color: AppColors.border));
  static const whiteRadiusMdCardBorder = BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(AppDimensions.radiusMd), border: Border.all(color: AppColors.cardBorder));
}
// dart format on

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
