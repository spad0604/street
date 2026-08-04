import '../../../../core/error/result.dart';
import '../../../../core/geo/geo_point.dart';
import '../entities/route_endpoint.dart';
import '../repositories/routing_repository.dart';

final class SnapRouteEndpoint {
  const SnapRouteEndpoint(this._repository);

  final RoutingRepository _repository;

  Future<Result<RouteEndpoint>> call({
    required GeoPoint point,
    required double maxDistanceMeters,
    required String? label,
  }) {
    return _repository.snapPoint(
      point: point,
      maxDistanceMeters: maxDistanceMeters,
      label: label,
    );
  }
}
