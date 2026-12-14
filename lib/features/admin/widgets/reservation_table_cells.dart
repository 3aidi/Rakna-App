import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../admin_reservation_helpers.dart';

/// Driver avatar + name/email cell shared by the admin reservation tables
/// (Recent bookings, Reservations). Styles are passed in by each table so
/// both keep their exact Phase 1 themed appearance.
class AdminDriverCell extends StatelessWidget {
  const AdminDriverCell({
    super.key,
    required this.item,
    required this.avatarSize,
    required this.avatarGap,
    required this.initialsStyle,
    required this.nameStyle,
    required this.emailStyle,
    this.nameEmailGap = 0,
  });

  final AdminReservationItem item;
  final double avatarSize;
  final double avatarGap;
  final TextStyle? initialsStyle;
  final TextStyle? nameStyle;
  final TextStyle? emailStyle;
  final double nameEmailGap;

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
          child: Text(item.driverInitials, style: initialsStyle),
        ),
        SizedBox(width: avatarGap),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                item.driverName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: nameStyle,
              ),
              if (nameEmailGap > 0) SizedBox(height: nameEmailGap),
              Text(
                item.driverEmail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: emailStyle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Space-number chip cell shared by the admin reservation tables.
class AdminSpaceCell extends StatelessWidget {
  const AdminSpaceCell({
    super.key,
    required this.spaceNumber,
    required this.padding,
    required this.textStyle,
  });

  final String spaceNumber;
  final EdgeInsets padding;
  final TextStyle? textStyle;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(spaceNumber, style: textStyle),
      ),
    );
  }
}
