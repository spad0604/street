import 'package:flutter/material.dart';

import '../../../../core/design_system/app_theme_extensions.dart';
import '../../domain/entities/routing_algorithm_type.dart';

extension RoutingAlgorithmUiX on RoutingAlgorithmType {
  String get label => switch (this) {
    RoutingAlgorithmType.dijkstra => 'Dijkstra',
    RoutingAlgorithmType.aStar => 'A*',
    RoutingAlgorithmType.bidirectionalDijkstra => 'Dijkstra hai chiều',
    RoutingAlgorithmType.bidirectionalAStar => 'A* hai chiều',
    RoutingAlgorithmType.alt => 'ALT',
  };

  IconData get icon => switch (this) {
    RoutingAlgorithmType.dijkstra => Icons.hub_outlined,
    RoutingAlgorithmType.aStar => Icons.auto_awesome_outlined,
    RoutingAlgorithmType.bidirectionalDijkstra => Icons.sync_alt,
    RoutingAlgorithmType.bidirectionalAStar => Icons.compare_arrows,
    RoutingAlgorithmType.alt => Icons.landscape_outlined,
  };

  Color color(BuildContext context) {
    final semantic = Theme.of(context).extension<RouteLabSemanticColors>()!;
    return switch (this) {
      RoutingAlgorithmType.dijkstra => semantic.dijkstra,
      RoutingAlgorithmType.aStar => semantic.aStar,
      RoutingAlgorithmType.bidirectionalDijkstra =>
        semantic.bidirectionalDijkstra,
      RoutingAlgorithmType.bidirectionalAStar => semantic.bidirectionalAStar,
      RoutingAlgorithmType.alt => semantic.alt,
    };
  }
}
