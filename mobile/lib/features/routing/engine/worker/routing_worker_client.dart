import 'dart:async';
import 'dart:isolate';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/geo/geo_bounds.dart';
import '../../../../core/geo/geo_point.dart';
import '../../domain/entities/algorithm_benchmark_result.dart';
import '../../domain/entities/benchmark_configuration.dart';
import '../../domain/entities/benchmark_report.dart';
import '../../domain/entities/graph_info.dart';
import '../../domain/entities/route_endpoint.dart';
import '../../domain/entities/route_metrics.dart';
import '../../domain/entities/route_path.dart';
import '../../domain/entities/route_trace_segment.dart';
import '../../domain/entities/routing_algorithm_type.dart';
import '../../domain/entities/routing_cost_mode.dart';
import 'routing_worker.dart';

final class RoutingWorkerClient {
  SendPort? _sendPort;
  ReceivePort? _receivePort;
  Isolate? _isolate;
  var _nextId = 0;
  final _pending = <String, Completer<Map<String, Object?>>>{};

  Future<void> start() async {
    if (_sendPort != null) {
      return;
    }
    final readyPort = ReceivePort();
    _isolate = await Isolate.spawn(routingWorkerMain, readyPort.sendPort);
    _sendPort = await readyPort.first as SendPort;
    readyPort.close();
    _receivePort = ReceivePort();
    _receivePort!.listen(_handleResponse);
  }

  Future<Result<GraphInfo>> loadGraph(String graphJson) async {
    final response = await _request('loadGraph', <String, Object?>{
      'graphJson': graphJson,
    });
    return _fold(response, (payload) => _graphInfo(payload));
  }

  Future<Result<RouteEndpoint>> snapPoint({
    required GeoPoint point,
    required double maxDistanceMeters,
    required String? label,
  }) async {
    final response = await _request('snapPoint', <String, Object?>{
      'latitude': point.latitude,
      'longitude': point.longitude,
      'maxDistanceMeters': maxDistanceMeters,
      'label': label,
    });
    return _fold(response, _routeEndpoint);
  }

  Future<Result<BenchmarkReport>> benchmark({
    required RouteEndpoint source,
    required RouteEndpoint destination,
    required BenchmarkConfiguration configuration,
  }) async {
    final response = await _request('benchmark', <String, Object?>{
      'sourceNodeId': source.nodeId,
      'targetNodeId': destination.nodeId,
      'source': _endpointMap(source),
      'destination': _endpointMap(destination),
      'algorithms': [
        for (final algorithm in configuration.algorithms) algorithm.name,
      ],
      'costMode': configuration.costMode.name,
      'warmupRuns': configuration.warmupRuns,
      'measuredRuns': configuration.measuredRuns,
    });
    return _fold(response, _benchmarkReport);
  }

  Future<Map<String, Object?>> _request(String command, Object? payload) async {
    await start();
    final id = 'worker-${_nextId++}';
    final completer = Completer<Map<String, Object?>>();
    _pending[id] = completer;
    _sendPort!.send(<String, Object?>{
      'replyTo': _receivePort!.sendPort,
      'requestId': id,
      'command': command,
      'payload': payload,
    });
    return completer.future.timeout(const Duration(seconds: 60));
  }

  void _handleResponse(Object? message) {
    final response = Map<String, Object?>.from(message! as Map);
    final requestId = response['requestId']! as String;
    _pending.remove(requestId)?.complete(response);
  }

  Result<T> _fold<T>(
    Map<String, Object?> response,
    T Function(Map<String, Object?> payload) mapPayload,
  ) {
    if (response['ok'] == true) {
      return Success(
        mapPayload(Map<String, Object?>.from(response['payload']! as Map)),
      );
    }
    return ErrorResult<T>(
      WorkerFailure(
        (response['errorMessage'] as String?) ?? 'Unknown worker error',
      ),
    );
  }

  GraphInfo _graphInfo(Map<String, Object?> payload) {
    final bounds = Map<String, Object?>.from(payload['bounds']! as Map);
    return GraphInfo(
      regionId: payload['regionId']! as String,
      graphVersion: payload['graphVersion']! as String,
      graphFormatVersion: payload['graphFormatVersion']! as int,
      nodeCount: payload['nodeCount']! as int,
      edgeCount: payload['edgeCount']! as int,
      bounds: GeoBounds(
        southWest: GeoPoint(
          latitude: bounds['minLat']! as double,
          longitude: bounds['minLon']! as double,
        ),
        northEast: GeoPoint(
          latitude: bounds['maxLat']! as double,
          longitude: bounds['maxLon']! as double,
        ),
      ),
      loadedBytes: payload['loadedBytes']! as int,
      maxSpeedKph: payload['maxSpeedKph']! as double,
      hasReverseGraph: payload['hasReverseGraph']! as bool,
      hasLandmarks: payload['hasLandmarks']! as bool,
      hasTurnRestrictions: payload['hasTurnRestrictions']! as bool,
      loadedAt: DateTime.parse(payload['loadedAt']! as String),
    );
  }

  RouteEndpoint _routeEndpoint(Map<String, Object?> payload) {
    final coordinate = Map<String, Object?>.from(payload['coordinate']! as Map);
    final snapped = Map<String, Object?>.from(
      payload['snappedCoordinate']! as Map,
    );
    return RouteEndpoint(
      coordinate: GeoPoint(
        latitude: coordinate['latitude']! as double,
        longitude: coordinate['longitude']! as double,
      ),
      snappedCoordinate: GeoPoint(
        latitude: snapped['latitude']! as double,
        longitude: snapped['longitude']! as double,
      ),
      nodeId: payload['nodeId']! as int,
      snapDistanceMeters: payload['snapDistanceMeters']! as double,
      label: payload['label'] as String?,
    );
  }

  BenchmarkReport _benchmarkReport(Map<String, Object?> payload) {
    final configuration = BenchmarkConfiguration(
      algorithms: [
        for (final value in payload['algorithms']! as List)
          RoutingAlgorithmType.values.byName(value as String),
      ],
      costMode: RoutingCostMode.values.byName(payload['costMode']! as String),
      warmupRuns: payload['warmupRuns']! as int,
      measuredRuns: payload['measuredRuns']! as int,
    );
    final source = _routeEndpoint(
      Map<String, Object?>.from(payload['source']! as Map),
    );
    final destination = _routeEndpoint(
      Map<String, Object?>.from(payload['destination']! as Map),
    );
    return BenchmarkReport(
      id: payload['id']! as String,
      createdAt: DateTime.parse(payload['createdAt']! as String),
      regionId: payload['regionId']! as String,
      graphInfo: _graphInfo(
        Map<String, Object?>.from(payload['graphInfo']! as Map),
      ),
      source: source,
      destination: destination,
      configuration: configuration,
      results: [
        for (final result in payload['results']! as List)
          _algorithmResult(Map<String, Object?>.from(result as Map)),
      ],
      algorithmExecutionOrder: [
        for (final value in payload['algorithmExecutionOrder']! as List)
          RoutingAlgorithmType.values.byName(value as String),
      ],
      isValid: payload['isValid']! as bool,
      validationMessages: [
        for (final value in payload['validationMessages']! as List)
          value as String,
      ],
    );
  }

  AlgorithmBenchmarkResult _algorithmResult(Map<String, Object?> payload) {
    return AlgorithmBenchmarkResult(
      algorithm: RoutingAlgorithmType.values.byName(
        payload['algorithm']! as String,
      ),
      samples: [
        for (final sample in payload['samples']! as List)
          _metrics(Map<String, Object?>.from(sample as Map)),
      ],
      medianMicroseconds: payload['medianMicroseconds']! as int,
      p95Microseconds: payload['p95Microseconds']! as int,
      representativeRoute: _routePath(
        Map<String, Object?>.from(payload['representativeRoute']! as Map),
      ),
    );
  }

  RoutePath _routePath(Map<String, Object?> payload) {
    return RoutePath(
      algorithm: RoutingAlgorithmType.values.byName(
        payload['algorithm']! as String,
      ),
      nodeIds: [for (final value in payload['nodeIds']! as List) value as int],
      coordinates: [
        for (final value in payload['coordinates']! as List)
          GeoPoint(
            latitude:
                Map<String, Object?>.from(value as Map)['latitude']! as double,
            longitude: Map<String, Object?>.from(value)['longitude']! as double,
          ),
      ],
      searchTraceSegments: [
        for (final value in payload['searchTraceSegments']! as List)
          _traceSegment(Map<String, Object?>.from(value as Map)),
      ],
      metrics: _metrics(Map<String, Object?>.from(payload['metrics']! as Map)),
    );
  }

  RouteTraceSegment _traceSegment(Map<String, Object?> payload) {
    final from = Map<String, Object?>.from(payload['from']! as Map);
    final to = Map<String, Object?>.from(payload['to']! as Map);
    return RouteTraceSegment(
      fromNodeId: payload['fromNodeId']! as int,
      toNodeId: payload['toNodeId']! as int,
      frontier: RouteTraceFrontier.values.byName(
        payload['frontier']! as String,
      ),
      from: GeoPoint(
        latitude: from['latitude']! as double,
        longitude: from['longitude']! as double,
      ),
      to: GeoPoint(
        latitude: to['latitude']! as double,
        longitude: to['longitude']! as double,
      ),
    );
  }

  RouteMetrics _metrics(Map<String, Object?> payload) {
    return RouteMetrics(
      durationMicroseconds: payload['durationMicroseconds']! as int,
      visitedNodeCount: payload['visitedNodeCount']! as int,
      relaxedEdgeCount: payload['relaxedEdgeCount']! as int,
      queuePushCount: payload['queuePushCount']! as int,
      queuePopCount: payload['queuePopCount']! as int,
      pathNodeCount: payload['pathNodeCount']! as int,
      distanceMeters: payload['distanceMeters']! as double,
      estimatedTravelTimeSeconds:
          payload['estimatedTravelTimeSeconds']! as double,
      totalCost: payload['totalCost']! as double,
      wasFound: payload['wasFound']! as bool,
    );
  }

  Map<String, Object?> _endpointMap(RouteEndpoint endpoint) {
    return <String, Object?>{
      'coordinate': _pointMap(endpoint.coordinate),
      'snappedCoordinate': _pointMap(endpoint.snappedCoordinate),
      'nodeId': endpoint.nodeId,
      'snapDistanceMeters': endpoint.snapDistanceMeters,
      'label': endpoint.label,
    };
  }

  Map<String, Object?> _pointMap(GeoPoint point) {
    return <String, Object?>{
      'latitude': point.latitude,
      'longitude': point.longitude,
    };
  }

  void dispose() {
    _sendPort?.send(<String, Object?>{'command': 'dispose'});
    _receivePort?.close();
    _isolate?.kill(priority: Isolate.immediate);
  }
}
