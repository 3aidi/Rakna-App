// App toast: the single feedback popup for both Rakna apps.
// Screens call showToast instead of configuring toastification
// themselves, so success/error/info messages always share one look,
// one duration, and one placement rule per platform.
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../constants/app_colors.dart';

/// Semantic severity variants supported by [showToast].
/// Callers pick a meaning, never colors: the palette below maps each
/// variant to its icon and AppColors triplet.
enum ToastType { success, error, info }

/// Displays a single themed toast notification on [context] that auto-closes
/// after 4 seconds.
///
/// [message] is shown verbatim, so pass user-readable text (repository
/// errors are already mapped to friendly messages before this point).
/// Any toast already on screen is dismissed first: feedback replaces,
/// never stacks, so the newest result is the one the driver reads.
void showToast(
  BuildContext context,
  String message,
  ToastType type,
) {
    final textTheme = Theme.of(context).textTheme;
  final style = _ToastPalette.fromType(type);
  // Placement differs by app: admin web anchors toasts bottom-right
  // like a desktop notification, the driver app uses the package
  // default. The admin shell configures topRight, which is how this
  // helper recognizes it; plain web with no config also counts as admin.
  final configuredAlignment =
      ToastificationConfigProvider.maybeOf(context)?.config.alignment;
  final isAdminWeb =
      configuredAlignment == Alignment.topRight ||
      (configuredAlignment == null && kIsWeb);

  // Clear the previous toast instantly so rapid actions (save, then
  // error) never queue up stale messages behind the current one.
  toastification.dismissAll(delayForAnimation: false);
  toastification.show(
    context: context,
    alignment: isAdminWeb ? Alignment.bottomRight : null,
    margin: isAdminWeb ? const EdgeInsets.fromLTRB(16, 8, 24, 12) : null,
    sizeConstraints: isAdminWeb
        ? const BoxConstraints(minHeight: 64.0, maxWidth: 360.0)
        : null,
    type: style.toastificationType,
    style: ToastificationStyle.flat,
    autoCloseDuration: const Duration(seconds: 4),
    title: Text(
      message,
      softWrap: true,
      maxLines: 10,
      style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500, height: 1.35),
    ),
    icon: Icon(style.icon, color: style.primaryColor, size: 22),
    primaryColor: style.primaryColor,
    backgroundColor: style.backgroundColor,
    foregroundColor: AppColors.textPrimary,
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: style.borderColor),
    boxShadow: const [
      BoxShadow(
        color: Color(0x14111827),
        blurRadius: 16,
        offset: Offset(0, 6),
      ),
    ],
    showProgressBar: false,
    dragToClose: true,
    pauseOnHover: true,
  );
}

/// Resolved colors/icon for one [ToastType]; private so screens cannot
/// invent off-brand combinations — they choose a severity, this picks
/// the matching success/danger/brand triplet from [AppColors].
class _ToastPalette {
  const _ToastPalette({
    required this.toastificationType,
    required this.primaryColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.icon,
  });

  final ToastificationType toastificationType;
  final Color primaryColor;
  final Color backgroundColor;
  final Color borderColor;
  final IconData icon;

  /// Maps each severity to its toastification type, colors, and icon.
  /// The switch is exhaustive: adding a [ToastType] forces a palette.
  factory _ToastPalette.fromType(ToastType type) {
    return switch (type) {
      ToastType.success => const _ToastPalette(
        toastificationType: ToastificationType.success,
        primaryColor: AppColors.success,
        backgroundColor: AppColors.successSoft,
        borderColor: AppColors.successBorder,
        icon: Icons.check_circle_outline_rounded,
      ),
      ToastType.error => const _ToastPalette(
        toastificationType: ToastificationType.error,
        primaryColor: AppColors.danger,
        backgroundColor: AppColors.dangerSoft,
        borderColor: AppColors.dangerBorder,
        icon: Icons.error_outline_rounded,
      ),
      ToastType.info => const _ToastPalette(
        toastificationType: ToastificationType.info,
        primaryColor: AppColors.primary,
        backgroundColor: AppColors.primarySoft,
        borderColor: AppColors.primaryTint,
        icon: Icons.info_outline_rounded,
      ),
    };
  }
}
