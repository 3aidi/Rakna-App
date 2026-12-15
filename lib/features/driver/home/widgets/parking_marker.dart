import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';

/// Map pin for a parking area: a code-drawn teardrop pin with a `P` in
/// its round head. The tip sits at the bottom center of the widget, so
/// anchoring the marker by its bottom center puts the tip exactly on
/// the area's location. No image asset, so it stays sharp at any zoom
/// and recolors for the selected state.
class ParkingMarkerPin extends StatelessWidget {
  const ParkingMarkerPin({super.key, required this.isSelected});

  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final pinColor =
        isSelected ? AppColors.markerSelected : AppColors.markerDefault;
    final width = isSelected ? 48.0 : 40.0;
    final height = isSelected ? 54.0 : 46.0;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: width,
      height: height,
      child: Stack(
        children: [
          CustomPaint(
            size: Size(width, height),
            painter: _PinPainter(
              color: pinColor,
              borderWidth: isSelected ? 3 : 2.5,
            ),
          ),
          // The P sits in the round head, whose diameter is the width.
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: width,
            child: Center(
              child: Text(
                'P',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontSize: isSelected ? 19 : 16,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PinPainter extends CustomPainter {
  const _PinPainter({required this.color, required this.borderWidth});

  final Color color;
  final double borderWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final inset = borderWidth / 2 + 1;
    final radius = size.width / 2 - inset;
    final center = Offset(size.width / 2, radius + inset);
    final tip = Offset(size.width / 2, size.height - inset);

    final path = Path()
      ..moveTo(tip.dx, tip.dy)
      ..quadraticBezierTo(
        center.dx - radius,
        center.dy + radius * 0.55,
        center.dx - radius,
        center.dy,
      )
      ..arcToPoint(
        Offset(center.dx + radius, center.dy),
        radius: Radius.circular(radius),
        clockwise: true,
      )
      ..quadraticBezierTo(
        center.dx + radius,
        center.dy + radius * 0.55,
        tip.dx,
        tip.dy,
      )
      ..close();

    canvas.drawShadow(path, Colors.black.withValues(alpha: 0.35), 3, false);
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = borderWidth,
    );
  }

  @override
  bool shouldRepaint(_PinPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.borderWidth != borderWidth;
}
