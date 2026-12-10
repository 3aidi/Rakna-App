import 'package:material_ui/material_ui.dart';

/// Map pin widget displaying a parking area marker (`P`).
class ParkingMarkerPin extends StatelessWidget {
  const ParkingMarkerPin({super.key, required this.isSelected});

  static const Color _markerGrey = Color(0xFF6B6B6B);
  static const Color _markerSelectedGrey = Color(0xFF3F3F3F);

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      decoration: BoxDecoration(
        color: isSelected ? _markerSelectedGrey : _markerGrey,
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
