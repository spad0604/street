import 'package:get/get.dart';

import '../core/config/app_config.dart';
import '../features/routing/engine/worker/routing_worker_client.dart';
import 'bootstrap/app_bootstrapper.dart';

final class AppBinding extends Bindings {
  AppBinding(this.bootstrapResult);

  final BootstrapResult bootstrapResult;

  @override
  void dependencies() {
    Get.put<AppConfig>(bootstrapResult.config, permanent: true);
    Get.put<RoutingWorkerClient>(RoutingWorkerClient(), permanent: true);
  }
}
