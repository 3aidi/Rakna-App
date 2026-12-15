import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../admin_reservation_helpers.dart';
import '../../widgets/booking_status_pill.dart';

class ReservationHeaderCell extends StatelessWidget {
  const ReservationHeaderCell(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Text(
      text,
      style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant, letterSpacing: 0.4),
    );
  }
}

class DenseReservationRow extends StatelessWidget {
  const DenseReservationRow({super.key, required this.item});

  final AdminReservationItem item;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final reservation = item.reservation;

    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(
        children: [
              Expanded(
                flex: 3,
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: AppColors.primaryTint,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        item.driverInitials,
                        style: textTheme.labelSmall?.copyWith(fontSize: 11, fontWeight: FontWeight.w700, color: colors.primary),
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
                            style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            item.driverEmail,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.normal, color: colors.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  item.areaName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: item.areaName == 'Unknown area' ? AppColors.textHint : AppColors.textBody, fontStyle: item.areaName == 'Unknown area' ? FontStyle.italic : FontStyle.normal),
                ),
              ),
              Expanded(
                flex: 1,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      item.spaceNumber,
                      style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  BookingUtils.formatShortDate(reservation.startTime),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onSurfaceVariant),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  BookingUtils.formatTimeRange(
                    reservation.startTime,
                    reservation.endTime,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onSurfaceVariant),
                ),
              ),
              Expanded(
                flex: 1,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    BookingUtils.formatEgp(reservation.totalPriceMinorUnits),
                    style: textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w700, color: item.displayStatus == BookingDisplayStatus.cancelled ? AppColors.textHint : AppColors.textPrimary, fontFeatures: const [FontFeature.tabularFigures()], decoration: item.displayStatus == BookingDisplayStatus.cancelled ? TextDecoration.lineThrough : null),
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: BookingStatusPill(status: item.displayStatus),
                ),
              ),
            ],
          ),
    );
  }
}
