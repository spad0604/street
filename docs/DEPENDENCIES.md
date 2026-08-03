# Dependencies

## Runtime

- `get: ^4.7.3`
  - Required by the RouteLab specification for stable GetX navigation, dependency injection, and presentation state management.
  - Usage is limited to app composition, bindings, controllers, and widgets. Domain and routing engine code do not import GetX.
- `maplibre_gl: ^0.26.2`
  - Required by the RouteLab specification for real map rendering with MapLibre.
  - Wrapped inside `RouteLabMapView`; feature controllers do not hold MapLibre controller instances.

## Deferred Baseline Dependencies

Dio, geolocator, sqflite, vector tile decoding, and storage packages are intentionally not added in this slice because their corresponding milestones introduce traffic providers, location permissions, persistent benchmark history, and region storage.

## Local Configuration

Traffic keys must be passed at run/build time and must not be committed:

```bash
flutter run --dart-define=TOMTOM_API_KEY=<your-key>
flutter run --dart-define=MAP_STYLE_URL=<your-maplibre-style-url>
```
# Graph builder

The 50 km Hanoi graph is built from a Geofabrik Vietnam `.osm.pbf` snapshot.
The builder uses the Python `osmium` package only at build time; it is not an
application dependency.

```bash
python3 -m pip install osmium
OSM_PBF=/path/to/vietnam-latest.osm.pbf \
  python3 tools/osm_graph_builder/build_hanoi_graph.py
```
