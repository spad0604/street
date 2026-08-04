import '../../domain/entities/routing_cost_mode.dart';
import '../graph/routing_graph.dart';
import 'edge_weight_provider.dart';

final class GraphEdgeWeightProvider implements EdgeWeightProvider {
  const GraphEdgeWeightProvider({required this.graph, required this.costMode});

  final RoutingGraph graph;
  final RoutingCostMode costMode;

  @override
  double cost(int edgeId) {
    return switch (costMode) {
      RoutingCostMode.distance => distanceMeters(edgeId),
      RoutingCostMode.freeFlowTravelTime ||
      RoutingCostMode.trafficTravelTime => travelTimeSeconds(edgeId),
    };
  }

  @override
  double distanceMeters(int edgeId) => graph.edgeLengthMeters(edgeId);

  @override
  double travelTimeSeconds(int edgeId) {
    final metersPerSecond = graph.edgeFreeFlowSpeedKph(edgeId) / 3.6;
    return graph.edgeLengthMeters(edgeId) / metersPerSecond;
  }
}
