import 'package:flutter/material.dart';

@immutable
final class RouteLabSemanticColors
    extends ThemeExtension<RouteLabSemanticColors> {
  const RouteLabSemanticColors({
    required this.dijkstra,
    required this.aStar,
    required this.bidirectionalDijkstra,
    required this.bidirectionalAStar,
    required this.alt,
    required this.pointStart,
    required this.pointDestination,
    required this.trafficFree,
    required this.trafficModerate,
    required this.trafficSevere,
  });

  final Color dijkstra;
  final Color aStar;
  final Color bidirectionalDijkstra;
  final Color bidirectionalAStar;
  final Color alt;
  final Color pointStart;
  final Color pointDestination;
  final Color trafficFree;
  final Color trafficModerate;
  final Color trafficSevere;

  static RouteLabSemanticColors lightOrDark(Brightness brightness) {
    if (brightness == Brightness.dark) {
      return const RouteLabSemanticColors(
        dijkstra: Color(0xFF90CAF9),
        aStar: Color(0xFFCE93D8),
        bidirectionalDijkstra: Color(0xFF80DEEA),
        bidirectionalAStar: Color(0xFFFFB74D),
        alt: Color(0xFFF48FB1),
        pointStart: Color(0xFF6FDBAA),
        pointDestination: Color(0xFFFFB4AB),
        trafficFree: Color(0xFFA5D6A7),
        trafficModerate: Color(0xFFFFE082),
        trafficSevere: Color(0xFFEF9A9A),
      );
    }

    return const RouteLabSemanticColors(
      dijkstra: Color(0xFF1565C0),
      aStar: Color(0xFF7B1FA2),
      bidirectionalDijkstra: Color(0xFF00838F),
      bidirectionalAStar: Color(0xFFEF6C00),
      alt: Color(0xFFAD1457),
      pointStart: Color(0xFF006C4C),
      pointDestination: Color(0xFFC62828),
      trafficFree: Color(0xFF2E7D32),
      trafficModerate: Color(0xFFF9A825),
      trafficSevere: Color(0xFFC62828),
    );
  }

  @override
  RouteLabSemanticColors copyWith({
    Color? dijkstra,
    Color? aStar,
    Color? bidirectionalDijkstra,
    Color? bidirectionalAStar,
    Color? alt,
    Color? pointStart,
    Color? pointDestination,
    Color? trafficFree,
    Color? trafficModerate,
    Color? trafficSevere,
  }) {
    return RouteLabSemanticColors(
      dijkstra: dijkstra ?? this.dijkstra,
      aStar: aStar ?? this.aStar,
      bidirectionalDijkstra:
          bidirectionalDijkstra ?? this.bidirectionalDijkstra,
      bidirectionalAStar: bidirectionalAStar ?? this.bidirectionalAStar,
      alt: alt ?? this.alt,
      pointStart: pointStart ?? this.pointStart,
      pointDestination: pointDestination ?? this.pointDestination,
      trafficFree: trafficFree ?? this.trafficFree,
      trafficModerate: trafficModerate ?? this.trafficModerate,
      trafficSevere: trafficSevere ?? this.trafficSevere,
    );
  }

  @override
  RouteLabSemanticColors lerp(
    covariant RouteLabSemanticColors? other,
    double t,
  ) {
    if (other == null) {
      return this;
    }

    return RouteLabSemanticColors(
      dijkstra: Color.lerp(dijkstra, other.dijkstra, t)!,
      aStar: Color.lerp(aStar, other.aStar, t)!,
      bidirectionalDijkstra: Color.lerp(
        bidirectionalDijkstra,
        other.bidirectionalDijkstra,
        t,
      )!,
      bidirectionalAStar: Color.lerp(
        bidirectionalAStar,
        other.bidirectionalAStar,
        t,
      )!,
      alt: Color.lerp(alt, other.alt, t)!,
      pointStart: Color.lerp(pointStart, other.pointStart, t)!,
      pointDestination: Color.lerp(
        pointDestination,
        other.pointDestination,
        t,
      )!,
      trafficFree: Color.lerp(trafficFree, other.trafficFree, t)!,
      trafficModerate: Color.lerp(trafficModerate, other.trafficModerate, t)!,
      trafficSevere: Color.lerp(trafficSevere, other.trafficSevere, t)!,
    );
  }
}
