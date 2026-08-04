import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/design_system/app_spacing.dart';
import '../../features/routing/engine/worker/routing_worker_client.dart';
import '../app_routes.dart';

final class BootstrapPage extends StatefulWidget {
  const BootstrapPage({super.key});

  @override
  State<BootstrapPage> createState() => _BootstrapPageState();
}

final class _BootstrapPageState extends State<BootstrapPage> {
  String _message = 'Đang khởi tạo RouteLab...';

  @override
  void initState() {
    super.initState();
    _prepare();
  }

  Future<void> _prepare() async {
    setState(
      () => _message = 'Đang tải dữ liệu đường OSM Hà Nội trong isolate...',
    );
    final worker = Get.find<RoutingWorkerClient>();
    await worker.start();
    final graphJson = await rootBundle.loadString(
      'assets/graph/hanoi_inner.roads.json',
    );
    await worker.loadGraph(graphJson);
    if (!mounted) {
      return;
    }
    Get.offAllNamed<void>(AppRoutes.shell);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  label: 'RouteLab',
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: scheme.primaryContainer,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Icon(
                      Icons.route,
                      size: 40,
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Text('RouteLab', style: theme.textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.md),
                LinearProgressIndicator(
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _message,
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
