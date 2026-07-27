sealed class Failure {
  const Failure({required this.code, required this.debugMessage});

  final String code;
  final String debugMessage;
}

final class GraphNotLoadedFailure extends Failure {
  const GraphNotLoadedFailure(String debugMessage)
    : super(code: 'graph_not_loaded', debugMessage: debugMessage);
}

final class PointOutsideRegionFailure extends Failure {
  const PointOutsideRegionFailure(String debugMessage)
    : super(code: 'point_outside_region', debugMessage: debugMessage);
}

final class RouteNotFoundFailure extends Failure {
  const RouteNotFoundFailure(String debugMessage)
    : super(code: 'route_not_found', debugMessage: debugMessage);
}

final class WorkerFailure extends Failure {
  const WorkerFailure(String debugMessage)
    : super(code: 'worker_failure', debugMessage: debugMessage);
}

final class UnknownFailure extends Failure {
  const UnknownFailure(String debugMessage)
    : super(code: 'unknown', debugMessage: debugMessage);
}
