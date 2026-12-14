import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

/// OpenStreetMap attribution required by the OSM tile usage policy.
/// Add as the last child of every [FlutterMap] that shows OSM tiles.
class OsmAttribution extends StatelessWidget {
  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) {
    return const RichAttributionWidget(
      attributions: [
        TextSourceAttribution('OpenStreetMap contributors'),
      ],
    );
  }
}
