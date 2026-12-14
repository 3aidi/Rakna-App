import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../admin_reservation_helpers.dart';

/// Shared header label style for admin data tables (audit B2).
const TextStyle adminTableHeaderStyle = TextStyle(
  fontSize: 11.5,
  fontWeight: FontWeight.w600,
  letterSpacing: 0.4,
  color: AppColors.textSecondary,
);

/// Driver avatar + name/email cell shared by admin reservation tables.
class AdminDriverCell extends StatelessWidget {
  const AdminDriverCell({super.key, required this.item, this.avatarSize = 30});

  final AdminReservationItem item;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: avatarSize,
          height: avatarSize,
          decoration: const BoxDecoration(
            color: AppColors.primaryTint,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            item.driverInitials,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.driverName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                item.driverEmail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Space-number chip cell shared by admin reservation tables.
class AdminSpaceCell extends StatelessWidget {
  const AdminSpaceCell({super.key, required this.spaceNumber});

  final String spaceNumber;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          spaceNumber,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
