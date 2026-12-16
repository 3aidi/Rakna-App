// LocationService: the driver app's only GPS entry point.
// The home map's 'My Location' action calls this instead of touching
// geolocator directly, keeping permission handling and error wording
// in one testable place. Admin web never uses it.
import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../constants/app_strings.dart';

/// Concrete location service backed by `geolocator` for retrieving the
/// driver's current geographic coordinates.
///
/// Stateless and const-constructible: screens hold one instance and
/// call [getCurrentLocation] per tap; nothing is cached between calls.
class LocationService {
  const LocationService();

  // Cap the GPS wait so a weak signal fails with a message instead of
  // leaving the map hanging on a spinner indefinitely.
  static const Duration _timeout = Duration(seconds: 10);

  /// Checks location services and permissions, requesting permission if needed,
  /// and returns either the current position or a user-readable error message.
  ///
  /// Returns a record: exactly one of `position`/`error` is non-null,
  /// so the caller either centers the map or shows the error as a
  /// toast — no exception handling needed at the call site. Every
  /// failure mode gets its own actionable message (GPS off, denied,
  /// permanently denied, timeout) instead of one generic failure.
  Future<({LatLng? position, String? error})> getCurrentLocation() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return (
          position: null,
          error:
              'Location services are turned off. Enable GPS to center on your position.',
        );
      }

      // Ask only when permission is merely undecided/denied once; a
      // permanent denial cannot be re-prompted, only fixed in settings.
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
        return (
          position: null,
          error:
              'Location permission is permanently denied. Enable it in app settings to use My Location.',
        );
      }

      // High accuracy: centering the map a street away from the driver
      // would make nearby-area distances misleading.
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
      // Unknown platform errors collapse to one friendly message; the
      // raw exception is not useful (or safe) to show the driver.
    } catch (_) {
      return (position: null, error: AppStrings.determineLocationFailed);
    }
  }
}
