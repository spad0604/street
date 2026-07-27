import 'algorithm_benchmark_result.dart';
import 'benchmark_configuration.dart';
import 'graph_info.dart';
import 'route_endpoint.dart';
import 'routing_algorithm_type.dart';

final class BenchmarkReport {
  const BenchmarkReport({
    required this.id,
    required this.createdAt,
    required this.regionId,
    required this.graphInfo,
    required this.source,
    required this.destination,
    required this.configuration,
    required this.results,
    required this.algorithmExecutionOrder,
    required this.isValid,
    required this.validationMessages,
  });

  final String id;
  final DateTime createdAt;
  final String regionId;
  final GraphInfo graphInfo;
  final RouteEndpoint source;
  final RouteEndpoint destination;
  final BenchmarkConfiguration configuration;
  final List<AlgorithmBenchmarkResult> results;
  final List<RoutingAlgorithmType> algorithmExecutionOrder;
  final bool isValid;
  final List<String> validationMessages;
}
