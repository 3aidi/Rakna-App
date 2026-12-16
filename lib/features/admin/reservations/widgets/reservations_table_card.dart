// The Reservations screen's single card: title, search, refresh, status
// filter chips with counts, and the bookings table itself.
// Presentational: the screen owns loading, filtering, and counts, and
// passes everything in; this card reports taps back through callbacks.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/status_views.dart';
import '../../admin_reservation_helpers.dart';
import 'reservation_row.dart';

/// Mirrors the derived display statuses plus "all". Selecting a chip
/// filters rows by the status computed at load: Active is running now,
/// Upcoming starts later, Completed ended, Cancelled was cancelled.
///
/// Filter chips for the Admin Reservations table.
enum ReservationFilterTab { all, active, upcoming, completed, cancelled }

/// Chip counts describe all loaded reservations, while [items] is the
/// already-filtered subset actually shown; the footer contrasts the two
/// ("Showing X of Y reservations").
///
/// Filterable dense reservations table card with 44px rows and shared
/// loading/empty/error states.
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
                        '$allCount total ${allCount == 1 ? 'reservation' : 'reservations'} · Read-only',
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
                    controller: searchController,
                    style: textTheme.bodySmall?.copyWith(fontSize: 13.5),
                    decoration: InputDecoration(
                      // Search covers identity fields only; status is
                      // filtered with the chips below, not typed.
                      hintText: 'Search driver, email, area, or space...',
                      hintStyle: textTheme.bodySmall?.copyWith(color: AppColors.textHint),
                      prefixIcon: const Icon(
                        LucideIcons300.search,
                        size: 16,
                        color: AppColors.textHint,
                      ),
                      suffixIcon: hasSearchQuery
                          ? IconButton(
                              onPressed: searchController.clear,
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
                          LucideIcons300.refreshCw,
                          size: 17,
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
                _filterChip(context, 
                  label: 'All',
                  count: allCount,
                  isSelected: selectedFilter == ReservationFilterTab.all,
                  onTap: () => onFilterChanged(ReservationFilterTab.all),
                ),
                _filterChip(context, 
                  label: 'Active',
                  count: activeCount,
                  dotColor: AppColors.statusActive,
                  isSelected: selectedFilter == ReservationFilterTab.active,
                  onTap: () => onFilterChanged(ReservationFilterTab.active),
                ),
                _filterChip(context, 
                  label: 'Upcoming',
                  count: upcomingCount,
                  dotColor: AppColors.primary,
                  isSelected: selectedFilter == ReservationFilterTab.upcoming,
                  onTap: () => onFilterChanged(ReservationFilterTab.upcoming),
                ),
                _filterChip(context, 
                  label: 'Completed',
                  count: completedCount,
                  dotColor: AppColors.statusCompleted,
                  isSelected: selectedFilter == ReservationFilterTab.completed,
                  onTap: () => onFilterChanged(ReservationFilterTab.completed),
                ),
                _filterChip(context, 
                  label: 'Cancelled',
                  count: cancelledCount,
                  dotColor: AppColors.danger,
                  isSelected: selectedFilter == ReservationFilterTab.cancelled,
                  onTap: () => onFilterChanged(ReservationFilterTab.cancelled),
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

  /// One status chip: optional status dot, label, and total count.
  /// Selection is visual only here; the screen applies the filter.
  Widget _filterChip(
    BuildContext context, {
    required String label,
    required int count,
    Color? dotColor,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return FilterChip(
      selected: isSelected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: Colors.white,
      selectedColor: AppColors.primaryTint,
      side: BorderSide(
        color: isSelected ? AppColors.primaryTint : AppColors.cardBorder,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      label: Row(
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
    );
  }

  /// Loading, error-with-retry, empty, or the table. The empty message
  /// distinguishes active filters matching nothing from no bookings.
  Widget _buildBody(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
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
        Container(
          color: AppColors.surfaceLight,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
          child: const Row(
            children: [
              Expanded(flex: 3, child: ReservationHeaderCell('DRIVER')),
              Expanded(flex: 2, child: ReservationHeaderCell('AREA')),
              Expanded(flex: 1, child: ReservationHeaderCell('SPACE')),
              Expanded(flex: 1, child: ReservationHeaderCell('DATE')),
              Expanded(flex: 2, child: ReservationHeaderCell('TIME')),
              Expanded(
                flex: 1,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ReservationHeaderCell('TOTAL'),
                ),
              ),
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: ReservationHeaderCell('STATUS'),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.cardBorder),
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Divider(height: 1, color: AppColors.cardBorder),
          DenseReservationRow(item: items[i]),
        ],
        const Divider(height: 1, color: AppColors.cardBorder),
        Container(
          color: AppColors.surfaceLight,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Text(
            'Showing ${items.length} of $allCount reservations',
            style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
