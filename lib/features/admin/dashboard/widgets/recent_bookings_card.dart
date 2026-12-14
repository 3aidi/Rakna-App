import 'package:data_table_2/data_table_2.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';
import '../../admin_reservation_helpers.dart';
import '../../widgets/booking_status_pill.dart';
import '../../widgets/reservation_table_cells.dart';

/// Row 3 full-width card: Recent bookings table (newest 6).
class RecentBookingsCard extends StatelessWidget {
  const RecentBookingsCard({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.rows,
    required this.isFiltered,
    required this.onViewAll,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final List<AdminReservationItem> rows;
  final bool isFiltered;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent bookings',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Latest reservations across all areas',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onViewAll,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 6,
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View all',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(Icons.chevron_right_rounded, size: 18),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildBody(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const StatusLoadingView(
        message: 'Loading recent bookings...',
        padding: EdgeInsets.symmetric(vertical: 32),
      );
    }

    if (errorMessage != null) {
      return StatusErrorView(
        message: errorMessage!,
        onRetry: onRetry,
        padding: const EdgeInsets.symmetric(vertical: 28),
      );
    }

    if (rows.isEmpty) {
      return StatusEmptyView(
        icon: Icons.calendar_today_outlined,
        title: isFiltered
            ? 'No matching bookings found'
            : 'No bookings yet today',
        subtitle: isFiltered
            ? 'Try adjusting your search query.'
            : 'Recent driver reservations across all areas will appear here.',
        iconContainerSize: 52,
        iconSize: 24,
        padding: const EdgeInsets.symmetric(vertical: 28),
      );
    }

    // DataTable2 needs bounded height (admin screens scroll vertically).
    final tableHeight = 44.0 + rows.length * 57.0;
    return SizedBox(
      height: tableHeight,
      child: DataTable2(
        columnSpacing: 12,
        horizontalMargin: 0,
        minWidth: 760,
        headingRowHeight: 44,
        dataRowHeight: 57,
        dividerThickness: 1,
        showCheckboxColumn: false,
        headingTextStyle: adminTableHeaderStyle,
        columns: const [
          DataColumn2(label: Text('DRIVER'), size: ColumnSize.L),
          DataColumn2(label: Text('AREA'), size: ColumnSize.M),
          DataColumn2(label: Text('SPACE'), size: ColumnSize.S),
          DataColumn2(label: Text('SCHEDULE'), size: ColumnSize.M),
          DataColumn2(label: Text('TOTAL'), size: ColumnSize.S, numeric: true),
          DataColumn2(label: Text('STATUS'), size: ColumnSize.M),
        ],
        rows: [
          for (final data in rows)
            DataRow(
              cells: [
                DataCell(AdminDriverCell(item: data, avatarSize: 34)),
                DataCell(
                  Text(
                    data.areaName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textBody,
                    ),
                  ),
                ),
                DataCell(AdminSpaceCell(spaceNumber: data.spaceNumber)),
                DataCell(
                  Text(
                    '${BookingUtils.formatShortDate(data.reservation.startTime)}'
                    ' · ${BookingUtils.formatTimeRange(data.reservation.startTime, data.reservation.endTime)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textSecondary,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                DataCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      BookingUtils.formatEgp(
                        data.reservation.totalPriceMinorUnits,
                      ),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                DataCell(
                  Align(
                    alignment: Alignment.centerRight,
                    child: BookingStatusPill(status: data.displayStatus),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
