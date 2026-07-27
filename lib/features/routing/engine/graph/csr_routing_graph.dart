import 'dart:typed_data';

import 'routing_graph.dart';

final class CsrRoutingGraph implements RoutingGraph {
  const CsrRoutingGraph({
    required this.nodeLatitudesE7,
    required this.nodeLongitudesE7,
    required this.edgeOffsets,
    required this.edgeTargets,
    required this.edgeLengthsDecimeters,
    required this.edgeFreeFlowSpeedsKph,
    required this.maxSpeedKph,
    required this.regionId,
    required this.graphVersion,
    required this.bounds,
  });

  final Int32List nodeLatitudesE7;
  final Int32List nodeLongitudesE7;
  final Uint32List edgeOffsets;
  final Uint32List edgeTargets;
  final Uint32List edgeLengthsDecimeters;
  final Uint16List edgeFreeFlowSpeedsKph;
  final String regionId;
  final String graphVersion;
  final Map<String, Object?> bounds;

  @override
  final double maxSpeedKph;

  @override
  int get nodeCount => nodeLatitudesE7.length;

  @override
  int get edgeCount => edgeTargets.length;

  int get estimatedBytes {
    return nodeLatitudesE7.lengthInBytes +
        nodeLongitudesE7.lengthInBytes +
        edgeOffsets.lengthInBytes +
        edgeTargets.lengthInBytes +
        edgeLengthsDecimeters.lengthInBytes +
        edgeFreeFlowSpeedsKph.lengthInBytes;
  }

  @override
  int firstOutgoingEdge(int nodeId) => edgeOffsets[nodeId];

  @override
  int outgoingEdgeEnd(int nodeId) => edgeOffsets[nodeId + 1];

  @override
  int edgeTarget(int edgeId) => edgeTargets[edgeId];

  @override
  double nodeLatitude(int nodeId) => nodeLatitudesE7[nodeId] / 10000000;

  @override
  double nodeLongitude(int nodeId) => nodeLongitudesE7[nodeId] / 10000000;

  @override
  double edgeLengthMeters(int edgeId) => edgeLengthsDecimeters[edgeId] / 10;

  @override
  double edgeFreeFlowSpeedKph(int edgeId) =>
      edgeFreeFlowSpeedsKph[edgeId].toDouble();
}
