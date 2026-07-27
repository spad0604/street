import 'routing_algorithm_type.dart';
import 'routing_cost_mode.dart';

final class BenchmarkConfiguration {
  const BenchmarkConfiguration({
    required this.algorithms,
    required this.costMode,
    required this.warmupRuns,
    required this.measuredRuns,
  });

  final List<RoutingAlgorithmType> algorithms;
  final RoutingCostMode costMode;
  final int warmupRuns;
  final int measuredRuns;
}
