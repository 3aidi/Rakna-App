import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../admin_reservation_helpers.dart';

/// Shared header label style for admin data tables (audit B2).
const TextStyle adminTableHeaderStyle = AppTextStyles.s115w600SecondaryLs04;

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
          decoration: AppDecorations.primaryTintCircle,
          alignment: Alignment.center,
          child: Text(
            item.driverInitials,
            style: AppTextStyles.s11w700Brand,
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
                style: AppTextStyles.s13w600Primary,
              ),
              Text(
                item.driverEmail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.s115Secondary,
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
        decoration: AppDecorations.surfaceSubtle8,
        child: Text(
          spaceNumber,
          style: AppTextStyles.s12w700Primary,
        ),
      ),
    );
  }
}
