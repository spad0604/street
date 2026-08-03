import 'dart:math' as math;
import 'dart:typed_data';

import '../../../../core/geo/geo_math.dart';
import '../../../../core/geo/geo_point.dart';
import '../../domain/entities/route_metrics.dart';
import '../../domain/entities/route_path.dart';
import '../../domain/entities/route_trace_segment.dart';
import '../../domain/entities/routing_algorithm_type.dart';
import '../../domain/entities/routing_cost_mode.dart';
import '../graph/routing_graph.dart';
import '../heap/heap_entry.dart';
import '../heap/min_heap.dart';
import '../weight/edge_weight_provider.dart';

final class ShortestPathSearch {
  const ShortestPathSearch({
    required this.algorithm,
    required this.useHeuristic,
    required this.costMode,
  });

  final RoutingAlgorithmType algorithm;
  final bool useHeuristic;
  final RoutingCostMode costMode;

  RoutePath findPath({
    required RoutingGraph graph,
    required EdgeWeightProvider weights,
    required int sourceNodeId,
    required int targetNodeId,
    bool captureTrace = true,
  }) {
    final stopwatch = Stopwatch()..start();
    final distances = Float64List(graph.nodeCount);
    final parentNode = Int32List(graph.nodeCount);
    final parentEdge = Int32List(graph.nodeCount);
    for (var index = 0; index < graph.nodeCount; index++) {
      distances[index] = double.infinity;
      parentNode[index] = -1;
      parentEdge[index] = -1;
    }

    final heap = MinHeap();
    var visited = 0;
    var relaxed = 0;
    var pushes = 1;
    var pops = 0;
    final searchTraceSegments = <RouteTraceSegment>[];

    distances[sourceNodeId] = 0;
    heap.push(
      HeapEntry(
        nodeId: sourceNodeId,
        priority: _priority(
          graph: graph,
          nodeId: sourceNodeId,
          targetNodeId: targetNodeId,
          distance: 0,
        ),
      ),
    );

    while (!heap.isEmpty) {
      final current = heap.popMin();
      pops++;
      final currentDistance = distances[current.nodeId];
      final currentPriority = _priority(
        graph: graph,
        nodeId: current.nodeId,
        targetNodeId: targetNodeId,
        distance: currentDistance,
      );
      if ((current.priority - currentPriority).abs() > 1e-9) {
        continue;
      }

      visited++;
      final traceParent = parentNode[current.nodeId];
      if (captureTrace && traceParent >= 0) {
        searchTraceSegments.add(
          RouteTraceSegment(
            fromNodeId: traceParent,
            toNodeId: current.nodeId,
            from: GeoPoint(
              latitude: graph.nodeLatitude(traceParent),
              longitude: graph.nodeLongitude(traceParent),
            ),
            to: GeoPoint(
              latitude: graph.nodeLatitude(current.nodeId),
              longitude: graph.nodeLongitude(current.nodeId),
            ),
          ),
        );
      }
      if (current.nodeId == targetNodeId) {
        break;
      }

      for (
        var edge = graph.firstOutgoingEdge(current.nodeId);
        edge < graph.outgoingEdgeEnd(current.nodeId);
        edge++
      ) {
        final next = graph.edgeTarget(edge);
        final alternative = currentDistance + weights.cost(edge);
        relaxed++;
        if (alternative < distances[next]) {
          distances[next] = alternative;
          parentNode[next] = current.nodeId;
          parentEdge[next] = edge;
          heap.push(
            HeapEntry(
              nodeId: next,
              priority: _priority(
                graph: graph,
                nodeId: next,
                targetNodeId: targetNodeId,
                distance: alternative,
              ),
            ),
          );
          pushes++;
        }
      }
    }

    final nodeIds = _reconstruct(
      sourceNodeId: sourceNodeId,
      targetNodeId: targetNodeId,
      parentNode: parentNode,
      wasFound: distances[targetNodeId].isFinite,
    );
    var distanceMeters = 0.0;
    var etaSeconds = 0.0;
    for (var index = 1; index < nodeIds.length; index++) {
      final edge = parentEdge[nodeIds[index]];
      if (edge >= 0) {
        distanceMeters += weights.distanceMeters(edge);
        etaSeconds += weights.travelTimeSeconds(edge);
      }
    }

    stopwatch.stop();
    final wasFound = nodeIds.isNotEmpty;
    return RoutePath(
      algorithm: algorithm,
      nodeIds: nodeIds,
      coordinates: [
        for (final nodeId in nodeIds)
          GeoPoint(
            latitude: graph.nodeLatitude(nodeId),
            longitude: graph.nodeLongitude(nodeId),
          ),
      ],
      searchTraceSegments: searchTraceSegments,
      metrics: RouteMetrics(
        durationMicroseconds: math.max(1, stopwatch.elapsedMicroseconds),
        visitedNodeCount: visited,
        relaxedEdgeCount: relaxed,
        queuePushCount: pushes,
        queuePopCount: pops,
        pathNodeCount: nodeIds.length,
        distanceMeters: distanceMeters,
        estimatedTravelTimeSeconds: etaSeconds,
        totalCost: wasFound ? distances[targetNodeId] : double.infinity,
        wasFound: wasFound,
      ),
    );
  }

  double _priority({
    required RoutingGraph graph,
    required int nodeId,
    required int targetNodeId,
    required double distance,
  }) {
    if (!useHeuristic) {
      return distance;
    }
    final current = GeoPoint(
      latitude: graph.nodeLatitude(nodeId),
      longitude: graph.nodeLongitude(nodeId),
    );
    final target = GeoPoint(
      latitude: graph.nodeLatitude(targetNodeId),
      longitude: graph.nodeLongitude(targetNodeId),
    );
    final heuristicMeters = GeoMath.haversineMeters(current, target);
    final heuristic = switch (costMode) {
      RoutingCostMode.distance => heuristicMeters,
      RoutingCostMode.freeFlowTravelTime || RoutingCostMode.trafficTravelTime =>
        heuristicMeters / (graph.maxSpeedKph / 3.6),
    };
    return distance + heuristic;
  }

  List<int> _reconstruct({
    required int sourceNodeId,
    required int targetNodeId,
    required Int32List parentNode,
    required bool wasFound,
  }) {
    if (!wasFound) {
      return const <int>[];
    }
    final reversed = <int>[targetNodeId];
    var cursor = targetNodeId;
    while (cursor != sourceNodeId) {
      cursor = parentNode[cursor];
      if (cursor < 0) {
        return const <int>[];
      }
      reversed.add(cursor);
    }
    return reversed.reversed.toList(growable: false);
  }
}
