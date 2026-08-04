import 'dart:math' as math;
import 'dart:typed_data';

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
import 'routing_algorithm.dart';

final class BidirectionalDijkstraAlgorithm implements RoutingAlgorithm {
  RoutingGraph? _cachedGraph;
  List<List<({int fromNode, int edgeId})>>? _cachedReverse;

  @override
  RoutePath findPath({
    required RoutingGraph graph,
    required EdgeWeightProvider weights,
    required int sourceNodeId,
    required int targetNodeId,
    RoutingCostMode costMode = RoutingCostMode.freeFlowTravelTime,
    bool captureTrace = true,
  }) {
    final stopwatch = Stopwatch()..start();
    final reverse = _reverseFor(graph);
    final forwardDistance = Float64List(graph.nodeCount);
    final backwardDistance = Float64List(graph.nodeCount);
    final forwardParent = Int32List(graph.nodeCount);
    final forwardParentEdge = Int32List(graph.nodeCount);
    final backwardNext = Int32List(graph.nodeCount);
    final backwardNextEdge = Int32List(graph.nodeCount);
    final forwardSettled = Uint8List(graph.nodeCount);
    final backwardSettled = Uint8List(graph.nodeCount);
    for (var node = 0; node < graph.nodeCount; node++) {
      forwardDistance[node] = double.infinity;
      backwardDistance[node] = double.infinity;
      forwardParent[node] = -1;
      forwardParentEdge[node] = -1;
      backwardNext[node] = -1;
      backwardNextEdge[node] = -1;
    }

    final forwardHeap = MinHeap();
    final backwardHeap = MinHeap();
    forwardDistance[sourceNodeId] = 0;
    backwardDistance[targetNodeId] = 0;
    forwardHeap.push(HeapEntry(nodeId: sourceNodeId, priority: 0));
    backwardHeap.push(HeapEntry(nodeId: targetNodeId, priority: 0));

    final trace = <RouteTraceSegment>[];
    var bestCost = double.infinity;
    var meetingNode = -1;
    var visited = 0;
    var relaxed = 0;
    var pushes = 2;
    var pops = 0;

    void considerMeeting(int node) {
      final candidate = forwardDistance[node] + backwardDistance[node];
      if (candidate < bestCost) {
        bestCost = candidate;
        meetingNode = node;
      }
    }

    while (!forwardHeap.isEmpty && !backwardHeap.isEmpty) {
      if (forwardHeap.minPriority + backwardHeap.minPriority >= bestCost) {
        break;
      }
      final expandForward = forwardHeap.minPriority <= backwardHeap.minPriority;
      if (expandForward) {
        final current = forwardHeap.popMin();
        pops++;
        if (current.priority != forwardDistance[current.nodeId] ||
            forwardSettled[current.nodeId] != 0) {
          continue;
        }
        forwardSettled[current.nodeId] = 1;
        visited++;
        if (backwardDistance[current.nodeId].isFinite) {
          considerMeeting(current.nodeId);
        }
        for (
          var edge = graph.firstOutgoingEdge(current.nodeId);
          edge < graph.outgoingEdgeEnd(current.nodeId);
          edge++
        ) {
          relaxed++;
          final next = graph.edgeTarget(edge);
          final alternative =
              forwardDistance[current.nodeId] + weights.cost(edge);
          if (alternative < forwardDistance[next]) {
            forwardDistance[next] = alternative;
            forwardParent[next] = current.nodeId;
            forwardParentEdge[next] = edge;
            forwardHeap.push(HeapEntry(nodeId: next, priority: alternative));
            pushes++;
            if (captureTrace) {
              trace.add(
                _segment(
                  graph: graph,
                  fromNode: current.nodeId,
                  toNode: next,
                  frontier: RouteTraceFrontier.source,
                ),
              );
            }
            if (backwardDistance[next].isFinite) considerMeeting(next);
          }
        }
      } else {
        final current = backwardHeap.popMin();
        pops++;
        if (current.priority != backwardDistance[current.nodeId] ||
            backwardSettled[current.nodeId] != 0) {
          continue;
        }
        backwardSettled[current.nodeId] = 1;
        visited++;
        if (forwardDistance[current.nodeId].isFinite) {
          considerMeeting(current.nodeId);
        }
        for (final incoming in reverse[current.nodeId]) {
          relaxed++;
          final previous = incoming.fromNode;
          final alternative =
              backwardDistance[current.nodeId] + weights.cost(incoming.edgeId);
          if (alternative < backwardDistance[previous]) {
            backwardDistance[previous] = alternative;
            backwardNext[previous] = current.nodeId;
            backwardNextEdge[previous] = incoming.edgeId;
            backwardHeap.push(
              HeapEntry(nodeId: previous, priority: alternative),
            );
            pushes++;
            if (captureTrace) {
              trace.add(
                _segment(
                  graph: graph,
                  fromNode: previous,
                  toNode: current.nodeId,
                  frontier: RouteTraceFrontier.destination,
                ),
              );
            }
            if (forwardDistance[previous].isFinite) considerMeeting(previous);
          }
        }
      }
    }

    final reconstruction = _reconstruct(
      sourceNodeId: sourceNodeId,
      targetNodeId: targetNodeId,
      meetingNode: meetingNode,
      forwardParent: forwardParent,
      forwardParentEdge: forwardParentEdge,
      backwardNext: backwardNext,
      backwardNextEdge: backwardNextEdge,
    );
    var distanceMeters = 0.0;
    var etaSeconds = 0.0;
    for (final edge in reconstruction.edgeIds) {
      distanceMeters += weights.distanceMeters(edge);
      etaSeconds += weights.travelTimeSeconds(edge);
    }

    stopwatch.stop();
    return RoutePath(
      algorithm: RoutingAlgorithmType.bidirectionalDijkstra,
      nodeIds: reconstruction.nodeIds,
      coordinates: [
        for (final node in reconstruction.nodeIds)
          GeoPoint(
            latitude: graph.nodeLatitude(node),
            longitude: graph.nodeLongitude(node),
          ),
      ],
      searchTraceSegments: trace,
      metrics: RouteMetrics(
        durationMicroseconds: math.max(1, stopwatch.elapsedMicroseconds),
        visitedNodeCount: visited,
        relaxedEdgeCount: relaxed,
        queuePushCount: pushes,
        queuePopCount: pops,
        pathNodeCount: reconstruction.nodeIds.length,
        distanceMeters: distanceMeters,
        estimatedTravelTimeSeconds: etaSeconds,
        totalCost: meetingNode >= 0 ? bestCost : double.infinity,
        wasFound: reconstruction.nodeIds.isNotEmpty,
      ),
    );
  }

  List<List<({int fromNode, int edgeId})>> _reverseFor(RoutingGraph graph) {
    if (identical(_cachedGraph, graph) && _cachedReverse != null) {
      return _cachedReverse!;
    }
    final reverse = List<List<({int fromNode, int edgeId})>>.generate(
      graph.nodeCount,
      (_) => <({int fromNode, int edgeId})>[],
    );
    for (var node = 0; node < graph.nodeCount; node++) {
      for (
        var edge = graph.firstOutgoingEdge(node);
        edge < graph.outgoingEdgeEnd(node);
        edge++
      ) {
        reverse[graph.edgeTarget(edge)].add((fromNode: node, edgeId: edge));
      }
    }
    _cachedGraph = graph;
    _cachedReverse = reverse;
    return reverse;
  }

  RouteTraceSegment _segment({
    required RoutingGraph graph,
    required int fromNode,
    required int toNode,
    required RouteTraceFrontier frontier,
  }) {
    return RouteTraceSegment(
      fromNodeId: fromNode,
      toNodeId: toNode,
      from: GeoPoint(
        latitude: graph.nodeLatitude(fromNode),
        longitude: graph.nodeLongitude(fromNode),
      ),
      to: GeoPoint(
        latitude: graph.nodeLatitude(toNode),
        longitude: graph.nodeLongitude(toNode),
      ),
      frontier: frontier,
    );
  }

  ({List<int> nodeIds, List<int> edgeIds}) _reconstruct({
    required int sourceNodeId,
    required int targetNodeId,
    required int meetingNode,
    required Int32List forwardParent,
    required Int32List forwardParentEdge,
    required Int32List backwardNext,
    required Int32List backwardNextEdge,
  }) {
    if (meetingNode < 0) return (nodeIds: const [], edgeIds: const []);
    final reversedNodes = <int>[meetingNode];
    final reversedEdges = <int>[];
    var cursor = meetingNode;
    while (cursor != sourceNodeId) {
      final edge = forwardParentEdge[cursor];
      cursor = forwardParent[cursor];
      if (cursor < 0 || edge < 0) {
        return (nodeIds: const [], edgeIds: const []);
      }
      reversedNodes.add(cursor);
      reversedEdges.add(edge);
    }
    final nodes = reversedNodes.reversed.toList();
    final edges = reversedEdges.reversed.toList();
    cursor = meetingNode;
    while (cursor != targetNodeId) {
      final edge = backwardNextEdge[cursor];
      cursor = backwardNext[cursor];
      if (cursor < 0 || edge < 0) {
        return (nodeIds: const [], edgeIds: const []);
      }
      nodes.add(cursor);
      edges.add(edge);
    }
    return (nodeIds: nodes, edgeIds: edges);
  }
}
