abstract interface class EdgeWeightProvider {
  double cost(int edgeId);
  double travelTimeSeconds(int edgeId);
  double distanceMeters(int edgeId);
}
