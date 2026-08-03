import '../../../../core/geo/geo_point.dart';
import 'route_metrics.dart';
import 'route_trace_segment.dart';
import 'routing_algorithm_type.dart';

final class RoutePath {
  const RoutePath({
    required this.algorithm,
    required this.nodeIds,
    required this.coordinates,
    required this.searchTraceSegments,
    required this.metrics,
  });

  final RoutingAlgorithmType algorithm;
  final List<int> nodeIds;
  final List<GeoPoint> coordinates;
  final List<RouteTraceSegment> searchTraceSegments;
  final RouteMetrics metrics;
}
