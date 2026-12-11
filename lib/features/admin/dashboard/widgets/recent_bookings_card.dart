import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../data/models/reservation_model.dart';

/// Display classification used for Admin Overview booking badges.
enum DashboardBookingDisplayStatus { active, upcoming, completed, cancelled }

/// Enriched row data for the Recent Bookings table.
class RecentBookingRowData {
  const RecentBookingRowData({
    required this.reservation,
    required this.driverName,
    required this.driverSubtitle,
    required this.driverInitials,
    required this.areaName,
    required this.spaceNumber,
    required this.displayStatus,
  });

  final ReservationModel reservation;
  final String driverName;
  final String driverSubtitle;
  final String driverInitials;
  final String areaName;
  final String spaceNumber;
  final DashboardBookingDisplayStatus displayStatus;
}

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
  final List<RecentBookingRowData> rows;
  final bool isFiltered;
  final VoidCallback onViewAll;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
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
                        fontSize: 18,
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

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Expanded(flex: 3, child: _TableHeaderCell('DRIVER')),
              Expanded(flex: 2, child: _TableHeaderCell('AREA')),
              Expanded(flex: 1, child: _TableHeaderCell('SPACE')),
              Expanded(flex: 2, child: _TableHeaderCell('TIME')),
              Expanded(flex: 1, child: _TableHeaderCell('TOTAL')),
              Expanded(
                flex: 1,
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

class _TableHeaderCell extends StatelessWidget {
  const _TableHeaderCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.4,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _RecentBookingRow extends StatelessWidget {
  const _RecentBookingRow({required this.data});

  final RecentBookingRowData data;

  @override
  Widget build(BuildContext context) {
    final reservation = data.reservation;
    final timeRange = BookingUtils.formatTimeRange(
      reservation.startTime,
      reservation.endTime,
    );
    final total = BookingUtils.formatEgp(reservation.totalPriceMinorUnits);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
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
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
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
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.driverSubtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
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
              style: const TextStyle(fontSize: 13.5, color: AppColors.textBody),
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
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Text(
              timeRange,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Text(
              total,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Expanded(
            flex: 1,
            child: Align(
              alignment: Alignment.centerRight,
              child: _BookingStatusPill(status: data.displayStatus),
            ),
          ),
        ],
      ),
    );
  }
}

class _BookingStatusPill extends StatelessWidget {
  const _BookingStatusPill({required this.status});

  final DashboardBookingDisplayStatus status;

  @override
  Widget build(BuildContext context) {
    final ({String label, Color dot, Color fill, Color text}) style =
        switch (status) {
          DashboardBookingDisplayStatus.active => (
            label: 'Active',
            dot: AppColors.statusActive,
            fill: AppColors.successSoft,
            text: AppColors.success,
          ),
          DashboardBookingDisplayStatus.upcoming => (
            label: 'Upcoming',
            dot: AppColors.primary,
            fill: AppColors.primarySoft,
            text: AppColors.primary,
          ),
          DashboardBookingDisplayStatus.completed => (
            label: 'Completed',
            dot: AppColors.statusCompleted,
            fill: AppColors.surfaceSubtle,
            text: AppColors.textSecondary,
          ),
          DashboardBookingDisplayStatus.cancelled => (
            label: 'Cancelled',
            dot: AppColors.danger,
            fill: AppColors.dangerSoft,
            text: AppColors.danger,
          ),
        };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: style.fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: style.dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            style.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: style.text,
            ),
          ),
        ],
      ),
    );
  }
}
