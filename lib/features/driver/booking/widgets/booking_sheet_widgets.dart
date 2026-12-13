import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top header row with optional back button, title/subtitle, and close button.
class BookingSheetHeader extends StatelessWidget {
  const BookingSheetHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onBack,
    this.onClose,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onBack != null) ...[
          BookingCircleIconButton(
            icon: Icons.chevron_left,
            onTap: onBack,
          ),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        BookingCircleIconButton(
          icon: Icons.close,
          onTap: onClose,
        ),
      ],
    );
  }
}

/// Circular subtle-surface icon button used for Back and Close sheet actions.
class BookingCircleIconButton extends StatelessWidget {
  const BookingCircleIconButton({
    super.key,
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceSubtle,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(icon, size: 18, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

/// Section header row with bold title on the left and hint/value on the right.
class BookingSectionTitle extends StatelessWidget {
  const BookingSectionTitle({
    super.key,
    required this.title,
    required this.trailing,
    this.trailingColor = AppColors.textSecondary,
  });

  final String title;
  final String trailing;
  final Color trailingColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        Text(
          trailing,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: trailingColor,
          ),
        ),
      ],
    );
  }
}

/// Key-value summary row used in the Review and Confirmed booking steps.
class BookingDetailRow extends StatelessWidget {
  const BookingDetailRow({
    super.key,
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
    this.onValueTap,
    this.showDivider = true,
  });

  final String label;
  final String value;
  final Color valueColor;
  final VoidCallback? onValueTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    final valueWidget = Text(
      value,
      textAlign: TextAlign.right,
      style: TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: valueColor,
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: onValueTap == null
                      ? valueWidget
                      : GestureDetector(onTap: onValueTap, child: valueWidget),
                ),
              ),
            ],
          ),
        ),
        if (showDivider)
          const Divider(height: 1, color: AppColors.surfaceSubtle),
      ],
    );
  }
}
