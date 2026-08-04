import '../../../../core/error/result.dart';
import '../../../../core/geo/geo_point.dart';
import 'package:flutter/services.dart';
import '../../domain/entities/benchmark_configuration.dart';
import '../../domain/entities/benchmark_report.dart';
import '../../domain/entities/graph_info.dart';
import '../../domain/entities/route_endpoint.dart';
import '../../domain/repositories/routing_repository.dart';
import '../../engine/worker/routing_worker_client.dart';

final class RoutingRepositoryImpl implements RoutingRepository {
  const RoutingRepositoryImpl(this._workerClient);

  final RoutingWorkerClient _workerClient;

  @override
  Future<Result<GraphInfo>> loadGraph() async {
    final graphJson = await rootBundle.loadString(
      'assets/graph/hanoi_inner.roads.json',
    );
    return _workerClient.loadGraph(graphJson);
  }

  @override
  Future<Result<RouteEndpoint>> snapPoint({
    required GeoPoint point,
    required double maxDistanceMeters,
    required String? label,
  }) {
    return _workerClient.snapPoint(
      point: point,
      maxDistanceMeters: maxDistanceMeters,
      label: label,
    );
  }

  @override
  Future<Result<BenchmarkReport>> benchmarkRoutes({
    required RouteEndpoint source,
    required RouteEndpoint destination,
    required BenchmarkConfiguration configuration,
  }) {
    return _workerClient.benchmark(
      source: source,
      destination: destination,
      configuration: configuration,
    );
  }
}
