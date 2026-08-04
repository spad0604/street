import 'route_metrics.dart';
import 'route_path.dart';
import 'routing_algorithm_type.dart';

final class AlgorithmBenchmarkResult {
  const AlgorithmBenchmarkResult({
    required this.algorithm,
    required this.samples,
    required this.medianMicroseconds,
    required this.p95Microseconds,
    required this.representativeRoute,
  });

  final RoutingAlgorithmType algorithm;
  final List<RouteMetrics> samples;
  final int medianMicroseconds;
  final int p95Microseconds;
  final RoutePath representativeRoute;
}
