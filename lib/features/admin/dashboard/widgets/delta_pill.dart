import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Percentage change or `"New"` badge pill shared by Admin Overview KPI cards.
class DeltaPill extends StatelessWidget {
  const DeltaPill({
    super.key,
    required this.percentChange,
    this.isNew = false,
  });

  final int? percentChange;
  final bool isNew;

  @override
  Widget build(BuildContext context) {
    if (isNew) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.successSoft,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'New',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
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
        ? Icons.keyboard_arrow_down_rounded
        : Icons.keyboard_arrow_up_rounded;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fgColor),
          const SizedBox(width: 2),
          Text(
            '${value.abs()}%',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: fgColor,
            ),
          ),
        ],
      ),
    );
  }
}
