import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design_system/app_spacing.dart';
import '../../../routing/presentation/widgets/routing_panel.dart';
import '../controllers/map_controller.dart';
import '../models/map_view_state.dart';
import '../widgets/route_lab_map_view.dart';
import '../widgets/route_point_selector_card.dart';

final class MapPage extends StatelessWidget {
  const MapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 840;
    final mapController = Get.find<RouteMapController>();

    final map = Stack(
      children: [
        Positioned.fill(
          child: RouteLabMapView(
            config: Get.find<AppConfig>(),
            onPointSelected: mapController.selectPointFromMap,
          ),
        ),
        Positioned(
          left: AppSpacing.md,
          right: isWide ? null : AppSpacing.md,
          top: 0,
          width: isWide ? 420 : null,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: AppSpacing.md),
              child: Obx(() {
                final mapState = mapController.state.value;
                return RoutePointSelectorCard(
                  start: mapState.start,
                  destination: mapState.destination,
                  selectionMode: mapState.selectionMode,
                  onStartTap: () => mapController.setSelectionMode(
                    RoutePointSelectionMode.start,
                  ),
                  onDestinationTap: () => mapController.setSelectionMode(
                    RoutePointSelectionMode.destination,
                  ),
                  onSwap: mapController.swapEndpoints,
                  onClear: mapController.clearEndpoints,
                );
              }),
            ),
          ),
        ),
        Positioned(
          right: AppSpacing.md,
          top: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.only(top: 184),
              child: Obx(() {
                final mapState = mapController.state.value;
                return Column(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Lớp bản đồ',
                      onPressed: () {},
                      icon: const Icon(Icons.layers_outlined),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    IconButton.filledTonal(
                      tooltip: Get.find<AppConfig>().hasTomTomApiKey
                          ? 'Bật tắt mật độ giao thông TomTom'
                          : 'Cần TOMTOM_API_KEY để xem mật độ giao thông',
                      onPressed: Get.find<AppConfig>().hasTomTomApiKey
                          ? mapController.toggleTrafficOverlay
                          : null,
                      icon: Icon(
                        mapState.isTrafficVisible
                            ? Icons.traffic
                            : Icons.traffic_outlined,
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),
        ),
      ],
    );

    if (isWide) {
      return Row(
        children: [
          Expanded(child: map),
          const SizedBox(width: 400, child: Material(child: RoutingPanel())),
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: map),
        const Align(alignment: Alignment.bottomCenter, child: _CompactPanel()),
      ],
    );
  }
}

final class _CompactPanel extends StatelessWidget {
  const _CompactPanel();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DraggableScrollableSheet(
      initialChildSize: 0.34,
      minChildSize: 0.22,
      maxChildSize: 0.72,
      builder: (context, controller) {
        return Material(
          elevation: 2,
          color: scheme.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          clipBehavior: Clip.antiAlias,
          child: PrimaryScrollController(
            controller: controller,
            child: const RoutingPanel(),
          ),
        );
      },
    );
  }
}
