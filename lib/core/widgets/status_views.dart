import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';

/// Shared loading state indicator used across screens and inline panels.
class StatusLoadingView extends StatelessWidget {
  const StatusLoadingView({
    super.key,
    this.message,
    this.compact = false,
    this.padding,
  });

  final String? message;
  final bool compact;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            if (message != null) ...[
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message!,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textBody,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(color: AppColors.primary),
        if (message != null) ...[
          const SizedBox(height: 14),
          Text(
            message!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ],
    );

    return Center(
      child: padding != null ? Padding(padding: padding!, child: content) : content,
    );
  }
}

/// Shared error state view with consistent danger icon and retry button.
class StatusErrorView extends StatelessWidget {
  const StatusErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = AppStrings.retry,
    this.compact = false,
    this.padding,
  });

  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final bool compact;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.danger,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textBody,
                ),
              ),
            ),
            if (onRetry != null)
              TextButton(
                onPressed: onRetry,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                ),
                child: Text(retryLabel),
              ),
          ],
        ),
      );
    }

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.error_outline, size: 40, color: AppColors.danger),
        const SizedBox(height: 12),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: Text(retryLabel),
          ),
        ],
      ],
    );

    return Center(
      child: padding != null ? Padding(padding: padding!, child: content) : content,
    );
  }
}

/// Shared empty state view with circular icon badge, title, subtitle, and
/// optional action button.
class StatusEmptyView extends StatelessWidget {
  const StatusEmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
    this.iconBackgroundColor = AppColors.primarySoft,
    this.iconColor = AppColors.primary,
    this.iconContainerSize = 64,
    this.iconSize = 30,
    this.extra,
    this.compact = false,
    this.padding,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;
  final Color iconBackgroundColor;
  final Color iconColor;
  final double iconContainerSize;
  final double iconSize;
  final Widget? extra;
  final bool compact;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Padding(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textSecondary, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textBody,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final buttonStyle = ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    );

    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: iconContainerSize,
          height: iconContainerSize,
          decoration: BoxDecoration(
            color: iconBackgroundColor,
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: iconSize, color: iconColor),
        ),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
        if (extra != null) ...[const SizedBox(height: 16), extra!],
        if (actionLabel != null && onAction != null) ...[
          const SizedBox(height: 18),
          if (actionIcon != null)
            ElevatedButton.icon(
              onPressed: onAction,
              icon: Icon(actionIcon, size: 18),
              label: Text(actionLabel!),
              style: buttonStyle,
            )
          else
            ElevatedButton(
              onPressed: onAction,
              style: buttonStyle,
              child: Text(actionLabel!),
            ),
        ],
      ],
    );

    return Center(
      child: padding != null ? Padding(padding: padding!, child: content) : content,
    );
  }
}
