// Small trend badge on the Overview KPI cards (revenue, bookings).
// Purely presentational: the dashboard computes the percent change and
// this widget only decides how it looks.
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Shows either a signed percent change or a "New" badge when the previous
/// period was zero and a percent would be meaningless (division by zero).
///
/// Percentage change or `"New"` badge pill shared by Admin Overview KPI cards.
class DeltaPill extends StatelessWidget {
  const DeltaPill({
    super.key,
    required this.percentChange,
    this.isNew = false,
    this.comparisonSuffix,
  });

  /// Null only when [isNew] is true; the build force-unwraps it otherwise.
  final int? percentChange;
  final bool isNew;
  final String? comparisonSuffix;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    // Growth from nothing: a green "New" badge instead of "+100%".
    if (isNew) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.successSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          comparisonSuffix == null ? 'New' : 'New · $comparisonSuffix',
          style: textTheme.labelSmall?.copyWith(color: colors.tertiary),
        ),
      );
    }

    final value = percentChange!;
    // Direction drives everything: red/trending-down versus
    // green/trending-up, with the label showing the absolute percent.
    final isNegative = value < 0;
    final bgColor = isNegative ? AppColors.dangerSoft : AppColors.successSoft;
    final fgColor = isNegative ? AppColors.danger : AppColors.success;
    final icon = isNegative
        ? LucideIcons300.trendingDown
        : LucideIcons300.trendingUp;
    final label = comparisonSuffix == null
        ? '${value.abs()}%'
        : '${value.abs()}% $comparisonSuffix';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13.5, color: fgColor),
          const SizedBox(width: 4),
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(color: fgColor),
          ),
        ],
      ),
    );
  }
}
