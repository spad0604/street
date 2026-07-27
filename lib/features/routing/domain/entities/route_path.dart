import '../../../../core/geo/geo_point.dart';
import 'route_metrics.dart';
import 'routing_algorithm_type.dart';

final class RoutePath {
  const RoutePath({
    required this.algorithm,
    required this.nodeIds,
    required this.coordinates,
    required this.searchTraceCoordinates,
    required this.metrics,
  });

  final RoutingAlgorithmType algorithm;
  final List<int> nodeIds;
  final List<GeoPoint> coordinates;
  final List<GeoPoint> searchTraceCoordinates;
  final RouteMetrics metrics;
}
