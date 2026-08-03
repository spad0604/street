import '../geo/geo_point.dart';

final class AppConfig {
  const AppConfig({
    required this.appName,
    required this.defaultLocale,
    required this.initialCenter,
    required this.initialZoom,
    required this.graphVersion,
    required this.regionId,
    required this.tomTomApiKey,
    required this.mapStyleUrl,
  });

  const AppConfig.dev()
    : appName = 'RouteLab',
      defaultLocale = 'vi',
      initialCenter = const GeoPoint(latitude: 21.0285, longitude: 105.8542),
      initialZoom = 9.5,
      graphVersion = 'hanoi-50km-osm-overpass-2026-08-04',
      regionId = 'hanoi-50km-osm',
      tomTomApiKey = '',
      mapStyleUrl = '';

  final String appName;
  final String defaultLocale;
  final GeoPoint initialCenter;
  final double initialZoom;
  final String graphVersion;
  final String regionId;
  final String tomTomApiKey;
  final String mapStyleUrl;

  bool get hasTomTomApiKey => tomTomApiKey.isNotEmpty;
}
