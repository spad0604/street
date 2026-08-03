import '../../../../core/geo/geo_point.dart';

enum RouteTraceFrontier { source, destination }

final class RouteTraceSegment {
  const RouteTraceSegment({
    required this.fromNodeId,
    required this.toNodeId,
    required this.from,
    required this.to,
    this.frontier = RouteTraceFrontier.source,
  });

  final int fromNodeId;
  final int toNodeId;
  final GeoPoint from;
  final GeoPoint to;
  final RouteTraceFrontier frontier;
}
