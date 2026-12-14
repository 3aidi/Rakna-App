import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Shared confirmation dialog (audit B10).
///
/// Replaces the three hand-built Cancel/confirm [AlertDialog]s (delete area,
/// log out, cancel reservation) with one helper. Returns `true` only when
/// the user taps the confirm action.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancel',
  bool destructive = true,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(
            confirmLabel,
            style: destructive
                ? const TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w600,
                  )
                : null,
          ),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
