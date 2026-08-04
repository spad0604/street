import 'package:flutter_test/flutter_test.dart';
import 'package:street/features/routing/domain/entities/routing_cost_mode.dart';
import 'package:street/features/routing/domain/entities/route_trace_segment.dart';
import 'package:street/features/routing/engine/algorithms/a_star_algorithm.dart';
import 'package:street/features/routing/engine/algorithms/bidirectional_dijkstra_algorithm.dart';
import 'package:street/features/routing/engine/algorithms/dijkstra_algorithm.dart';
import 'package:street/features/routing/engine/graph/demo_graph_factory.dart';
import 'package:street/features/routing/engine/weight/graph_edge_weight_provider.dart';

void main() {
  test('Dijkstra finds directed shortest path on demo graph', () {
    final graph = DemoGraphFactory.create();
    final weights = GraphEdgeWeightProvider(
      graph: graph,
      costMode: RoutingCostMode.distance,
    );

    final route = const DijkstraAlgorithm().findPath(
      graph: graph,
      weights: weights,
      sourceNodeId: 0,
      targetNodeId: 5,
      costMode: RoutingCostMode.distance,
    );

    expect(route.metrics.wasFound, isTrue);
    expect(route.nodeIds, [0, 1, 4, 5]);
    expect(route.metrics.distanceMeters, 1860);
    for (final segment in route.searchTraceSegments) {
      final targets = <int>[
        for (
          var edge = graph.firstOutgoingEdge(segment.fromNodeId);
          edge < graph.outgoingEdgeEnd(segment.fromNodeId);
          edge++
        )
          graph.edgeTarget(edge),
      ];
      expect(
        targets,
        contains(segment.toNodeId),
        reason: 'Mỗi đoạn loang phải là một cạnh có thật trong graph',
      );
    }
  });

  test('A* returns same cost as Dijkstra for ETA mode', () {
    final graph = DemoGraphFactory.create();
    final weights = GraphEdgeWeightProvider(
      graph: graph,
      costMode: RoutingCostMode.freeFlowTravelTime,
    );

    final dijkstra = const DijkstraAlgorithm().findPath(
      graph: graph,
      weights: weights,
      sourceNodeId: 0,
      targetNodeId: 5,
      costMode: RoutingCostMode.freeFlowTravelTime,
    );
    final aStar = const AStarAlgorithm().findPath(
      graph: graph,
      weights: weights,
      sourceNodeId: 0,
      targetNodeId: 5,
      costMode: RoutingCostMode.freeFlowTravelTime,
    );

    expect(aStar.metrics.totalCost, closeTo(dijkstra.metrics.totalCost, 1e-6));
  });

  test('Bidirectional Dijkstra expands both ends and remains optimal', () {
    final graph = DemoGraphFactory.create();
    final weights = GraphEdgeWeightProvider(
      graph: graph,
      costMode: RoutingCostMode.distance,
    );
    final baseline = const DijkstraAlgorithm().findPath(
      graph: graph,
      weights: weights,
      sourceNodeId: 0,
      targetNodeId: 5,
      costMode: RoutingCostMode.distance,
    );
    final route = BidirectionalDijkstraAlgorithm().findPath(
      graph: graph,
      weights: weights,
      sourceNodeId: 0,
      targetNodeId: 5,
      costMode: RoutingCostMode.distance,
    );

    expect(route.metrics.wasFound, isTrue);
    expect(route.metrics.totalCost, closeTo(baseline.metrics.totalCost, 1e-6));
    expect(route.nodeIds, baseline.nodeIds);
    expect(
      route.searchTraceSegments.map((segment) => segment.frontier).toSet(),
      containsAll(RouteTraceFrontier.values),
    );
    for (final segment in route.searchTraceSegments) {
      final targets = <int>[
        for (
          var edge = graph.firstOutgoingEdge(segment.fromNodeId);
          edge < graph.outgoingEdgeEnd(segment.fromNodeId);
          edge++
        )
          graph.edgeTarget(edge),
      ];
      expect(targets, contains(segment.toNodeId));
    }
  });
}
