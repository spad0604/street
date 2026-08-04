import '../../../../core/geo/geo_bounds.dart';

final class GraphInfo {
  const GraphInfo({
    required this.regionId,
    required this.graphVersion,
    required this.graphFormatVersion,
    required this.nodeCount,
    required this.edgeCount,
    required this.bounds,
    required this.loadedBytes,
    required this.maxSpeedKph,
    required this.hasReverseGraph,
    required this.hasLandmarks,
    required this.hasTurnRestrictions,
    required this.loadedAt,
  });

  final String regionId;
  final String graphVersion;
  final int graphFormatVersion;
  final int nodeCount;
  final int edgeCount;
  final GeoBounds bounds;
  final int loadedBytes;
  final double maxSpeedKph;
  final bool hasReverseGraph;
  final bool hasLandmarks;
  final bool hasTurnRestrictions;
  final DateTime loadedAt;
}
