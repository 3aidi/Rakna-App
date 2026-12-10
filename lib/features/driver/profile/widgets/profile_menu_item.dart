import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Reusable row displayed inside a rounded Profile card section.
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

  static const Color _destructiveColor = Color(0xFFDC2626);
  static const Color _destructiveSoft = Color(0xFFFEF2F2);

  @override
  Widget build(BuildContext context) {
    final iconBg = isDestructive ? _destructiveSoft : AppColors.primarySoft;
    final iconColor = isDestructive ? _destructiveColor : AppColors.primary;
    final textColor = isDestructive ? _destructiveColor : AppColors.textPrimary;

    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: iconBg,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
          if (isLoading)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: iconColor,
              ),
            )
          else if (trailingText != null)
            Text(
              trailingText!,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
            )
          else if (showChevron)
            const Icon(
              Icons.chevron_right,
              size: 22,
              color: AppColors.textHint,
            ),
        ],
      ),
    );

    if (onTap == null || isLoading) {
      return content;
    }

    return InkWell(onTap: onTap, child: content);
  }
}
