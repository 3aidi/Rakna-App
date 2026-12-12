import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../data/models/area_model.dart';
import '../../../../data/models/reservation_model.dart';
import '../../widgets/booking_status_pill.dart';

/// Filter chips for the Admin Reservations table.
enum ReservationFilterTab { all, active, upcoming, completed }

/// Enriched reservation item rendered in the Reservations table and detail drawer.
class AdminReservationItem {
  const AdminReservationItem({
    required this.reservation,
    required this.area,
    required this.areaName,
    required this.spaceNumber,
    required this.driverName,
    required this.driverEmail,
    required this.driverInitials,
    required this.displayStatus,
  });

  final ReservationModel reservation;
  final AreaModel? area;
  final String areaName;
  final String spaceNumber;
  final String driverName;
  final String driverEmail;
  final String driverInitials;
  final DashboardBookingDisplayStatus displayStatus;
}

/// Filterable dense reservations table card with 44px rows, hover/selection
/// tinting, and shared loading/empty/error states.
class ReservationsTableCard extends StatelessWidget {
  const ReservationsTableCard({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.searchController,
    required this.hasSearchQuery,
    required this.onRefreshPressed,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.allCount,
    required this.activeCount,
    required this.upcomingCount,
    required this.completedCount,
    required this.items,
    required this.selectedReservationId,
    required this.hasActiveFilters,
    required this.onRowSelected,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final TextEditingController searchController;
  final bool hasSearchQuery;
  final VoidCallback onRefreshPressed;
  final ReservationFilterTab selectedFilter;
  final ValueChanged<ReservationFilterTab> onFilterChanged;
  final int allCount;
  final int activeCount;
  final int upcomingCount;
  final int completedCount;
  final List<AdminReservationItem> items;
  final String? selectedReservationId;
  final bool hasActiveFilters;
  final ValueChanged<AdminReservationItem> onRowSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Reservations',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _StatusCountBadge(
                            dotColor: AppColors.statusActive,
                            label: 'Active',
                            count: activeCount,
                          ),
                          _StatusCountBadge(
                            dotColor: AppColors.primary,
                            label: 'Upcoming',
                            count: upcomingCount,
                          ),
                          _StatusCountBadge(
                            dotColor: AppColors.statusCompleted,
                            label: 'Completed',
                            count: completedCount,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 260,
                  height: 40,
                  child: TextField(
                    controller: searchController,
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search reservations',
                      hintStyle: const TextStyle(
                        fontSize: 13.5,
                        color: AppColors.textHint,
                      ),
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        size: 18,
                        color: AppColors.textHint,
                      ),
                      suffixIcon: hasSearchQuery
                          ? IconButton(
                              onPressed: searchController.clear,
                              icon: const Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                            )
                          : null,
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.cardBorder,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: AppColors.primary,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Tooltip(
                  message: 'Refresh',
                  child: Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: isLoading ? null : onRefreshPressed,
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.refresh_rounded,
                          size: 19,
                          color: isLoading
                              ? AppColors.textHint
                              : AppColors.textBody,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _FilterChip(
                  label: 'All',
                  count: allCount,
                  isSelected: selectedFilter == ReservationFilterTab.all,
                  onTap: () => onFilterChanged(ReservationFilterTab.all),
                ),
                _FilterChip(
                  label: 'Active',
                  count: activeCount,
                  isSelected: selectedFilter == ReservationFilterTab.active,
                  onTap: () => onFilterChanged(ReservationFilterTab.active),
                ),
                _FilterChip(
                  label: 'Upcoming',
                  count: upcomingCount,
                  isSelected: selectedFilter == ReservationFilterTab.upcoming,
                  onTap: () => onFilterChanged(ReservationFilterTab.upcoming),
                ),
                _FilterChip(
                  label: 'Completed',
                  count: completedCount,
                  isSelected: selectedFilter == ReservationFilterTab.completed,
                  onTap: () => onFilterChanged(ReservationFilterTab.completed),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),
          _buildBody(),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const StatusLoadingView(
        message: 'Loading reservations...',
        padding: EdgeInsets.symmetric(vertical: 48),
      );
    }

    if (errorMessage != null) {
      return StatusErrorView(
        message: errorMessage!,
        onRetry: onRetry,
        padding: const EdgeInsets.symmetric(vertical: 40),
      );
    }

    if (items.isEmpty) {
      return StatusEmptyView(
        icon: Icons.calendar_today_outlined,
        title: hasActiveFilters
            ? 'No matching reservations'
            : 'No reservations yet',
        subtitle: hasActiveFilters
            ? 'Try adjusting your filter or search query.'
            : 'Driver reservations across all areas will appear here.',
        iconContainerSize: 56,
        iconSize: 26,
        padding: const EdgeInsets.symmetric(vertical: 48),
      );
    }

    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: Row(
            children: [
              Expanded(flex: 3, child: _HeaderCell('DRIVER')),
              Expanded(flex: 2, child: _HeaderCell('AREA')),
              Expanded(flex: 1, child: _HeaderCell('SPACE')),
              Expanded(flex: 1, child: _HeaderCell('DATE')),
              Expanded(flex: 2, child: _HeaderCell('TIME')),
              Expanded(flex: 1, child: _HeaderCell('TOTAL')),
              Expanded(
                flex: 1,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: _HeaderCell('STATUS'),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.cardBorder),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.cardBorder),
          _DenseReservationRow(
            item: items[i],
            isSelected:
                selectedReservationId != null &&
                items[i].reservation.id == selectedReservationId,
            onTap: () => onRowSelected(items[i]),
          ),
        ],
      ],
    );
  }
}

class _StatusCountBadge extends StatelessWidget {
  const _StatusCountBadge({
    required this.dotColor,
    required this.label,
    required this.count,
  });

  final Color dotColor;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(width: 5),
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isSelected ? AppColors.primaryTint : Colors.white,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: isSelected ? AppColors.primaryTint : AppColors.cardBorder,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? AppColors.primary : AppColors.textBody,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.4,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _DenseReservationRow extends StatefulWidget {
  const _DenseReservationRow({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  final AdminReservationItem item;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  State<_DenseReservationRow> createState() => _DenseReservationRowState();
}

class _DenseReservationRowState extends State<_DenseReservationRow> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final reservation = item.reservation;
    final bgColor = widget.isSelected
        ? AppColors.primarySoft
        : (_isHovered ? AppColors.surfaceLight : Colors.white);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          decoration: BoxDecoration(
            color: bgColor,
            border: widget.isSelected
                ? const Border(
                    left: BorderSide(color: AppColors.primary, width: 3),
                  )
                : null,
          ),
          padding: EdgeInsets.fromLTRB(
            widget.isSelected ? 17 : 20,
            6,
            20,
            6,
          ),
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
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  item.areaName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textBody,
                  ),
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
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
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
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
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
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Text(
                  BookingUtils.formatEgp(reservation.totalPriceMinorUnits),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Expanded(
                flex: 1,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: BookingStatusPill(status: item.displayStatus),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
