import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/status_views.dart';
import '../../../../data/models/area_model.dart';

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
      child: _buildContent(),
    );
  }

  Widget _buildContent() {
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
            const Text(
              'Parking areas',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
                color: AppColors.textSecondary,
              ),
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
              style: const TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '· $totalSpaces ${totalSpaces == 1 ? 'space' : 'spaces'}',
              style: const TextStyle(
                fontSize: 13.5,
                color: AppColors.textSecondary,
              ),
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
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${topAreas[i].usedSpaces} / ${topAreas[i].totalSpaces} occupied',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(3),
                      child: LinearProgressIndicator(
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
