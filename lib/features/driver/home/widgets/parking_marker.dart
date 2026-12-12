import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Map pin widget displaying a parking area marker (`P`).
class ParkingMarkerPin extends StatelessWidget {
  const ParkingMarkerPin({super.key, required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: isSelected ? AppColors.markerSelected : AppColors.markerDefault,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: isSelected ? 3 : 2.5),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? Colors.black.withValues(alpha: 0.35)
                : Colors.black26,
            blurRadius: isSelected ? 10 : 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Text(
        'P',
        style: TextStyle(
          color: Colors.white,
          fontSize: isSelected ? 20 : 17,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
