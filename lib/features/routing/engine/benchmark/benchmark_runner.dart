import '../../domain/entities/algorithm_benchmark_result.dart';
import '../../domain/entities/benchmark_configuration.dart';
import '../../domain/entities/route_path.dart';
import '../algorithms/algorithm_factory.dart';
import '../graph/routing_graph.dart';
import '../weight/graph_edge_weight_provider.dart';
import 'benchmark_statistics.dart';

final class BenchmarkRunner {
  const BenchmarkRunner(this._graph);

  final RoutingGraph _graph;

  List<AlgorithmBenchmarkResult> run({
    required int sourceNodeId,
    required int targetNodeId,
    required BenchmarkConfiguration configuration,
  }) {
    final results = <AlgorithmBenchmarkResult>[];
    for (final algorithmType in configuration.algorithms) {
      final algorithm = AlgorithmFactory.create(algorithmType);
      final weights = GraphEdgeWeightProvider(
        graph: _graph,
        costMode: configuration.costMode,
      );
      for (var i = 0; i < configuration.warmupRuns; i++) {
        algorithm.findPath(
          graph: _graph,
          weights: weights,
          sourceNodeId: sourceNodeId,
          targetNodeId: targetNodeId,
          costMode: configuration.costMode,
          captureTrace: false,
        );
      }

      final samples = <RoutePath>[];
      for (var i = 0; i < configuration.measuredRuns; i++) {
        samples.add(
          algorithm.findPath(
            graph: _graph,
            weights: weights,
            sourceNodeId: sourceNodeId,
            targetNodeId: targetNodeId,
            costMode: configuration.costMode,
            captureTrace: i == 0,
          ),
        );
      }
      final timings = [
        for (final sample in samples) sample.metrics.durationMicroseconds,
      ];
      results.add(
        AlgorithmBenchmarkResult(
          algorithm: algorithmType,
          samples: [for (final sample in samples) sample.metrics],
          medianMicroseconds: BenchmarkStatistics.medianMicroseconds(timings),
          p95Microseconds: BenchmarkStatistics.p95Microseconds(timings),
          representativeRoute: samples.first,
        ),
      );
    }
    return results;
  }
}
