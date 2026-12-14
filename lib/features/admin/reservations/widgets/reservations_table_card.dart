import 'package:data_table_2/data_table_2.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../core/widgets/status_views.dart';
import '../../admin_reservation_helpers.dart';
import '../../widgets/booking_status_pill.dart';
import '../../widgets/reservation_table_cells.dart';

/// Filter chips for the Admin Reservations table.
enum ReservationFilterTab { all, active, upcoming, completed, cancelled }

/// Filterable dense reservations table card (PaginatedDataTable2) with
/// shared loading/empty/error states.
class ReservationsTableCard extends StatefulWidget {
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
    required this.cancelledCount,
    required this.items,
    required this.hasActiveFilters,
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
  final int cancelledCount;
  final List<AdminReservationItem> items;
  final bool hasActiveFilters;

  @override
  State<ReservationsTableCard> createState() => _ReservationsTableCardState();
}

class _ReservationsTableCardState extends State<ReservationsTableCard> {
  int? _sortColumnIndex;
  bool _sortAscending = true;
  int _rowsPerPage = 10;

  List<AdminReservationItem> get _sortedItems {
    final column = _sortColumnIndex;
    if (column == null) return widget.items;
    final items = List<AdminReservationItem>.of(widget.items);
    int compare(AdminReservationItem a, AdminReservationItem b) {
      final result = switch (column) {
        0 => a.driverName.toLowerCase().compareTo(b.driverName.toLowerCase()),
        1 => a.areaName.toLowerCase().compareTo(b.areaName.toLowerCase()),
        2 => a.spaceNumber.compareTo(b.spaceNumber),
        5 => a.reservation.totalPriceMinorUnits.compareTo(
          b.reservation.totalPriceMinorUnits,
        ),
        6 => a.displayStatus.name.compareTo(b.displayStatus.name),
        _ => a.reservation.startTime.compareTo(b.reservation.startTime),
      };
      return _sortAscending ? result : -result;
    }

    items.sort(compare);
    return items;
  }

  void _onSort(int columnIndex, bool ascending) {
    setState(() {
      _sortColumnIndex = columnIndex;
      _sortAscending = ascending;
    });
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
                      Text(
                        'Reservations',
                        style: textTheme.headlineMedium?.copyWith(height: 1.15),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${widget.allCount} total ${widget.allCount == 1 ? 'reservation' : 'reservations'} · Read-only',
                        style: textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                SizedBox(
                  width: 280,
                  height: 40,
                  child: TextField(
                    controller: widget.searchController,
                    style: textTheme.bodySmall?.copyWith(fontSize: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Search driver, email, area, or space...',
                      hintStyle: textTheme.bodySmall?.copyWith(color: AppColors.textHint),
                      prefixIcon: const Icon(
                        LucideIcons300.search,
                        size: 16,
                        color: AppColors.textHint,
                      ),
                      suffixIcon: widget.hasSearchQuery
                          ? IconButton(
                              onPressed: widget.searchController.clear,
                              icon: const Icon(
                                LucideIcons300.x,
                                size: 15,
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
                      onTap: widget.isLoading ? null : widget.onRefreshPressed,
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
                          LucideIcons300.refreshCw,
                          size: 17,
                          color: widget.isLoading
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
                  count: widget.allCount,
                  isSelected: widget.selectedFilter == ReservationFilterTab.all,
                  onTap: () => widget.onFilterChanged(ReservationFilterTab.all),
                ),
                _FilterChip(
                  label: 'Active',
                  count: widget.activeCount,
                  dotColor: AppColors.statusActive,
                  isSelected: widget.selectedFilter == ReservationFilterTab.active,
                  onTap: () => widget.onFilterChanged(ReservationFilterTab.active),
                ),
                _FilterChip(
                  label: 'Upcoming',
                  count: widget.upcomingCount,
                  dotColor: AppColors.primary,
                  isSelected: widget.selectedFilter == ReservationFilterTab.upcoming,
                  onTap: () => widget.onFilterChanged(ReservationFilterTab.upcoming),
                ),
                _FilterChip(
                  label: 'Completed',
                  count: widget.completedCount,
                  dotColor: AppColors.statusCompleted,
                  isSelected: widget.selectedFilter == ReservationFilterTab.completed,
                  onTap: () => widget.onFilterChanged(ReservationFilterTab.completed),
                ),
                _FilterChip(
                  label: 'Cancelled',
                  count: widget.cancelledCount,
                  dotColor: AppColors.danger,
                  isSelected: widget.selectedFilter == ReservationFilterTab.cancelled,
                  onTap: () => widget.onFilterChanged(ReservationFilterTab.cancelled),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.cardBorder),
          _buildBody(context),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    if (widget.isLoading) {
      return const StatusLoadingView(
        message: 'Loading reservations...',
        padding: EdgeInsets.symmetric(vertical: 48),
      );
    }

    if (widget.errorMessage != null) {
      return StatusErrorView(
        message: widget.errorMessage!,
        onRetry: widget.onRetry,
        padding: const EdgeInsets.symmetric(vertical: 40),
      );
    }

    if (widget.items.isEmpty) {
      return StatusEmptyView(
        icon: Icons.calendar_today_outlined,
        title: widget.hasActiveFilters
            ? 'No matching reservations'
            : 'No reservations yet',
        subtitle: widget.hasActiveFilters
            ? 'Try adjusting your filter or search query.'
            : 'Driver reservations across all areas will appear here.',
        iconContainerSize: 56,
        iconSize: 26,
        padding: const EdgeInsets.symmetric(vertical: 48),
      );
    }

    // PaginatedDataTable2 needs bounded height (screen scrolls vertically).
    // Heading 44 + page rows at the previous dense row height + paginator.
    return Column(
      children: [
        SizedBox(
          height: 620,
          child: PaginatedDataTable2(
            columnSpacing: 12,
            horizontalMargin: 20,
            minWidth: 900,
            headingRowHeight: 44,
            dataRowHeight: 52,
            dividerThickness: 1,
            showCheckboxColumn: false,
            renderEmptyRowsInTheEnd: false,
            headingRowColor: const WidgetStatePropertyAll<Color>(
              AppColors.surfaceLight,
            ),
            headingTextStyle: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.onSurfaceVariant,
              letterSpacing: 0.4,
            ),
            sortColumnIndex: _sortColumnIndex,
            sortAscending: _sortAscending,
            rowsPerPage: _rowsPerPage,
            availableRowsPerPage: const [10, 25, 50],
            onRowsPerPageChanged: (value) {
              if (value != null) setState(() => _rowsPerPage = value);
            },
            columns: [
              DataColumn2(label: Text('DRIVER'), size: ColumnSize.L, onSort: _onSort),
              DataColumn2(label: Text('AREA'), size: ColumnSize.M, onSort: _onSort),
              DataColumn2(label: Text('SPACE'), size: ColumnSize.S, onSort: _onSort),
              DataColumn2(label: Text('DATE'), size: ColumnSize.S, onSort: _onSort),
              DataColumn2(label: Text('TIME'), size: ColumnSize.M, onSort: _onSort),
              DataColumn2(label: Text('TOTAL'), size: ColumnSize.S, numeric: true, onSort: _onSort),
              DataColumn2(label: Text('STATUS'), size: ColumnSize.M, onSort: _onSort),
            ],
            source: _ReservationsDataSource(
              items: _sortedItems,
              textTheme: textTheme,
              colors: colors,
            ),
          ),
        ),
        const Divider(height: 1, color: AppColors.cardBorder),
        Container(
          color: AppColors.surfaceLight,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          alignment: Alignment.centerLeft,
          child: Text(
            'Showing ${widget.items.length} of ${widget.allCount} reservations',
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              color: colors.onSurfaceVariant,
            ),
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
    this.dotColor,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final Color? dotColor;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
              if (dotColor != null) ...[
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? colors.primary : AppColors.textBody,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '$count',
                style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: isSelected ? AppColors.primary : AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReservationsDataSource extends DataTableSource {
  _ReservationsDataSource({
    required this.items,
    required this.textTheme,
    required this.colors,
  });

  final List<AdminReservationItem> items;
  final TextTheme textTheme;
  final ColorScheme colors;

  @override
  DataRow? getRow(int index) {
    if (index >= items.length) return null;
    final item = items[index];
    final reservation = item.reservation;
    final isCancelled =
        item.displayStatus == DashboardBookingDisplayStatus.cancelled;
    return DataRow(
      cells: [
        DataCell(
          AdminDriverCell(
            item: item,
            avatarSize: 30,
            avatarGap: 10,
            initialsStyle: textTheme.labelSmall?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: colors.primary,
            ),
            nameStyle: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
            emailStyle: textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.normal,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        DataCell(
          Text(
            item.areaName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              color: item.areaName == 'Unknown area'
                  ? AppColors.textHint
                  : AppColors.textBody,
              fontStyle: item.areaName == 'Unknown area'
                  ? FontStyle.italic
                  : FontStyle.normal,
            ),
          ),
        ),
        DataCell(
          AdminSpaceCell(
            spaceNumber: item.spaceNumber,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            textStyle: textTheme.bodySmall?.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        DataCell(
          Text(
            BookingUtils.formatShortDate(reservation.startTime),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        DataCell(
          Text(
            BookingUtils.formatTimeRange(
              reservation.startTime,
              reservation.endTime,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodySmall?.copyWith(
              fontSize: 12.5,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        DataCell(
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              BookingUtils.formatEgp(reservation.totalPriceMinorUnits),
              style: textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: isCancelled
                    ? AppColors.textHint
                    : AppColors.textPrimary,
                fontFeatures: const [FontFeature.tabularFigures()],
                decoration: isCancelled ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ),
        DataCell(
          Align(
            alignment: Alignment.centerRight,
            child: BookingStatusPill(status: item.displayStatus),
          ),
        ),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;

  @override
  int get rowCount => items.length;

  @override
  int get selectedRowCount => 0;
}
