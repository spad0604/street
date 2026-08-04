import '../../../../core/error/result.dart';
import '../entities/benchmark_configuration.dart';
import '../entities/benchmark_report.dart';
import '../entities/route_endpoint.dart';
import '../repositories/routing_repository.dart';

final class BenchmarkSelectedAlgorithms {
  const BenchmarkSelectedAlgorithms(this._repository);

  final RoutingRepository _repository;

  Future<Result<BenchmarkReport>> call({
    required RouteEndpoint source,
    required RouteEndpoint destination,
    required BenchmarkConfiguration configuration,
  }) {
    return _repository.benchmarkRoutes(
      source: source,
      destination: destination,
      configuration: configuration,
    );
  }
}
