import 'dart:math' as math;

import 'geo_point.dart';

abstract final class GeoMath {
  static const earthRadiusMeters = 6371008.8;

  static double haversineMeters(GeoPoint a, GeoPoint b) {
    final lat1 = _radians(a.latitude);
    final lat2 = _radians(b.latitude);
    final dLat = _radians(b.latitude - a.latitude);
    final dLon = _radians(b.longitude - a.longitude);
    final h =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(lat1) * math.cos(lat2) * math.pow(math.sin(dLon / 2), 2);
    return 2 * earthRadiusMeters * math.asin(math.sqrt(h));
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}
