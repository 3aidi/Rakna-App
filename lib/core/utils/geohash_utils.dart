import 'dart:math' as math;

/// Inclusive geohash lexicographical query range `[start, end]`.
class GeohashRange {
  const GeohashRange({required this.start, required this.end});

  final String start;
  final String end;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GeohashRange && start == other.start && end == other.end;

  @override
  int get hashCode => Object.hash(start, end);
}

/// Pure-Dart geohash encoding and viewport query-bound helpers.
class GeohashUtils {
  GeohashUtils._();

  static const String _base32 = '0123456789bcdefghjkmnpqrstuvwxyz';
  static const int minPrecision = 1;
  static const int maxQueryPrecision = 6;
  static const int defaultEncodePrecision = 7;
  static const int maxEncodePrecision = 12;

  /// Encodes [latitude] and [longitude] into a base32 geohash of [precision].
  static String encode(
    double latitude,
    double longitude, {
    int precision = defaultEncodePrecision,
  }) {
    if (!latitude.isFinite || latitude < -90.0 || latitude > 90.0) {
      throw ArgumentError.value(latitude, 'latitude', 'must be in [-90, 90]');
    }
    if (!longitude.isFinite || longitude < -180.0 || longitude > 180.0) {
      throw ArgumentError.value(
        longitude,
        'longitude',
        'must be in [-180, 180]',
      );
    }
    if (precision < minPrecision || precision > maxEncodePrecision) {
      throw ArgumentError.value(
        precision,
        'precision',
        'must be in [$minPrecision, $maxEncodePrecision]',
      );
    }

    var minLat = -90.0;
    var maxLat = 90.0;
    var minLng = -180.0;
    var maxLng = 180.0;
    var isEvenBit = true;
    var bit = 0;
    var charIndex = 0;
    final buffer = StringBuffer();

    while (buffer.length < precision) {
      if (isEvenBit) {
        final mid = (minLng + maxLng) / 2;
        if (longitude >= mid) {
          charIndex = (charIndex << 1) | 1;
          minLng = mid;
        } else {
          charIndex = charIndex << 1;
          maxLng = mid;
        }
      } else {
        final mid = (minLat + maxLat) / 2;
        if (latitude >= mid) {
          charIndex = (charIndex << 1) | 1;
          minLat = mid;
        } else {
          charIndex = charIndex << 1;
          maxLat = mid;
        }
      }

      isEvenBit = !isEvenBit;
      bit++;

      if (bit == 5) {
        buffer.write(_base32[charIndex]);
        bit = 0;
        charIndex = 0;
      }
    }

    return buffer.toString();
  }

  /// Selects the highest geohash precision (`1..6`) whose cell width and height
  /// are each at least as large as [latSpan] and [lngSpan].
  ///
  /// Because a cell at that precision is >= the viewport on both axes, the
  /// viewport can intersect at most 2 cells per axis (at most 4 cells total).
  static int precisionForBounds({
    required double latSpan,
    required double lngSpan,
  }) {
    for (var p = maxQueryPrecision; p >= minPrecision; p--) {
      final (cellLatDeg, cellLngDeg) = cellDimensionsDegrees(p);
      if (cellLatDeg >= latSpan && cellLngDeg >= lngSpan) {
        return p;
      }
    }
    return minPrecision;
  }

  /// Returns deduplicated geohash prefix query ranges covering the viewport.
  ///
  /// For any viewport with `latSpan <= 45°` and `lngSpan <= 45°` (all city,
  /// regional, and country-wide views), this emits at most **4** query ranges
  /// (and 1–4 when not crossing the antimeridian) while preserving 100%
  /// bounding-box coverage without merging non-parent-equivalent prefixes.
  static List<GeohashRange> queryRangesForBounds({
    required double south,
    required double west,
    required double north,
    required double east,
  }) {
    final rawSouth = south.clamp(-90.0, 90.0);
    final rawNorth = north.clamp(-90.0, 90.0);
    final s = math.min(rawSouth, rawNorth);
    final n = math.max(rawSouth, rawNorth);
    final w = west.clamp(-180.0, 180.0);
    final e = east.clamp(-180.0, 180.0);

    final prefixes = <String>{};

    // Split across the ±180° antimeridian if west > east.
    if (w > e) {
      _collectPrefixesForSimpleBox(s, w, n, 180.0, prefixes);
      _collectPrefixesForSimpleBox(s, -180.0, n, e, prefixes);
    } else {
      _collectPrefixesForSimpleBox(s, w, n, e, prefixes);
    }

    final sorted = prefixes.toList()..sort();
    return sorted
        .map((prefix) => GeohashRange(start: prefix, end: '$prefix\uf8ff'))
        .toList(growable: false);
  }

  static void _collectPrefixesForSimpleBox(
    double south,
    double west,
    double north,
    double east,
    Set<String> out,
  ) {
    final latSpan = (north - south).abs();
    final lngSpan = (east - west).abs();
    final precision = precisionForBounds(latSpan: latSpan, lngSpan: lngSpan);
    final (cellLatDeg, cellLngDeg) = cellDimensionsDegrees(precision);

    // Normal viewports (span <= 45°) fit within <= 2x2 cells at [precision],
    // so sampling the 4 corners covers 100% of intersecting cells.
    if (latSpan <= cellLatDeg && lngSpan <= cellLngDeg) {
      out.add(encode(south, west, precision: precision));
      out.add(encode(south, east, precision: precision));
      out.add(encode(north, west, precision: precision));
      out.add(encode(north, east, precision: precision));
      return;
    }

    // Fallback for huge (> 45°) continental/world viewports at precision 1.
    final latSteps = math.max(1, (latSpan / cellLatDeg).ceil());
    final lngSteps = math.max(1, (lngSpan / cellLngDeg).ceil());
    for (var i = 0; i <= latSteps; i++) {
      final lat = south + (north - south) * (i / latSteps);
      for (var j = 0; j <= lngSteps; j++) {
        final lng = west + (east - west) * (j / lngSteps);
        out.add(encode(lat, lng, precision: precision));
      }
    }
  }

  /// Returns `(latDegrees, lngDegrees)` cell dimensions for [precision].
  static (double, double) cellDimensionsDegrees(int precision) {
    final totalBits = precision * 5;
    final lngBits = (totalBits + 1) ~/ 2;
    final latBits = totalBits ~/ 2;
    return (180.0 / math.pow(2, latBits), 360.0 / math.pow(2, lngBits));
  }
}
