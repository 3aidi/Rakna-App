// Overview card summarizing parking supply: how many areas are active,
// their total spaces, and the three busiest areas right now.
// Receives precomputed values from the dashboard screen; fetches nothing.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../data/models/area_model.dart';

/// [usedSpaces] is the number of distinct spaces with a booking running
/// right now, computed by the dashboard; [totalSpaces] is the area's
/// capacity. Their ratio drives both ranking and the progress bar.
///
/// Occupancy summary row for a single parking area.
class AreaOccupancySummary {
  const AreaOccupancySummary({
    required this.area,
    required this.usedSpaces,
    required this.totalSpaces,
  });

  final AreaModel area;
  final int usedSpaces;
  final int totalSpaces;
}

/// What the admin sees: big active-area count, total spaces beside it,
/// then each top area with "used / total occupied" and a fill bar.
///
/// Row 2 left card (1fr): Active parking areas count, summed spaces, and top 3
/// areas by occupancy.
class ParkingAreasCard extends StatelessWidget {
  const ParkingAreasCard({
    super.key,
    required this.isLoading,
    required this.errorMessage,
    required this.onRetry,
    required this.activeAreasCount,
    required this.totalSpaces,
    required this.topAreas,
  });

  final bool isLoading;
  final String? errorMessage;
  final VoidCallback onRetry;
  final int activeAreasCount;
  final int totalSpaces;
  final List<AreaOccupancySummary> topAreas;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: _buildContent(context),
    );
  }

  /// The card's three states: loading, load error with retry, or data.
  /// Every Overview card follows this same pattern independently.
  Widget _buildContent(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    if (isLoading) {
      return const StatusLoadingView(message: 'Loading areas...');
    }

    if (errorMessage != null) {
      return StatusErrorView(message: errorMessage!, onRetry: onRetry);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Parking areas',
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
            ),
            const Spacer(),
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: const Icon(
                LucideIcons300.mapPin,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              '$activeAreasCount',
              style: textTheme.displayMedium,
            ),
            const SizedBox(width: 8),
            Text(
              '· $totalSpaces ${totalSpaces == 1 ? 'space' : 'spaces'}',
              style: textTheme.bodySmall?.copyWith(fontSize: 13.5, color: colors.onSurfaceVariant),
            ),
          ],
        ),
        const SizedBox(height: 14),
        const Divider(height: 1, color: AppColors.cardBorder),
        const SizedBox(height: 12),
        if (topAreas.isEmpty)
          const StatusEmptyView(
            icon: Icons.local_parking_outlined,
            title: 'No active parking areas yet',
            compact: true,
            padding: EdgeInsets.symmetric(vertical: 12),
          )
        else
          Column(
            children: [
              for (var i = 0; i < topAreas.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            topAreas[i].area.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelLarge,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${topAreas[i].usedSpaces} / ${topAreas[i].totalSpaces} occupied',
                          style: textTheme.labelMedium?.copyWith(color: colors.onSurfaceVariant, fontFeatures: [FontFeature.tabularFigures()]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
                        // Guard the division: a zero-capacity area shows
                        // an empty bar instead of NaN.
                        value: topAreas[i].totalSpaces > 0
                            ? (topAreas[i].usedSpaces / topAreas[i].totalSpaces)
                                  .clamp(0.0, 1.0)
                            : 0,
                        minHeight: 4,
                        backgroundColor: AppColors.surfaceSubtle,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
      ],
    );
  }
}
