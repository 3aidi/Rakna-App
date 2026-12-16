// One tappable row inside a Profile menu card (About, Log Out).
// Display-only; ProfileScreen supplies icon, label, and action.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Reusable row displayed inside a rounded Profile card section.
/// Icon in a soft tile, label, and a trailing slot that is, in
/// priority order: a spinner while loading (Log Out in flight,
/// taps disabled), a trailing text value, a chevron, or nothing.
/// Destructive rows (Log Out) render red throughout.
class ProfileMenuItem extends StatelessWidget {
  const ProfileMenuItem({
    super.key,
    required this.icon,
    required this.label,
    this.onTap,
    this.trailingText,
    this.showChevron = true,
    this.isDestructive = false,
    this.isLoading = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final String? trailingText;
  final bool showChevron;
  final bool isDestructive;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final iconBg = isDestructive ? AppColors.dangerSoft : AppColors.primarySoft;
    final iconColor = isDestructive ? AppColors.danger : AppColors.primary;
    final textColor = isDestructive ? AppColors.danger : AppColors.textPrimary;

    return ListTile(
      onTap: (onTap == null || isLoading) ? null : onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      minLeadingWidth: 38,
      horizontalTitleGap: 14,
      leading: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: iconBg,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 20, color: iconColor),
      ),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodyMedium?.copyWith(
          fontSize: 15.5,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
      trailing: isLoading
          ? SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: iconColor,
              ),
            )
          : trailingText != null
          ? Text(
              trailingText!,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
                color: colors.onSurfaceVariant,
              ),
            )
          : showChevron
          ? const Icon(
              Icons.chevron_right,
              size: 22,
              color: AppColors.textHint,
            )
          : null,
    );
  }
}
