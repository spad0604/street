from __future__ import annotations

import json
import math
import os
from dataclasses import dataclass
from pathlib import Path


DEFAULT_GRAPH_PATH = (
    Path(__file__).resolve().parents[2]
    / "mobile"
    / "assets"
    / "graph"
    / "hanoi_inner.roads.json"
)


@dataclass(frozen=True)
class GraphInfo:
    region_id: str
    graph_version: str
    node_count: int
    edge_count: int
    bounds: dict[str, object]
    max_speed_kph: float
    source: str | None


class RoutingGraph:
    def __init__(self, payload: dict[str, object]) -> None:
        self.region_id = str(payload["regionId"])
        self.graph_version = str(payload["graphVersion"])
        self.bounds = dict(payload["bounds"])  # type: ignore[arg-type]
        self.source = payload.get("source")
        self.node_latitudes_e7 = [int(value) for value in payload["nodeLatitudesE7"]]  # type: ignore[index]
        self.node_longitudes_e7 = [int(value) for value in payload["nodeLongitudesE7"]]  # type: ignore[index]
        self.edge_offsets = [int(value) for value in payload["edgeOffsets"]]  # type: ignore[index]
        self.edge_targets = [int(value) for value in payload["edgeTargets"]]  # type: ignore[index]
        self.edge_lengths_dm = [int(value) for value in payload["edgeLengthsDecimeters"]]  # type: ignore[index]
        self.edge_speeds_kph = [int(value) for value in payload["edgeFreeFlowSpeedsKph"]]  # type: ignore[index]
        self.max_speed_kph = float(payload.get("maxSpeedKph", 1))

    @property
    def node_count(self) -> int:
        return len(self.node_latitudes_e7)

    @property
    def edge_count(self) -> int:
        return len(self.edge_targets)

    def info(self) -> GraphInfo:
        return GraphInfo(
            region_id=self.region_id,
            graph_version=self.graph_version,
            node_count=self.node_count,
            edge_count=self.edge_count,
            bounds=self.bounds,
            max_speed_kph=self.max_speed_kph,
            source=str(self.source) if self.source is not None else None,
        )

    def latitude(self, node_id: int) -> float:
        return self.node_latitudes_e7[node_id] / 10_000_000

    def longitude(self, node_id: int) -> float:
        return self.node_longitudes_e7[node_id] / 10_000_000

    def coordinate(self, node_id: int) -> tuple[float, float]:
        return self.latitude(node_id), self.longitude(node_id)

    def outgoing_edges(self, node_id: int) -> range:
        return range(self.edge_offsets[node_id], self.edge_offsets[node_id + 1])


def graph_path() -> Path:
    return Path(os.environ.get("ROUTELAB_GRAPH_PATH", DEFAULT_GRAPH_PATH))


def load_graph(path: Path | None = None) -> RoutingGraph:
    target = path or graph_path()
    with target.open("r", encoding="utf-8") as handle:
        payload = json.load(handle)
    return RoutingGraph(payload)


def haversine_meters(a: tuple[float, float], b: tuple[float, float]) -> float:
    lat1, lon1 = math.radians(a[0]), math.radians(a[1])
    lat2, lon2 = math.radians(b[0]), math.radians(b[1])
    dlat = lat2 - lat1
    dlon = lon2 - lon1
    h = (
        math.sin(dlat / 2) ** 2
        + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    )
    return 6_371_008.8 * 2 * math.asin(math.sqrt(h))
