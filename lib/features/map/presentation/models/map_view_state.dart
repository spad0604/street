import '../../../routing/domain/entities/route_endpoint.dart';

enum RoutePointSelectionMode { start, destination }

final class MapViewState {
  const MapViewState({
    required this.selectionMode,
    required this.start,
    required this.destination,
    required this.isTrafficVisible,
  });

  const MapViewState.initial()
    : selectionMode = RoutePointSelectionMode.start,
      start = null,
      destination = null,
      isTrafficVisible = false;

  final RoutePointSelectionMode selectionMode;
  final RouteEndpoint? start;
  final RouteEndpoint? destination;
  final bool isTrafficVisible;

  bool get hasBothEndpoints => start != null && destination != null;

  MapViewState copyWith({
    RoutePointSelectionMode? selectionMode,
    RouteEndpoint? start,
    RouteEndpoint? destination,
    bool clearStart = false,
    bool clearDestination = false,
    bool? isTrafficVisible,
  }) {
    return MapViewState(
      selectionMode: selectionMode ?? this.selectionMode,
      start: clearStart ? null : start ?? this.start,
      destination: clearDestination ? null : destination ?? this.destination,
      isTrafficVisible: isTrafficVisible ?? this.isTrafficVisible,
    );
  }
}
