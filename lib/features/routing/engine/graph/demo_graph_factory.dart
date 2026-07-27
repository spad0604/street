import 'dart:typed_data';

import 'csr_routing_graph.dart';

abstract final class DemoGraphFactory {
  static CsrRoutingGraph create() {
    return CsrRoutingGraph(
      nodeLatitudesE7: Int32List.fromList(const [
        210285000,
        210292000,
        210278000,
        210300000,
        210285000,
        210310000,
      ]),
      nodeLongitudesE7: Int32List.fromList(const [
        1058542000,
        1058600000,
        1058615000,
        1058680000,
        1058700000,
        1058750000,
      ]),
      edgeOffsets: Uint32List.fromList(const [0, 2, 4, 5, 6, 7, 7]),
      edgeTargets: Uint32List.fromList(const [1, 2, 3, 4, 4, 5, 5]),
      edgeLengthsDecimeters: Uint32List.fromList(const [
        6200,
        8700,
        7800,
        5600,
        7100,
        7400,
        6800,
      ]),
      edgeFreeFlowSpeedsKph: Uint16List.fromList(const [
        35,
        30,
        40,
        25,
        30,
        40,
        35,
      ]),
      maxSpeedKph: 40,
      regionId: 'hanoi-demo',
      graphVersion: 'demo-hanoi-2026.07',
      bounds: const <String, Object?>{
        'minLat': 21.0278,
        'minLon': 105.8542,
        'maxLat': 21.031,
        'maxLon': 105.875,
      },
    );
  }
}
