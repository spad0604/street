import '../../domain/entities/route_path.dart';
import '../../domain/entities/routing_cost_mode.dart';
import '../graph/routing_graph.dart';
import '../weight/edge_weight_provider.dart';

abstract interface class RoutingAlgorithm {
  RoutePath findPath({
    required RoutingGraph graph,
    required EdgeWeightProvider weights,
    required int sourceNodeId,
    required int targetNodeId,
    required RoutingCostMode costMode,
    bool captureTrace = true,
  });
}
