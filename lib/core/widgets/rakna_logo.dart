import 'package:material_ui/material_ui.dart';

/// Shared internal Rakna brand logo used across the Driver and Admin apps.
class RaknaLogo extends StatelessWidget {
  const RaknaLogo({
    super.key,
    this.size = 40,
    this.semanticLabel = 'Rakna logo',
  });

  static const String assetPath = 'assets/icon/rakna_logo.png';

  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
    final cacheSize = (size * devicePixelRatio).round().clamp(1, 512);

    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      cacheWidth: cacheSize,
      semanticLabel: semanticLabel,
    );
  }
}
