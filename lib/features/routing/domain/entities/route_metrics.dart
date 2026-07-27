final class RouteMetrics {
  const RouteMetrics({
    required this.durationMicroseconds,
    required this.visitedNodeCount,
    required this.relaxedEdgeCount,
    required this.queuePushCount,
    required this.queuePopCount,
    required this.pathNodeCount,
    required this.distanceMeters,
    required this.estimatedTravelTimeSeconds,
    required this.totalCost,
    required this.wasFound,
  });

  final int durationMicroseconds;
  final int visitedNodeCount;
  final int relaxedEdgeCount;
  final int queuePushCount;
  final int queuePopCount;
  final int pathNodeCount;
  final double distanceMeters;
  final double estimatedTravelTimeSeconds;
  final double totalCost;
  final bool wasFound;
}
