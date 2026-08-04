import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:street/core/error/result.dart';
import 'package:street/core/geo/geo_point.dart';
import 'package:street/features/routing/domain/entities/benchmark_configuration.dart';
import 'package:street/features/routing/domain/entities/routing_algorithm_type.dart';
import 'package:street/features/routing/domain/entities/routing_cost_mode.dart';
import 'package:street/features/routing/engine/worker/routing_worker_client.dart';

void main() {
  test('worker loads OSM graph, snaps points, and benchmarks routes', () async {
    final client = RoutingWorkerClient();
    addTearDown(client.dispose);

    final graphJson = await File(
      'assets/graph/hanoi_inner.roads.json',
    ).readAsString();
    final loadResult = await client.loadGraph(graphJson);
    expect(loadResult, isA<Success>());

    final sourceResult = await client.snapPoint(
      point: const GeoPoint(latitude: 20.82, longitude: 105.58),
      maxDistanceMeters: 900,
      label: 'A',
    );
    final destinationResult = await client.snapPoint(
      point: const GeoPoint(latitude: 21.22, longitude: 105.97),
      maxDistanceMeters: 900,
      label: 'B',
    );
    expect(sourceResult, isA<Success>());
    expect(destinationResult, isA<Success>());

    final reportResult = await client.benchmark(
      source: (sourceResult as Success).value,
      destination: (destinationResult as Success).value,
      configuration: const BenchmarkConfiguration(
        algorithms: [
          RoutingAlgorithmType.dijkstra,
          RoutingAlgorithmType.aStar,
          RoutingAlgorithmType.bidirectionalDijkstra,
        ],
        costMode: RoutingCostMode.freeFlowTravelTime,
        warmupRuns: 1,
        measuredRuns: 3,
      ),
    );

    if (reportResult case ErrorResult(failure: final failure)) {
      fail(failure.debugMessage);
    }
    final report = (reportResult as Success).value;
    expect(report.results, hasLength(3));
    expect(report.isValid, isTrue, reason: report.validationMessages.join(', '));
  });
}
