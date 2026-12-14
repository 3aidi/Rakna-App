import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Percentage change or `"New"` badge pill shared by Admin Overview KPI cards.
class DeltaPill extends StatelessWidget {
  const DeltaPill({
    super.key,
    required this.percentChange,
    this.isNew = false,
    this.comparisonSuffix,
  });

  final int? percentChange;
  final bool isNew;
  final String? comparisonSuffix;

  @override
  Widget build(BuildContext context) {
    if (isNew) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.successSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          comparisonSuffix == null ? 'New' : 'New · $comparisonSuffix',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: AppColors.success,
          ),
        ),
      );
    }

    final value = percentChange!;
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
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
