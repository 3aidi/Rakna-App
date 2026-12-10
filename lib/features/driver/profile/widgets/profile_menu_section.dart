import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import 'profile_menu_item.dart';

/// Account section displaying driver actions in a white rounded card.
class ProfileMenuSection extends StatelessWidget {
  const ProfileMenuSection({
    super.key,
    required this.onMyBookingsPressed,
    required this.onLogOutPressed,
    this.isLoggingOut = false,
  });

  final VoidCallback onMyBookingsPressed;
  final VoidCallback onLogOutPressed;
  final bool isLoggingOut;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4, bottom: 10),
          child: Text(
            'ACCOUNT',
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
                  key: const Key('profile_my_bookings_item'),
                  icon: Icons.calendar_today_outlined,
                  label: 'My Bookings',
                  onTap: isLoggingOut ? null : onMyBookingsPressed,
                ),
                const Divider(
                  height: 1,
                  indent: 68,
                  color: AppColors.surfaceSubtle,
                ),
                ProfileMenuItem(
                  key: const Key('profile_log_out_item'),
                  icon: Icons.logout,
                  label: 'Log Out',
                  isDestructive: true,
                  showChevron: false,
                  isLoading: isLoggingOut,
                  onTap: onLogOutPressed,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
