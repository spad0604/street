import '../../../../core/error/result.dart';
import '../entities/graph_info.dart';
import '../repositories/routing_repository.dart';

final class LoadDemoGraph {
  const LoadDemoGraph(this._repository);

  final RoutingRepository _repository;

  Future<Result<GraphInfo>> call() => _repository.loadGraph();
}
