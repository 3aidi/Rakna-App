// Overview table of the newest bookings across all areas (latest 6 by
// creation time), with a "View all" jump to the Reservations screen.
// Rows arrive enriched and search-filtered from the dashboard screen.
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';
import '../../admin_reservation_helpers.dart';
import '../../widgets/booking_status_pill.dart';

/// Columns: driver, area, space, schedule, total, and status pill. The
/// status is the derived display status (Active/Upcoming/...), computed
/// when the dashboard loaded, not a field stored on the reservation.
///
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
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent bookings',
                      style: textTheme.titleLarge?.copyWith(fontSize: 17),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Latest reservations across all areas',
                      style: textTheme.bodySmall?.copyWith(fontSize: 12.5, color: colors.onSurfaceVariant),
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View all',
                      style: textTheme.labelLarge,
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

  /// Loading, error-with-retry, empty, or the table. The empty message
  /// distinguishes "search matched nothing" from "no bookings exist".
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

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(flex: 3, child: _TableHeaderCell('DRIVER')),
              Expanded(flex: 2, child: _TableHeaderCell('AREA')),
              Expanded(flex: 1, child: _TableHeaderCell('SPACE')),
              Expanded(flex: 2, child: _TableHeaderCell('SCHEDULE')),
              Expanded(
                flex: 1,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _TableHeaderCell('TOTAL'),
                ),
              ),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _TableHeaderCell('STATUS'),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.cardBorder),
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.cardBorder),
          _RecentBookingRow(data: rows[i]),
        ],
      ],
    );
  }
}

/// Uppercase column label; flex ratios in the header row mirror the data
/// rows below so columns stay aligned without a real Table widget.
class _TableHeaderCell extends StatelessWidget {
  const _TableHeaderCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Text(
      text,
      style: textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant, letterSpacing: 0.4),
    );
  }
}

/// One booking row: driver avatar/name/email, area, space chip, schedule,
/// EGP total (formatted from stored minor units), and status pill.
class _RecentBookingRow extends StatelessWidget {
  const _RecentBookingRow({required this.data});

  final AdminReservationItem data;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final reservation = data.reservation;
    final dateText = BookingUtils.formatShortDate(reservation.startTime);
    final timeRange = BookingUtils.formatTimeRange(
      reservation.startTime,
      reservation.endTime,
    );
    final total = BookingUtils.formatEgp(reservation.totalPriceMinorUnits);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    color: AppColors.primaryTint,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    data.driverInitials,
                    style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w700, color: colors.primary),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        data.driverName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.labelLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.driverEmail,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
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
              data.areaName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, color: AppColors.textBody),
            ),
          ),
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  data.spaceNumber,
                  style: textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              '$dateText · $timeRange',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, color: colors.onSurfaceVariant, fontFeatures: [FontFeature.tabularFigures()]),
            ),
          ),
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerRight,
              child: Text(
                total,
                style: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Align(
              alignment: Alignment.centerRight,
              child: BookingStatusPill(status: data.displayStatus),
            ),
          ),
        ],
      ),
    );
  }
}
