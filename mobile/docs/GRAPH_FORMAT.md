# Graph Data

Current local graph asset:

- File: `assets/graph/hanoi_inner.roads.json`
- Source: OpenStreetMap via Overpass API, preprocessed locally.
- Region: central Hanoi bbox `21.0180,105.8350,21.0450,105.8750`.
- Size: 9,075 nodes and 17,151 directed edges.
- Runtime: parsed inside the routing worker isolate into CSR typed arrays.

Builder:

```bash
python3 tools/osm_graph_builder/build_hanoi_graph.py
```

The app does not call a routing backend. Dijkstra/A* benchmark runs on this preprocessed graph on-device.
