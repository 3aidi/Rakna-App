import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import 'profile_menu_item.dart';

/// About section displaying application information and version in a white
/// rounded card.
class ProfileAboutSection extends StatelessWidget {
  const ProfileAboutSection({
    super.key,
    required this.appVersion,
    required this.onAboutPressed,
  });

  final String appVersion;
  final VoidCallback onAboutPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'ABOUT',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
            border: Border.all(color: AppColors.surfaceSubtle),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProfileMenuItem(
                  key: const Key('profile_about_item'),
                  icon: Icons.info_outline,
                  label: 'About Rakna',
                  onTap: onAboutPressed,
                ),
                const Divider(
                  height: 1,
                  indent: 68,
                  color: AppColors.surfaceSubtle,
                ),
                ProfileMenuItem(
                  key: const Key('profile_version_item'),
                  icon: Icons.notes,
                  label: 'App Version',
                  trailingText: appVersion,
                  showChevron: false,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
