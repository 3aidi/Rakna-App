// Shared building blocks for the booking sheet steps: header,
// round icon button, section title, and label/value detail row.
// Kept together so every step shares one look and the step files
// only describe their own content. All display-only.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top header row with optional back button, title/subtitle, and close button.
/// Back chevron appears only when [onBack] is given (step 1 has
/// nowhere to go back to); Close is always shown but can be
/// disabled with a null [onClose], e.g. while confirming.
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
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onBack != null) ...[
          BookingCircleIconButton(icon: Icons.chevron_left, onTap: onBack),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleLarge?.copyWith(fontSize: 19),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onSurfaceVariant),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        BookingCircleIconButton(icon: Icons.close, onTap: onClose),
      ],
    );
  }
}

/// Circular subtle-surface icon button used for Back and Close sheet actions.
/// A null [onTap] renders the button inert, which is how Review
/// locks navigation while a confirmation is in flight.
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
/// Used above the date strip, time wheels, and duration pills,
/// with the current value echoed on the right.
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
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        Text(
          trailing,
          style: textTheme.labelMedium?.copyWith(color: trailingColor),
        ),
      ],
    );
  }
}

/// Key-value summary row used in the Review and Confirmed booking steps.
/// Label left, bold value right, hairline divider underneath
/// (suppressed on the last row). A tappable value, like the space
/// row's "Change", is the only interactive part.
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
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final valueWidget = Text(
      value,
      textAlign: TextAlign.right,
      style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, color: valueColor),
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
                style: textTheme.bodySmall?.copyWith(fontSize: 13.5, color: colors.onSurfaceVariant),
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
