import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import '../../../../core/geo/geo_math.dart';
import '../../../../core/geo/geo_point.dart';
import '../../domain/entities/algorithm_benchmark_result.dart';
import '../../domain/entities/benchmark_configuration.dart';
import '../../domain/entities/route_metrics.dart';
import '../../domain/entities/route_path.dart';
import '../../domain/entities/routing_algorithm_type.dart';
import '../../domain/entities/routing_cost_mode.dart';
import '../benchmark/benchmark_runner.dart';
import '../graph/csr_routing_graph.dart';

void routingWorkerMain(SendPort readyPort) {
  final port = ReceivePort();
  readyPort.send(port.sendPort);
  CsrRoutingGraph? graph;
  Uint8List? routableNodes;

  port.listen((Object? message) {
    final request = Map<String, Object?>.from(message! as Map);
    final command = request['command']! as String;
    final replyTo = request['replyTo'] as SendPort?;
    final requestId = request['requestId'] as String?;

    if (command == 'dispose') {
      port.close();
      return;
    }

    try {
      Object? payload;
      switch (command) {
        case 'loadGraph':
          graph = _parseGraph(
            Map<String, Object?>.from(request['payload']! as Map),
          );
          routableNodes = _largestStronglyConnectedComponent(graph!);
          payload = _graphInfo(graph!);
        case 'snapPoint':
          payload = _snapPoint(
            graph: graph!,
            routableNodes: routableNodes!,
            payload: Map<String, Object?>.from(request['payload']! as Map),
          );
        case 'benchmark':
          payload = _benchmark(
            graph: graph!,
            payload: Map<String, Object?>.from(request['payload']! as Map),
          );
        default:
          throw StateError('Unsupported command $command');
      }
      replyTo?.send(<String, Object?>{
        'requestId': requestId,
        'ok': true,
        'payload': payload,
      });
    } catch (error) {
      replyTo?.send(<String, Object?>{
        'requestId': requestId,
        'ok': false,
        'errorMessage': error.toString(),
      });
    }
  });
}

Uint8List _largestStronglyConnectedComponent(CsrRoutingGraph graph) {
  final reverse = List<List<int>>.generate(graph.nodeCount, (_) => <int>[]);
  for (var node = 0; node < graph.nodeCount; node++) {
    for (
      var edge = graph.firstOutgoingEdge(node);
      edge < graph.outgoingEdgeEnd(node);
      edge++
    ) {
      reverse[graph.edgeTarget(edge)].add(node);
    }
  }

  final visited = Uint8List(graph.nodeCount);
  final order = <int>[];
  for (var start = 0; start < graph.nodeCount; start++) {
    if (visited[start] != 0) continue;
    final nodes = <int>[start];
    final nextEdges = <int>[graph.firstOutgoingEdge(start)];
    visited[start] = 1;
    while (nodes.isNotEmpty) {
      final node = nodes.last;
      final edge = nextEdges.last;
      if (edge < graph.outgoingEdgeEnd(node)) {
        nextEdges[nextEdges.length - 1] = edge + 1;
        final target = graph.edgeTarget(edge);
        if (visited[target] == 0) {
          visited[target] = 1;
          nodes.add(target);
          nextEdges.add(graph.firstOutgoingEdge(target));
        }
      } else {
        order.add(node);
        nodes.removeLast();
        nextEdges.removeLast();
      }
    }
  }

  final component = Int32List(graph.nodeCount)
    ..fillRange(0, graph.nodeCount, -1);
  final sizes = <int>[];
  for (final start in order.reversed) {
    if (component[start] >= 0) continue;
    final componentId = sizes.length;
    var size = 0;
    final stack = <int>[start];
    component[start] = componentId;
    while (stack.isNotEmpty) {
      final node = stack.removeLast();
      size++;
      for (final target in reverse[node]) {
        if (component[target] < 0) {
          component[target] = componentId;
          stack.add(target);
        }
      }
    }
    sizes.add(size);
  }

  var largestId = 0;
  for (var index = 1; index < sizes.length; index++) {
    if (sizes[index] > sizes[largestId]) largestId = index;
  }
  return Uint8List.fromList([
    for (final componentId in component)
      if (componentId == largestId) 1 else 0,
  ]);
}

CsrRoutingGraph _parseGraph(Map<String, Object?> payload) {
  final graphJson = payload['graphJson']! as String;
  final json = jsonDecode(graphJson) as Map<String, Object?>;
  return CsrRoutingGraph(
    nodeLatitudesE7: Int32List.fromList(_intList(json['nodeLatitudesE7'])),
    nodeLongitudesE7: Int32List.fromList(_intList(json['nodeLongitudesE7'])),
    edgeOffsets: Uint32List.fromList(_intList(json['edgeOffsets'])),
    edgeTargets: Uint32List.fromList(_intList(json['edgeTargets'])),
    edgeLengthsDecimeters: Uint32List.fromList(
      _intList(json['edgeLengthsDecimeters']),
    ),
    edgeFreeFlowSpeedsKph: Uint16List.fromList(
      _intList(json['edgeFreeFlowSpeedsKph']),
    ),
    maxSpeedKph: (json['maxSpeedKph']! as num).toDouble(),
    regionId: json['regionId']! as String,
    graphVersion: json['graphVersion']! as String,
    bounds: Map<String, Object?>.from(json['bounds']! as Map),
  );
}

List<int> _intList(Object? value) {
  return [for (final item in value! as List) item as int];
}

Map<String, Object?> _snapPoint({
  required CsrRoutingGraph graph,
  required Uint8List routableNodes,
  required Map<String, Object?> payload,
}) {
  final point = GeoPoint(
    latitude: payload['latitude']! as double,
    longitude: payload['longitude']! as double,
  );
  var bestNode = 0;
  var bestDistance = double.infinity;
  for (var node = 0; node < graph.nodeCount; node++) {
    if (routableNodes[node] == 0) continue;
    final candidate = GeoPoint(
      latitude: graph.nodeLatitude(node),
      longitude: graph.nodeLongitude(node),
    );
    final distance = GeoMath.haversineMeters(point, candidate);
    if (distance < bestDistance) {
      bestDistance = distance;
      bestNode = node;
    }
  }
  final maxDistance = payload['maxDistanceMeters']! as double;
  if (bestDistance > maxDistance) {
    throw StateError('Point outside loaded road graph snap radius');
  }
  return <String, Object?>{
    'coordinate': _pointMap(point),
    'snappedCoordinate': _pointMap(
      GeoPoint(
        latitude: graph.nodeLatitude(bestNode),
        longitude: graph.nodeLongitude(bestNode),
      ),
    ),
    'nodeId': bestNode,
    'snapDistanceMeters': bestDistance,
    'label': payload['label'] as String?,
  };
}

Map<String, Object?> _benchmark({
  required CsrRoutingGraph graph,
  required Map<String, Object?> payload,
}) {
  final algorithms = [
    for (final value in payload['algorithms']! as List)
      RoutingAlgorithmType.values.byName(value as String),
  ];
  final configuration = BenchmarkConfiguration(
    algorithms: algorithms,
    costMode: RoutingCostMode.values.byName(payload['costMode']! as String),
    warmupRuns: payload['warmupRuns']! as int,
    measuredRuns: payload['measuredRuns']! as int,
  );
  final runner = BenchmarkRunner(graph);
  final results = runner.run(
    sourceNodeId: payload['sourceNodeId']! as int,
    targetNodeId: payload['targetNodeId']! as int,
    configuration: configuration,
  );
  final baseline = results.first.representativeRoute.metrics.totalCost;
  final validationMessages = <String>[];
  for (final result in results) {
    final cost = result.representativeRoute.metrics.totalCost;
    final epsilon = 1e-6 * math.max(1, baseline.abs());
    if ((cost - baseline).abs() > epsilon) {
      validationMessages.add(
        '${result.algorithm.name} lệch cost so với Dijkstra',
      );
    }
  }

  return <String, Object?>{
    'id': 'report-${DateTime.now().microsecondsSinceEpoch}',
    'createdAt': DateTime.now().toIso8601String(),
    'regionId': graph.regionId,
    'graphInfo': _graphInfo(graph),
    'source': payload['source'],
    'destination': payload['destination'],
    'algorithms': [for (final algorithm in algorithms) algorithm.name],
    'costMode': configuration.costMode.name,
    'warmupRuns': configuration.warmupRuns,
    'measuredRuns': configuration.measuredRuns,
    'results': [for (final result in results) _algorithmResultMap(result)],
    'algorithmExecutionOrder': [
      for (final algorithm in algorithms) algorithm.name,
    ],
    'isValid': validationMessages.isEmpty,
    'validationMessages': validationMessages,
  };
}

Map<String, Object?> _graphInfo(CsrRoutingGraph graph) {
  final bounds = graph.bounds;
  return <String, Object?>{
    'regionId': graph.regionId,
    'graphVersion': graph.graphVersion,
    'graphFormatVersion': 1,
    'nodeCount': graph.nodeCount,
    'edgeCount': graph.edgeCount,
    'bounds': <String, Object?>{
      'minLat': bounds['minLat'],
      'minLon': bounds['minLon'],
      'maxLat': bounds['maxLat'],
      'maxLon': bounds['maxLon'],
    },
    'loadedBytes': graph.estimatedBytes,
    'maxSpeedKph': graph.maxSpeedKph,
    'hasReverseGraph': false,
    'hasLandmarks': false,
    'hasTurnRestrictions': false,
    'loadedAt': DateTime.now().toIso8601String(),
  };
}

Map<String, Object?> _algorithmResultMap(AlgorithmBenchmarkResult result) {
  return <String, Object?>{
    'algorithm': result.algorithm.name,
    'samples': [for (final sample in result.samples) _metricsMap(sample)],
    'medianMicroseconds': result.medianMicroseconds,
    'p95Microseconds': result.p95Microseconds,
    'representativeRoute': _routePathMap(result.representativeRoute),
  };
}

Map<String, Object?> _routePathMap(RoutePath route) {
  return <String, Object?>{
    'algorithm': route.algorithm.name,
    'nodeIds': route.nodeIds,
    'coordinates': [for (final point in route.coordinates) _pointMap(point)],
    'searchTraceSegments': [
      for (final segment in route.searchTraceSegments)
        <String, Object?>{
          'fromNodeId': segment.fromNodeId,
          'toNodeId': segment.toNodeId,
          'frontier': segment.frontier.name,
          'from': _pointMap(segment.from),
          'to': _pointMap(segment.to),
        },
    ],
    'metrics': _metricsMap(route.metrics),
  };
}

Map<String, Object?> _metricsMap(RouteMetrics metrics) {
  return <String, Object?>{
    'durationMicroseconds': metrics.durationMicroseconds,
    'visitedNodeCount': metrics.visitedNodeCount,
    'relaxedEdgeCount': metrics.relaxedEdgeCount,
    'queuePushCount': metrics.queuePushCount,
    'queuePopCount': metrics.queuePopCount,
    'pathNodeCount': metrics.pathNodeCount,
    'distanceMeters': metrics.distanceMeters,
    'estimatedTravelTimeSeconds': metrics.estimatedTravelTimeSeconds,
    'totalCost': metrics.totalCost,
    'wasFound': metrics.wasFound,
  };
}

Map<String, Object?> _pointMap(GeoPoint point) {
  return <String, Object?>{
    'latitude': point.latitude,
    'longitude': point.longitude,
  };
}
