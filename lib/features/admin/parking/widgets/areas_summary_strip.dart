// Three headline stats above the areas table: total areas, total
// capacity in spaces, and average hourly rate.
// Computed from the already-loaded list; fetches nothing itself.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/booking_utils.dart';
import '../../../../data/models/area_model.dart';

/// Covers all areas including inactive ones, matching the table below
/// (the dashboard's capacity figure counts active areas only). The
/// average rate is a simple mean per area, not weighted by space count.
///
/// Summary stat cards above the Admin Areas table.
class AreasSummaryStrip extends StatelessWidget {
  const AreasSummaryStrip({super.key, required this.areas});

  final List<AreaModel> areas;

  @override
  Widget build(BuildContext context) {
    final totalSpaces = areas.fold<int>(0, (s, a) => s + a.totalSpaces);
    // Mean of stored minor-unit rates, rounded once at the end; the
    // empty guard keeps a zero-area account from dividing by zero.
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

/// One stat card: icon chip, small label, and the headline value.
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
