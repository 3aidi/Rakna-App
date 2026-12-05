import 'dart:async';

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../constants/app_strings.dart';

/// Outcome of a user-initiated current-location lookup.
enum LocationLookupStatus {
  success,
  servicesDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  error,
}

/// Result returned by [LocationService.getCurrentLocation].
class LocationLookupResult {
  const LocationLookupResult({
    required this.status,
    this.position,
    this.message,
  });

  final LocationLookupStatus status;
  final LatLng? position;
  final String? message;
}

/// Concrete location service backed by the `geolocator` plugin for retrieving
/// the driver's current geographic coordinates.
class LocationService {
  const LocationService({this.timeout = const Duration(seconds: 10)});

  final Duration timeout;

  /// Checks location services and permissions, requesting permission if needed,
  /// and returns the current location or an explanatory failure state.
  Future<LocationLookupResult> getCurrentLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationLookupResult(
          status: LocationLookupStatus.servicesDisabled,
          message: 'Location services are turned off. Enable GPS to center on your position.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          return const LocationLookupResult(
            status: LocationLookupStatus.permissionDenied,
            message: 'Location permission was denied. You can still browse the map manually.',
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationLookupResult(
          status: LocationLookupStatus.permissionDeniedForever,
          message: 'Location permission is permanently denied. Enable it in app settings to use My Location.',
        );
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      );
      return LocationLookupResult(
        status: LocationLookupStatus.success,
        position: LatLng(pos.latitude, pos.longitude),
      );
    } on TimeoutException {
      return const LocationLookupResult(
        status: LocationLookupStatus.timeout,
        message:
            'Location request timed out. Move to an open area or try again.',
      );
    } on LocationServiceDisabledException {
      return const LocationLookupResult(
        status: LocationLookupStatus.servicesDisabled,
        message: 'Location services are turned off. Enable GPS to center on your position.',
      );
    } on PermissionDeniedException {
      return const LocationLookupResult(
        status: LocationLookupStatus.permissionDenied,
        message: 'Location permission was denied. You can still browse the map manually.',
      );
    } catch (_) {
      return const LocationLookupResult(
        status: LocationLookupStatus.error,
        message: AppStrings.determineLocationFailed,
      );
    }
  }
}
