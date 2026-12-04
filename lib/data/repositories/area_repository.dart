import '../models/area_model.dart';

/// Geographic bounding box representing the currently visible map viewport.
class GeoViewportBounds {
  const GeoViewportBounds({
    required this.south,
    required this.west,
    required this.north,
    required this.east,
  });

  final double south;
  final double west;
  final double north;
  final double east;

  /// Returns `true` if ([latitude], [longitude]) falls within these bounds.
  bool contains(double latitude, double longitude) {
    return latitude >= south &&
        latitude <= north &&
        longitude >= west &&
        longitude <= east;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeoViewportBounds &&
          south == other.south &&
          west == other.west &&
          north == other.north &&
          east == other.east;

  @override
  int get hashCode => Object.hash(south, west, north, east);
}

/// Exception thrown by [AreaRepository] with a user-readable error message.
class AreaRepositoryException implements Exception {
  const AreaRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Repository contract for querying parking area records.
abstract class AreaRepository {
  /// Returns active [AreaModel] records inside [bounds].
  Future<List<AreaModel>> getActiveAreasInBounds(GeoViewportBounds bounds);
}
