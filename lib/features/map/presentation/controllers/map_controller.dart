import 'package:get/get.dart';

import '../../../../core/error/result.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../routing/domain/usecases/snap_route_endpoint.dart';
import '../models/map_view_state.dart';

final class RouteMapController extends GetxController {
  RouteMapController(this._snapRouteEndpoint);

  final SnapRouteEndpoint _snapRouteEndpoint;
  final Rx<MapViewState> state = const MapViewState.initial().obs;

  Future<void> selectPointFromMap(GeoPoint point) async {
    final mode = state.value.selectionMode;
    final result = await _snapRouteEndpoint(
      point: point,
      maxDistanceMeters: 2500,
      label: mode == RoutePointSelectionMode.start
          ? 'Điểm bắt đầu'
          : 'Điểm đến',
    );
    switch (result) {
      case Success(value: final endpoint):
        state.value = mode == RoutePointSelectionMode.start
            ? state.value.copyWith(
                start: endpoint,
                selectionMode: RoutePointSelectionMode.destination,
              )
            : state.value.copyWith(destination: endpoint);
      case ErrorResult():
        Get.snackbar(
          'Không đặt được điểm',
          'Điểm chọn nằm quá xa dữ liệu đường trung tâm Hà Nội.',
          snackPosition: SnackPosition.BOTTOM,
        );
    }
  }

  void setSelectionMode(RoutePointSelectionMode mode) {
    state.value = state.value.copyWith(selectionMode: mode);
  }

  void swapEndpoints() {
    state.value = MapViewState(
      selectionMode: state.value.selectionMode,
      start: state.value.destination,
      destination: state.value.start,
      isTrafficVisible: state.value.isTrafficVisible,
    );
  }

  void clearEndpoints() {
    state.value = const MapViewState.initial();
  }

  void toggleTrafficOverlay() {
    state.value = state.value.copyWith(
      isTrafficVisible: !state.value.isTrafficVisible,
    );
  }
}
