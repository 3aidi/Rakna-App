// Embedded MapTiler map inside the area form for picking the location.
// Stateless: the form owns the coordinates, this widget renders the pin
// it is given and reports taps back up.
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/map_constants.dart';

/// [initialCenter] only positions the camera on open; after that the
/// admin pans/zooms freely and the pin follows [point], which the form
/// derives from its latitude/longitude fields.
///
/// Embedded map for picking a parking area location in the area form.
/// Reports taps via [onTap]; the pin follows [point], so editing the
/// latitude/longitude fields moves it too.
class AreaLocationPicker extends StatelessWidget {
  const AreaLocationPicker({
    super.key,
    required this.mapController,
    required this.initialCenter,
    required this.point,
    required this.onTap,
  });

  final MapController mapController;
  final LatLng initialCenter;
  final LatLng? point;
  final void Function(TapPosition, LatLng) onTap;

  /// +/- zoom buttons step one level, clamped to the shared map zoom
  /// limits, keeping the current center so the pin stays in view.
  void _zoomPicker(double delta) {
    final camera = mapController.camera;
    final nextZoom = (camera.zoom + delta).clamp(
      MapConstants.minZoom,
      MapConstants.maxZoom,
    );
    mapController.move(camera.center, nextZoom);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(1),
        child: RepaintBoundary(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              height: 220,
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: mapController,
                    options: MapOptions(
                      initialCenter: initialCenter,
                      initialZoom: MapConstants.defaultZoom,
                      minZoom: MapConstants.minZoom,
                      maxZoom: MapConstants.maxZoom,
                      interactionOptions:
                          const InteractionOptions(
                        // Pan and zoom allowed, rotation disabled: a
                        // tilted map only makes pin placement harder.
                        flags: InteractiveFlag.all &
                            ~InteractiveFlag.rotate,
                      ),
                      onTap: onTap,
                    ),
                    children: [
                      // Same MapTiler tiles as the driver map, so the
                      // admin sees the area exactly as drivers will.
                      TileLayer(
                        urlTemplate:
                            MapConstants.maptilerTileUrl,
                        userAgentPackageName: MapConstants
                            .tileUserAgentPackageName,
                        tileDisplay:
                            const TileDisplay.instantaneous(),
                      ),
                      if (point != null)
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: point!,
                              width: 40,
                              height: 40,
                              child: const Icon(
                                Icons.location_pin,
                                size: 40,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                  // No valid coordinates yet: prompt instead of a pin.
                  if (point == null)
                    Positioned(
                      left: 10,
                      top: 10,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(
                              alpha: 0.92,
                            ),
                            borderRadius:
                                BorderRadius.circular(8),
                            border: Border.all(
                              color: AppColors.border,
                            ),
                          ),
                          child: Text(
                            'No pin placed yet',
                            style: textTheme.labelSmall?.copyWith(fontWeight: FontWeight.w500, color: colors.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ),
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Column(
                      children: [
                        _MapZoomButton(
                          icon: LucideIcons300.plus,
                          onTap: () => _zoomPicker(1),
                        ),
                        const SizedBox(height: 4),
                        _MapZoomButton(
                          icon: LucideIcons300.minus,
                          onTap: () => _zoomPicker(-1),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small square +/- button overlaid on the map corner.
class _MapZoomButton extends StatelessWidget {
  const _MapZoomButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 15, color: AppColors.textPrimary),
        ),
      ),
    );
  }
}
