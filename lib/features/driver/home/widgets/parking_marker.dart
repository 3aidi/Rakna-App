import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Map pin widget displaying a parking area marker (`P`) with a pointer tip.
class ParkingMarkerPin extends StatelessWidget {
  const ParkingMarkerPin({super.key, required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final pinColor =
        isSelected ? AppColors.markerSelected : AppColors.markerDefault;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: isSelected ? 40 : 34,
          height: isSelected ? 40 : 34,
          decoration: BoxDecoration(
            color: pinColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white,
              width: isSelected ? 3 : 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: isSelected
                    ? Colors.black.withValues(alpha: 0.32)
                    : Colors.black26,
                blurRadius: isSelected ? 10 : 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            'P',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: Colors.white,
                  fontSize: isSelected ? 18 : 15,
                ),
          ),
        ),
        Transform.translate(
          offset: const Offset(0, -3),
          child: Transform.rotate(
            angle: 0.785398, // 45 deg diamond tip
            child: Container(
              width: 8,
              height: 8,
              color: pinColor,
            ),
          ),
        ),
      ],
    );
  }
}
