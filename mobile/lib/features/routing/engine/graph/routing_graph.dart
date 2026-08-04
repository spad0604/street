abstract interface class RoutingGraph {
  int get nodeCount;
  int get edgeCount;
  double get maxSpeedKph;

  int firstOutgoingEdge(int nodeId);
  int outgoingEdgeEnd(int nodeId);
  int edgeTarget(int edgeId);

  double nodeLatitude(int nodeId);
  double nodeLongitude(int nodeId);
  double edgeLengthMeters(int edgeId);
  double edgeFreeFlowSpeedKph(int edgeId);
}
