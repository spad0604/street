import '../../domain/entities/route_path.dart';
import '../../domain/entities/routing_algorithm_type.dart';
import '../../domain/entities/routing_cost_mode.dart';
import '../graph/routing_graph.dart';
import '../weight/edge_weight_provider.dart';
import 'routing_algorithm.dart';
import 'shortest_path_search.dart';

final class DijkstraAlgorithm implements RoutingAlgorithm {
  const DijkstraAlgorithm();

  @override
  RoutePath findPath({
    required RoutingGraph graph,
    required EdgeWeightProvider weights,
    required int sourceNodeId,
    required int targetNodeId,
    RoutingCostMode costMode = RoutingCostMode.freeFlowTravelTime,
    bool captureTrace = true,
  }) {
    return const ShortestPathSearch(
      algorithm: RoutingAlgorithmType.dijkstra,
      useHeuristic: false,
      costMode: RoutingCostMode.freeFlowTravelTime,
    ).findPath(
      graph: graph,
      weights: weights,
      sourceNodeId: sourceNodeId,
      targetNodeId: targetNodeId,
      captureTrace: captureTrace,
    );
  }
}
