// RaknaLogo: the brand mark, rendered from the bundled PNG asset.
// Auth screens, the admin rail, and headers share this widget so the
// logo asset path and sizing rules exist in exactly one place.
import 'package:material_ui/material_ui.dart';

/// Shared internal Rakna brand logo used across the Driver and Admin apps.
///
/// [size] is the square edge length in logical pixels; the image keeps
/// its aspect ratio inside that box (`BoxFit.contain`).
class RaknaLogo extends StatelessWidget {
  const RaknaLogo({super.key, this.size = 40});

  /// Bundled logo asset; must stay declared in `pubspec.yaml`.
  static const String assetPath = 'assets/icon/rakna_logo.png';

  /// Width and height of the square box the logo is fitted into.
  final double size;

  @override
  Widget build(BuildContext context) {
    // Decode the PNG near its display size (size x pixel ratio, capped)
    // instead of full resolution: sharper than 1x, far less memory.
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheSize = (size * devicePixelRatio).round().clamp(1, 512);

    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      cacheWidth: cacheSize,
    );
  }
}
