import '../../../../core/geo/geo_point.dart';

final class RouteEndpoint {
  const RouteEndpoint({
    required this.coordinate,
    required this.snappedCoordinate,
    required this.nodeId,
    required this.snapDistanceMeters,
    this.label,
  });

  final GeoPoint coordinate;
  final GeoPoint snappedCoordinate;
  final int nodeId;
  final double snapDistanceMeters;
  final String? label;
}
