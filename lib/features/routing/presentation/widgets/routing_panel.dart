import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/design_system/app_spacing.dart';
import '../../../../core/error/failure_message_mapper.dart';
import '../../../../core/formatters/route_lab_formatters.dart';
import '../../../map/presentation/controllers/map_controller.dart';
import '../../domain/entities/routing_algorithm_type.dart';
import '../../domain/entities/routing_cost_mode.dart';
import '../controllers/routing_controller.dart';
import '../models/routing_view_state.dart';
import 'routing_algorithm_ui.dart';

final class RoutingPanel extends GetView<RoutingController> {
  const RoutingPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final routingState = controller.state.value;
      final mapState = Get.find<RouteMapController>().state.value;
      return SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Chọn hành trình',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              mapState.hasBothEndpoints
                  ? 'Chọn tiêu chí và thuật toán để tìm đường trên mạng phố OSM.'
                  : 'Chạm A/B rồi chọn hai vị trí trong vùng trung tâm Hà Nội.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            _CostModeSelector(state: routingState),
            const SizedBox(height: AppSpacing.md),
            _AlgorithmChips(state: routingState),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed:
                  mapState.hasBothEndpoints &&
                      routingState.status != AsyncStatus.loading
                  ? controller.runBenchmark
                  : null,
              icon: const Icon(Icons.analytics_outlined),
              label: const Text('So sánh thuật toán'),
            ),
            const SizedBox(height: AppSpacing.lg),
            _PanelBody(state: routingState),
          ],
        ),
      );
    });
  }
}

final class _CostModeSelector extends GetView<RoutingController> {
  const _CostModeSelector({required this.state});

  final RoutingViewState state;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<RoutingCostMode>(
      segments: const [
        ButtonSegment(
          value: RoutingCostMode.distance,
          icon: Icon(Icons.straighten),
          label: Text('Km'),
        ),
        ButtonSegment(
          value: RoutingCostMode.freeFlowTravelTime,
          icon: Icon(Icons.schedule),
          label: Text('ETA'),
        ),
      ],
      selected: {state.costMode},
      onSelectionChanged: (value) => controller.changeCostMode(value.single),
    );
  }
}

final class _AlgorithmChips extends GetView<RoutingController> {
  const _AlgorithmChips({required this.state});

  final RoutingViewState state;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: [
        for (final algorithm in const [
          RoutingAlgorithmType.dijkstra,
          RoutingAlgorithmType.aStar,
          RoutingAlgorithmType.bidirectionalDijkstra,
        ])
          FilterChip(
            avatar: Icon(algorithm.icon, size: 18),
            label: Text(algorithm.label),
            selected: state.selectedAlgorithms.contains(algorithm),
            onSelected: (_) => controller.toggleAlgorithm(algorithm),
          ),
      ],
    );
  }
}

final class _PanelBody extends StatelessWidget {
  const _PanelBody({required this.state});

  final RoutingViewState state;

  @override
  Widget build(BuildContext context) {
    return switch (state.status) {
      AsyncStatus.loading => const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LinearProgressIndicator(),
          SizedBox(height: AppSpacing.sm),
          Text('Đang chạy benchmark trong routing isolate...'),
        ],
      ),
      AsyncStatus.failure => _FailureView(state: state),
      AsyncStatus.success when state.report != null => _ResultList(
        state: state,
      ),
      _ => const SizedBox.shrink(),
    };
  }
}

final class _FailureView extends StatelessWidget {
  const _FailureView({required this.state});

  final RoutingViewState state;

  @override
  Widget build(BuildContext context) {
    final failure = state.failure;
    if (failure == null) {
      return const SizedBox.shrink();
    }
    final message = FailureMessageMapper.map(failure);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(message.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(message.message),
          ],
        ),
      ),
    );
  }
}

final class _ResultList extends StatelessWidget {
  const _ResultList({required this.state});

  final RoutingViewState state;

  @override
  Widget build(BuildContext context) {
    final report = state.report!;
    final fastest = report.results.reduce(
      (a, b) => a.medianMicroseconds <= b.medianMicroseconds ? a : b,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Tính nhanh nhất: ${fastest.algorithm.label}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Đường mờ là các đoạn phố thuật toán đã loang; đường đậm là tuyến tối ưu. '
          'Khi chọn nhiều thuật toán, hoạt ảnh dùng thuật toán đầu tiên. '
          'TomTom cho biết mật độ nhưng chưa thay đổi trọng số ETA.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final result in report.results) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        result.algorithm.icon,
                        color: result.algorithm.color(context),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          result.algorithm.label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (result.algorithm == fastest.algorithm)
                        const Badge(label: Text('Tính nhanh')),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Median ${RouteLabFormatters.computationTime(result.medianMicroseconds)} • '
                    'P95 ${RouteLabFormatters.computationTime(result.p95Microseconds)}',
                  ),
                  Text(
                    '${RouteLabFormatters.distance(result.representativeRoute.metrics.distanceMeters)} • '
                    '${RouteLabFormatters.eta(result.representativeRoute.metrics.estimatedTravelTimeSeconds)} • '
                    '${result.representativeRoute.metrics.visitedNodeCount} node duyệt',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }
}
