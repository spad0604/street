import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/design_system/app_spacing.dart';
import '../../../../core/design_system/app_theme_extensions.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../routing/domain/entities/algorithm_benchmark_result.dart';
import '../../../routing/domain/entities/route_trace_segment.dart';
import '../../../routing/domain/entities/routing_algorithm_type.dart';
import '../../../routing/presentation/controllers/routing_controller.dart';
import '../controllers/map_controller.dart';

final class RouteLabMapView extends StatefulWidget {
  const RouteLabMapView({
    required this.config,
    required this.onPointSelected,
    super.key,
  });

  final AppConfig config;
  final ValueChanged<GeoPoint> onPointSelected;

  @override
  State<RouteLabMapView> createState() => _RouteLabMapViewState();
}

final class _RouteLabMapViewState extends State<RouteLabMapView> {
  MapLibreMapController? _controller;
  var _isStyleLoaded = false;
  Object? _lastAnnotationSignature;
  Timer? _traceTimer;
  var _traceGeneration = 0;
  final _workers = <Worker>[];
  Object? _lastCameraSignature;

  RouteMapController get _mapController => Get.find<RouteMapController>();
  RoutingController get _routingController => Get.find<RoutingController>();

  @override
  void initState() {
    super.initState();
    _workers
      ..add(ever(_mapController.state, (_) => _refreshAnnotations()))
      ..add(ever(_routingController.state, (_) => _refreshAnnotations()));
  }

  @override
  void dispose() {
    _traceTimer?.cancel();
    for (final worker in _workers) {
      worker.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final styleString = widget.config.mapStyleUrl.isEmpty
        ? MapLibreStyles.demo
        : widget.config.mapStyleUrl;
    final center = widget.config.initialCenter;

    return Stack(
      children: [
        MapLibreMap(
          styleString: styleString,
          initialCameraPosition: CameraPosition(
            target: LatLng(center.latitude, center.longitude),
            zoom: widget.config.initialZoom,
          ),
          minMaxZoomPreference: const MinMaxZoomPreference(5, 20),
          scrollGesturesEnabled: true,
          zoomGesturesEnabled: true,
          rotateGesturesEnabled: true,
          tiltGesturesEnabled: true,
          doubleClickZoomEnabled: true,
          logoEnabled: false,
          attributionButtonPosition: AttributionButtonPosition.bottomLeft,
          attributionButtonMargins: const Point(12, 12),
          onMapCreated: (controller) {
            _controller = controller;
          },
          onStyleLoadedCallback: () {
            _isStyleLoaded = true;
            _syncTrafficLayerVisibility();
            _refreshAnnotations(force: true);
          },
          onMapClick: (_, latLng) => _select(latLng),
          onMapLongClick: (_, latLng) => _select(latLng),
        ),
        Align(
          alignment: Alignment.bottomLeft,
          child: SafeArea(
            top: false,
            right: false,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: AppSpacing.xxs,
                  ),
                  child: Text(
                    '© OpenStreetMap contributors • MapLibre',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _select(LatLng latLng) {
    widget.onPointSelected(
      GeoPoint(latitude: latLng.latitude, longitude: latLng.longitude),
    );
  }

  void _refreshAnnotations({bool force = false}) {
    final controller = _controller;
    if (controller == null || !_isStyleLoaded) {
      return;
    }
    final signature = Object.hash(
      _mapController.state.value.start?.nodeId,
      _mapController.state.value.destination?.nodeId,
      _routingController.state.value.report?.id,
      _mapController.state.value.isTrafficVisible,
    );
    if (!force && signature == _lastAnnotationSignature) {
      return;
    }
    _lastAnnotationSignature = signature;
    _syncTrafficLayerVisibility();
    _fitRouteIfNeeded();
    _replaceAnnotations(controller);
  }

  Future<void> _replaceAnnotations(MapLibreMapController controller) async {
    _traceTimer?.cancel();
    final generation = ++_traceGeneration;
    final semantic = Theme.of(context).extension<RouteLabSemanticColors>()!;
    final mapState = _mapController.state.value;
    final report = _routingController.state.value.report;
    await controller.clearLines();
    await controller.clearCircles();

    final routeResults = report?.results ?? const [];
    await _addEndpointCircle(
      controller: controller,
      point: mapState.start?.snappedCoordinate,
      color: semantic.pointStart,
    );
    await _addEndpointCircle(
      controller: controller,
      point: mapState.destination?.snappedCoordinate,
      color: semantic.pointDestination,
    );

    final traceResult = routeResults.firstOrNull;
    if (traceResult == null ||
        traceResult.representativeRoute.searchTraceSegments.isEmpty) {
      await _drawRoutes(
        controller: controller,
        generation: generation,
        semantic: semantic,
        results: routeResults,
      );
      return;
    }
    _animateSearchTrace(
      controller: controller,
      generation: generation,
      semantic: semantic,
      result: traceResult,
      routeResults: routeResults,
    );
  }

  void _animateSearchTrace({
    required MapLibreMapController controller,
    required int generation,
    required RouteLabSemanticColors semantic,
    required AlgorithmBenchmarkResult result,
    required List<AlgorithmBenchmarkResult> routeResults,
  }) {
    final trace = result.representativeRoute.searchTraceSegments;

    final batchSize = max(12, (trace.length / 90).ceil());
    var index = 0;
    var isUpdating = false;
    _traceTimer = Timer.periodic(const Duration(milliseconds: 55), (
      timer,
    ) async {
      if (!mounted || generation != _traceGeneration || controller.isDisposed) {
        timer.cancel();
        return;
      }
      if (isUpdating) {
        return;
      }
      isUpdating = true;
      final end = (index + batchSize).clamp(0, trace.length);
      final batch = trace.getRange(index, end);
      index = end;
      if (batch.isNotEmpty) {
        await controller.addLines([
          for (final segment in batch)
            LineOptions(
              geometry: [
                LatLng(segment.from.latitude, segment.from.longitude),
                LatLng(segment.to.latitude, segment.to.longitude),
              ],
              lineColor: _hex(
                segment.frontier == RouteTraceFrontier.source
                    ? semantic.pointStart
                    : semantic.pointDestination,
              ),
              lineWidth: 5,
              lineOpacity: 0.78,
            ),
        ]);
      }
      isUpdating = false;
      if (index >= trace.length) {
        timer.cancel();
        await _drawRoutes(
          controller: controller,
          generation: generation,
          semantic: semantic,
          results: routeResults,
        );
      }
    });
  }

  Future<void> _drawRoutes({
    required MapLibreMapController controller,
    required int generation,
    required RouteLabSemanticColors semantic,
    required List<AlgorithmBenchmarkResult> results,
  }) async {
    if (!mounted || generation != _traceGeneration || controller.isDisposed) {
      return;
    }
    for (final result in results) {
      final geometry = [
        for (final point in result.representativeRoute.coordinates)
          LatLng(point.latitude, point.longitude),
      ];
      if (geometry.length < 2) continue;
      await controller.addLine(
        LineOptions(
          geometry: geometry,
          lineColor: _hex(result.algorithm.routeColor(semantic)),
          lineWidth: 9,
          lineOpacity: 1,
        ),
      );
    }
  }

  Future<void> _syncTrafficLayerVisibility() async {
    final controller = _controller;
    if (controller == null ||
        !_isStyleLoaded ||
        !widget.config.hasTomTomApiKey) {
      return;
    }
    final visible = _mapController.state.value.isTrafficVisible;
    try {
      final layerIds = await controller.getLayerIds();
      for (final value in layerIds) {
        final layerId = value.toString();
        if (layerId.toLowerCase().contains('traffic')) {
          await controller.setLayerVisibility(layerId, visible);
        }
      }
    } on Object {
      // A custom style may not expose traffic layers; routing remains usable.
    }
  }

  Future<void> _fitRouteIfNeeded() async {
    final controller = _controller;
    final mapState = _mapController.state.value;
    if (controller == null || !_isStyleLoaded) return;
    final signature = Object.hash(
      mapState.start?.nodeId,
      mapState.destination?.nodeId,
      _routingController.state.value.report?.id,
    );
    if (signature == _lastCameraSignature) return;
    _lastCameraSignature = signature;

    final points = <GeoPoint>[
      if (mapState.start case final start?) start.snappedCoordinate,
      if (mapState.destination case final destination?)
        destination.snappedCoordinate,
      ...?_routingController
          .state
          .value
          .report
          ?.results
          .firstOrNull
          ?.representativeRoute
          .coordinates,
    ];
    if (points.length < 2) return;
    final minLat = points.map((point) => point.latitude).reduce(min);
    final maxLat = points.map((point) => point.latitude).reduce(max);
    final minLon = points.map((point) => point.longitude).reduce(min);
    final maxLon = points.map((point) => point.longitude).reduce(max);
    await controller.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(minLat, minLon),
          northeast: LatLng(maxLat, maxLon),
        ),
        left: 56,
        top: 210,
        right: 56,
        bottom: 180,
      ),
      duration: const Duration(milliseconds: 500),
    );
  }

  Future<void> _addEndpointCircle({
    required MapLibreMapController controller,
    required GeoPoint? point,
    required Color color,
  }) async {
    if (point == null) {
      return;
    }
    await controller.addCircle(
      CircleOptions(
        geometry: LatLng(point.latitude, point.longitude),
        circleRadius: 8,
        circleColor: _hex(color),
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 2,
      ),
    );
  }

  String _hex(Color color) {
    final value = color.toARGB32() & 0xFFFFFF;
    return '#${value.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }
}

extension on RoutingAlgorithmType {
  Color routeColor(RouteLabSemanticColors semantic) {
    return switch (this) {
      RoutingAlgorithmType.dijkstra => semantic.dijkstra,
      RoutingAlgorithmType.aStar => semantic.aStar,
      RoutingAlgorithmType.bidirectionalDijkstra =>
        semantic.bidirectionalDijkstra,
      RoutingAlgorithmType.bidirectionalAStar => semantic.bidirectionalAStar,
      RoutingAlgorithmType.alt => semantic.alt,
    };
  }
}
