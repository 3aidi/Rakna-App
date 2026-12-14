import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:toastification/toastification.dart';

import '../constants/app_colors.dart';

/// Semantic severity variants supported by [showToast].
enum ToastType { success, error, info }

/// Displays a single themed toast notification on [context] that auto-closes
/// after 4 seconds.
void showToast(
  BuildContext context,
  String message,
  ToastType type,
) {
  final style = _ToastPalette.fromType(type);
  final configuredAlignment =
      ToastificationConfigProvider.maybeOf(context)?.config.alignment;
  final isAdminWeb =
      configuredAlignment == Alignment.topRight ||
      (configuredAlignment == null && kIsWeb);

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
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w500,
        height: 1.35,
      ),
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
