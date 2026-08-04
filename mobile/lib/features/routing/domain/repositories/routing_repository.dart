import '../../../../core/error/result.dart';
import '../../../../core/geo/geo_point.dart';
import '../entities/benchmark_configuration.dart';
import '../entities/benchmark_report.dart';
import '../entities/graph_info.dart';
import '../entities/route_endpoint.dart';

abstract interface class RoutingRepository {
  Future<Result<GraphInfo>> loadGraph();

  Future<Result<RouteEndpoint>> snapPoint({
    required GeoPoint point,
    required double maxDistanceMeters,
    required String? label,
  });

  Future<Result<BenchmarkReport>> benchmarkRoutes({
    required RouteEndpoint source,
    required RouteEndpoint destination,
    required BenchmarkConfiguration configuration,
  });
}
