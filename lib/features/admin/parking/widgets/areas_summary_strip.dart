import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';

/// Summary stat cards above the Admin Areas table.
class AreasSummaryStrip extends StatelessWidget {
  const AreasSummaryStrip({super.key, required this.areas});

  final List<AreaModel> areas;

  @override
  Widget build(BuildContext context) {
    final totalSpaces = areas.fold<int>(0, (s, a) => s + a.totalSpaces);
    final avgMinor = areas.isEmpty
        ? 0
        : (areas.fold<int>(0, (s, a) => s + a.hourlyRateMinorUnits) /
                  areas.length)
              .round();
    return Row(
      children: [
        Expanded(
          child: _SummaryStatCard(
            label: 'Total Areas',
            value: '${areas.length}',
            icon: LucideIcons300.mapPin,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _SummaryStatCard(
            label: 'Total Capacity',
            value: '$totalSpaces spaces',
            icon: LucideIcons300.car,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _SummaryStatCard(
            label: 'Avg Hourly Rate',
            value: '${BookingUtils.formatEgp(avgMinor)} / hr',
            icon: LucideIcons300.banknote,
          ),
        ),
      ],
    );
  }
  }

class _SummaryStatCard extends StatelessWidget {
  const _SummaryStatCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 18, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(fontSize: 12, color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: textTheme.titleLarge?.copyWith(fontSize: 17, fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
