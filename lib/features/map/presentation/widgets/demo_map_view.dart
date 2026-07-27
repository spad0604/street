import 'package:flutter/material.dart';

import '../../../../core/design_system/app_spacing.dart';
import '../../../../core/design_system/app_theme_extensions.dart';
import '../../../../core/geo/geo_point.dart';
import '../../../routing/domain/entities/benchmark_report.dart';
import '../models/map_view_state.dart';

final class DemoMapView extends StatefulWidget {
  const DemoMapView({
    required this.mapState,
    required this.report,
    required this.onPointSelected,
    super.key,
  });

  final MapViewState mapState;
  final BenchmarkReport? report;
  final ValueChanged<GeoPoint> onPointSelected;

  @override
  State<DemoMapView> createState() => _DemoMapViewState();
}

final class _DemoMapViewState extends State<DemoMapView> {
  Offset _panOffset = Offset.zero;
  Offset _scaleStartFocalPoint = Offset.zero;
  Offset _scaleStartPanOffset = Offset.zero;
  double _zoom = 1;
  double _scaleStartZoom = 1;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: 'Bản đồ demo RouteLab',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onScaleStart: (details) {
          _scaleStartFocalPoint = details.localFocalPoint;
          _scaleStartPanOffset = _panOffset;
          _scaleStartZoom = _zoom;
        },
        onScaleUpdate: (details) {
          if (details.pointerCount < 2) {
            return;
          }
          setState(() {
            final nextZoom = (_scaleStartZoom * details.scale).clamp(0.7, 4.0);
            final zoomRatio = nextZoom / _scaleStartZoom;
            final focalDelta = details.localFocalPoint - _scaleStartFocalPoint;
            _panOffset =
                _scaleStartPanOffset * zoomRatio +
                _scaleStartFocalPoint * (1 - zoomRatio) +
                focalDelta;
            _zoom = nextZoom;
          });
        },
        onDoubleTap: () {
          setState(() {
            _zoom = (_zoom * 1.35).clamp(0.7, 4.0);
          });
        },
        onLongPressStart: (details) =>
            _selectFromOffset(context, details.localPosition),
        onTapUp: (details) => _selectFromOffset(context, details.localPosition),
        child: CustomPaint(
          painter: _DemoMapPainter(
            scheme: scheme,
            semantic: Theme.of(context).extension<RouteLabSemanticColors>()!,
            mapState: widget.mapState,
            report: widget.report,
            panOffset: _panOffset,
            zoom: _zoom,
          ),
          child: Stack(
            children: [
              Align(
                alignment: Alignment.bottomRight,
                child: SafeArea(
                  top: false,
                  left: false,
                  child: Padding(
                    padding: const EdgeInsets.only(
                      right: AppSpacing.sm,
                      bottom: 72,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox.square(
                            dimension: 48,
                            child: IconButton(
                              tooltip: 'Phóng to',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _changeZoom(1.25),
                              icon: const Icon(Icons.add),
                            ),
                          ),
                          Divider(
                            height: 1,
                            indent: AppSpacing.xs,
                            endIndent: AppSpacing.xs,
                            color: scheme.outlineVariant,
                          ),
                          SizedBox.square(
                            dimension: 48,
                            child: IconButton(
                              tooltip: 'Thu nhỏ',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _changeZoom(0.8),
                              icon: const Icon(Icons.remove),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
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
                        color: scheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xs,
                          vertical: AppSpacing.xxs,
                        ),
                        child: Text(
                          '© OpenStreetMap contributors • Traffic mô phỏng',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _changeZoom(double factor) {
    setState(() {
      _zoom = (_zoom * factor).clamp(0.7, 4.0);
    });
  }

  void _selectFromOffset(BuildContext context, Offset offset) {
    final box = context.findRenderObject()! as RenderBox;
    final size = box.size;
    final center = Offset(size.width / 2, size.height / 2);
    final mapOffset = (offset - _panOffset - center) / _zoom + center;
    final normalizedX = (mapOffset.dx / size.width).clamp(0.0, 1.0);
    final normalizedY = (mapOffset.dy / size.height).clamp(0.0, 1.0);
    widget.onPointSelected(
      GeoPoint(
        latitude: 21.031 - normalizedY * 0.0032,
        longitude: 105.8542 + normalizedX * 0.0208,
      ),
    );
  }
}

final class _DemoMapPainter extends CustomPainter {
  _DemoMapPainter({
    required this.scheme,
    required this.semantic,
    required this.mapState,
    required this.report,
    required this.panOffset,
    required this.zoom,
  });

  final ColorScheme scheme;
  final RouteLabSemanticColors semantic;
  final MapViewState mapState;
  final BenchmarkReport? report;
  final Offset panOffset;
  final double zoom;

  static const _nodes = <GeoPoint>[
    GeoPoint(latitude: 21.0285, longitude: 105.8542),
    GeoPoint(latitude: 21.0292, longitude: 105.86),
    GeoPoint(latitude: 21.0278, longitude: 105.8615),
    GeoPoint(latitude: 21.03, longitude: 105.868),
    GeoPoint(latitude: 21.0285, longitude: 105.87),
    GeoPoint(latitude: 21.031, longitude: 105.875),
  ];
  static const _edges = <(int, int)>[
    (0, 1),
    (0, 2),
    (1, 3),
    (1, 4),
    (2, 4),
    (3, 5),
    (4, 5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = scheme.surfaceContainerLowest,
    );
    final roadPaint = Paint()
      ..color = scheme.outlineVariant
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    for (final edge in _edges) {
      canvas.drawLine(
        _project(_nodes[edge.$1], size),
        _project(_nodes[edge.$2], size),
        roadPaint,
      );
    }

    final routes = report?.results ?? const [];
    for (final result in routes) {
      final points = result.representativeRoute.coordinates
          .map((point) => _project(point, size))
          .toList();
      if (points.length < 2) {
        continue;
      }
      final casing = Paint()
        ..color = scheme.surface
        ..strokeWidth = 11
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final inner = Paint()
        ..color = result.algorithm.colorFrom(semantic)
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (final point in points.skip(1)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas
        ..drawPath(path, casing)
        ..drawPath(path, inner);
    }

    _drawMarker(
      canvas,
      size,
      mapState.start?.snappedCoordinate,
      'A',
      semantic.pointStart,
    );
    _drawMarker(
      canvas,
      size,
      mapState.destination?.snappedCoordinate,
      'B',
      semantic.pointDestination,
    );
  }

  void _drawMarker(
    Canvas canvas,
    Size size,
    GeoPoint? point,
    String label,
    Color color,
  ) {
    if (point == null) {
      return;
    }
    final center = _project(point, size);
    canvas.drawCircle(center, 15, Paint()..color = color);
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: scheme.surface,
          fontSize: 14,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      center - Offset(painter.width / 2, painter.height / 2),
    );
  }

  Offset _project(GeoPoint point, Size size) {
    final x = (point.longitude - 105.8542) / 0.0208 * size.width;
    final y = (21.031 - point.latitude) / 0.0032 * size.height;
    final center = Offset(size.width / 2, size.height / 2);
    return (Offset(x, y) - center) * zoom + center + panOffset;
  }

  @override
  bool shouldRepaint(covariant _DemoMapPainter oldDelegate) {
    return oldDelegate.mapState != mapState ||
        oldDelegate.report != report ||
        oldDelegate.panOffset != panOffset ||
        oldDelegate.zoom != zoom;
  }
}

extension on Object {
  Color colorFrom(RouteLabSemanticColors semantic) {
    return switch (this) {
      final dynamic value when value.name == 'dijkstra' => semantic.dijkstra,
      final dynamic value when value.name == 'aStar' => semantic.aStar,
      final dynamic value when value.name == 'bidirectionalDijkstra' =>
        semantic.bidirectionalDijkstra,
      final dynamic value when value.name == 'bidirectionalAStar' =>
        semantic.bidirectionalAStar,
      _ => semantic.alt,
    };
  }
}
