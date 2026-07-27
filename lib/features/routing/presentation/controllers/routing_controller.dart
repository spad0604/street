import 'package:get/get.dart';

import '../../../../core/error/result.dart';
import '../../../map/presentation/controllers/map_controller.dart';
import '../../domain/entities/benchmark_configuration.dart';
import '../../domain/entities/routing_algorithm_type.dart';
import '../../domain/entities/routing_cost_mode.dart';
import '../../domain/usecases/benchmark_selected_algorithms.dart';
import '../models/routing_view_state.dart';

final class RoutingController extends GetxController {
  RoutingController(this._benchmarkSelectedAlgorithms);

  final BenchmarkSelectedAlgorithms _benchmarkSelectedAlgorithms;
  final Rx<RoutingViewState> state = const RoutingViewState.idle().obs;

  Future<void> runBenchmark() async {
    final mapState = Get.find<RouteMapController>().state.value;
    final source = mapState.start;
    final destination = mapState.destination;
    if (source == null || destination == null) {
      return;
    }

    state.value = state.value.copyWith(
      status: AsyncStatus.loading,
      clearFailure: true,
    );
    final result = await _benchmarkSelectedAlgorithms(
      source: source,
      destination: destination,
      configuration: BenchmarkConfiguration(
        algorithms: (state.value.selectedAlgorithms.toList(growable: false)
          ..sort((a, b) => a.index.compareTo(b.index))),
        costMode: state.value.costMode,
        warmupRuns: 1,
        measuredRuns: 5,
      ),
    );
    switch (result) {
      case Success(value: final report):
        state.value = state.value.copyWith(
          status: AsyncStatus.success,
          report: report,
          clearFailure: true,
        );
      case ErrorResult(failure: final failure):
        state.value = state.value.copyWith(
          status: AsyncStatus.failure,
          failure: failure,
        );
    }
  }

  void toggleAlgorithm(RoutingAlgorithmType algorithm) {
    final selected = {...state.value.selectedAlgorithms};
    if (selected.contains(algorithm)) {
      if (selected.length == 1) {
        return;
      }
      selected.remove(algorithm);
    } else {
      selected.add(algorithm);
    }
    state.value = state.value.copyWith(selectedAlgorithms: selected);
  }

  void changeCostMode(RoutingCostMode costMode) {
    state.value = state.value.copyWith(costMode: costMode);
  }
}
