// Floating dropdown under the Explore search bar, with the same
// white surface, radius, and soft shadow: nearby suggestions or
// search results, nearest first with distance badges.
// Display-only; HomeScreen filters/sorts the loaded areas and
// handles selection (fly to pin, open its card).
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../data/models/area_model.dart';

/// Dropdown panel displaying nearby parking suggestions and local search results.
/// A blank query lists the nearest areas under "Nearby parking";
/// typing switches the header to "Search results" and matches by
/// name. Loading, load-error (with Retry), and no-match states
/// reuse the shared status views in compact form.
class SearchSuggestionsPanel extends StatelessWidget {
  const SearchSuggestionsPanel({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetryLoad,
    required this.query,
    required this.results,
    required this.onSelect,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetryLoad;
  final String query;
  final List<({AreaModel area, String distanceLabel})> results;
  final ValueChanged<AreaModel> onSelect;

  @override
  Widget build(BuildContext context) {
    final trimmedQuery = query.trim();

    return Material(
      color: Colors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 260),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.border),
        ),
        child: _buildBody(context, trimmedQuery),
      ),
    );
  }

  /// Picks the panel content by state: loading, error, empty
  /// (worded differently for blank vs typed query), else the list
  /// of tappable area rows with distance badges.
  Widget _buildBody(BuildContext context, String trimmedQuery) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    if (isLoading) {
      return const StatusLoadingView(
        message: AppStrings.loadingParkingAreas,
        compact: true,
      );
    }

    if (errorMessage != null) {
      return StatusErrorView(
        message: errorMessage!,
        onRetry: onRetryLoad,
        compact: true,
      );
    }

    if (results.isEmpty) {
      final emptyMessage = trimmedQuery.isEmpty
          ? AppStrings.noActiveParkingAreas
          : 'No parking areas found for "$trimmedQuery".';
      return StatusEmptyView(
        icon: Icons.local_parking_outlined,
        title: emptyMessage,
        compact: true,
      );
    }

    final headerText = trimmedQuery.isEmpty
        ? 'Nearby parking'
        : 'Search results';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            headerText,
            style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: colors.onSurfaceVariant),
          ),
        ),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: const EdgeInsets.only(bottom: 6),
            itemCount: results.length,
            separatorBuilder: (_, _) => const Divider(
              height: 1,
              indent: 56,
              color: AppColors.surfaceSubtle,
            ),
            itemBuilder: (context, index) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
              final entry = results[index];
              final area = entry.area;
              return InkWell(
                onTap: () => onSelect(area),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(
                          color: AppColors.primarySoft,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'P',
                          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold, color: colors.primary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              area.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.titleSmall,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              area.address,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          entry.distanceLabel,
                          style: textTheme.bodySmall?.copyWith(fontSize: 12, fontWeight: FontWeight.w600, color: colors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
