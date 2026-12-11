import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Top header bar for the Admin Reservations screen: title, subtitle, search
/// input, refresh icon button, and Export button.
class ReservationsHeader extends StatelessWidget {
  const ReservationsHeader({
    super.key,
    required this.reservationsCount,
    required this.areasCount,
    required this.searchController,
    required this.hasSearchQuery,
    required this.isLoading,
    required this.onRefreshPressed,
    required this.onExportPressed,
  });

  final int reservationsCount;
  final int areasCount;
  final TextEditingController searchController;
  final bool hasSearchQuery;
  final bool isLoading;
  final VoidCallback onRefreshPressed;
  final VoidCallback onExportPressed;

  @override
  Widget build(BuildContext context) {
    final resLabel = reservationsCount == 1
        ? '1 reservation'
        : '$reservationsCount reservations';
    final areasLabel = areasCount == 1 ? '1 area' : '$areasCount areas';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Reservations',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '$resLabel · $areasLabel',
                style: const TextStyle(
                  fontSize: 13.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 16),
        SizedBox(
          width: 280,
          height: 44,
          child: TextField(
            controller: searchController,
            style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Search reservations',
              hintStyle: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textHint,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                size: 19,
                color: AppColors.textHint,
              ),
              suffixIcon: hasSearchQuery
                  ? IconButton(
                      onPressed: searchController.clear,
                      icon: const Icon(
                        Icons.close_rounded,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 0,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: AppColors.primary,
                  width: 1.4,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Tooltip(
          message: 'Refresh',
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: isLoading ? null : onRefreshPressed,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.refresh_rounded,
                  size: 20,
                  color: isLoading ? AppColors.textHint : AppColors.textBody,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        SizedBox(
          height: 44,
          child: ElevatedButton.icon(
            onPressed: onExportPressed,
            icon: const Icon(Icons.download_rounded, size: 18),
            label: const Text(
              'Export',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
