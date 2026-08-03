import '../../domain/entities/routing_algorithm_type.dart';
import 'a_star_algorithm.dart';
import 'bidirectional_dijkstra_algorithm.dart';
import 'dijkstra_algorithm.dart';
import 'routing_algorithm.dart';

abstract final class AlgorithmFactory {
  static RoutingAlgorithm create(RoutingAlgorithmType type) {
    return switch (type) {
      RoutingAlgorithmType.dijkstra => const DijkstraAlgorithm(),
      RoutingAlgorithmType.aStar => const AStarAlgorithm(),
      RoutingAlgorithmType.bidirectionalDijkstra =>
        BidirectionalDijkstraAlgorithm(),
      RoutingAlgorithmType.bidirectionalAStar ||
      RoutingAlgorithmType.alt => throw UnsupportedError(
        '${type.name} is not implemented in this slice.',
      ),
    };
  }
}
