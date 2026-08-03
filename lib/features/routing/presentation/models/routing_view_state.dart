import '../../../../core/error/failure.dart';
import '../../domain/entities/benchmark_report.dart';
import '../../domain/entities/routing_algorithm_type.dart';
import '../../domain/entities/routing_cost_mode.dart';

enum AsyncStatus { idle, loading, success, failure }

final class RoutingViewState {
  const RoutingViewState({
    required this.status,
    required this.selectedAlgorithms,
    required this.costMode,
    required this.report,
    required this.failure,
  });

  const RoutingViewState.idle()
    : status = AsyncStatus.idle,
      selectedAlgorithms = const {RoutingAlgorithmType.bidirectionalDijkstra},
      costMode = RoutingCostMode.freeFlowTravelTime,
      report = null,
      failure = null;

  final AsyncStatus status;
  final Set<RoutingAlgorithmType> selectedAlgorithms;
  final RoutingCostMode costMode;
  final BenchmarkReport? report;
  final Failure? failure;

  RoutingViewState copyWith({
    AsyncStatus? status,
    Set<RoutingAlgorithmType>? selectedAlgorithms,
    RoutingCostMode? costMode,
    BenchmarkReport? report,
    Failure? failure,
    bool clearFailure = false,
    bool clearReport = false,
  }) {
    return RoutingViewState(
      status: status ?? this.status,
      selectedAlgorithms: selectedAlgorithms ?? this.selectedAlgorithms,
      costMode: costMode ?? this.costMode,
      report: clearReport ? null : report ?? this.report,
      failure: clearFailure ? null : failure ?? this.failure,
    );
  }
}
