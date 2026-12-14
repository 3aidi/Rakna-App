import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../constants/app_strings.dart';

/// Concrete location service backed by `geolocator` for retrieving the
/// driver's current geographic coordinates.
class LocationService {
  const LocationService();

  static const Duration _timeout = Duration(seconds: 10);

  /// Checks location services and permissions, requesting permission if needed,
  /// and returns either the current position or a user-readable error message.
  Future<({LatLng? position, String? error})> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        // Deep-link to system location settings instead of dead-ending.
        await Geolocator.openLocationSettings();
        return (
          position: null,
          error:
              'Location services are turned off. Enable GPS to center on your position.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        return (
          position: null,
          error:
              'Location permission was denied. You can still browse the map manually.',
        );
      }
      if (permission == LocationPermission.deniedForever) {
        // Deep-link to app settings where the permission can be re-enabled.
        await Geolocator.openAppSettings();
        return (
          position: null,
          error:
              'Location permission is permanently denied. Enable it in app settings to use My Location.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _timeout,
        ),
      );
      return (position: LatLng(pos.latitude, pos.longitude), error: null);
    } on TimeoutException {
      return (
        position: null,
        error:
            'Location request timed out. Move to an open area or try again.',
      );
    } catch (_) {
      return (position: null, error: AppStrings.determineLocationFailed);
    }
  }
}
