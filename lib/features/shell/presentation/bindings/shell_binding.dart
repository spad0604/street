import 'package:get/get.dart';

import '../../../map/presentation/controllers/map_controller.dart';
import '../../../routing/data/repositories/routing_repository_impl.dart';
import '../../../routing/domain/repositories/routing_repository.dart';
import '../../../routing/domain/usecases/benchmark_selected_algorithms.dart';
import '../../../routing/domain/usecases/snap_route_endpoint.dart';
import '../../../routing/engine/worker/routing_worker_client.dart';
import '../../../routing/presentation/controllers/routing_controller.dart';
import '../controllers/shell_controller.dart';

final class ShellBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<RoutingRepository>(
      () => RoutingRepositoryImpl(Get.find<RoutingWorkerClient>()),
      fenix: true,
    );
    Get.lazyPut(() => SnapRouteEndpoint(Get.find<RoutingRepository>()));
    Get.lazyPut(
      () => BenchmarkSelectedAlgorithms(Get.find<RoutingRepository>()),
    );
    Get.put(ShellController());
    Get.put(RouteMapController(Get.find()));
    Get.put(RoutingController(Get.find()));
  }
}
