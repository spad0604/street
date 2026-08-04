from __future__ import annotations

import heapq
import math
from dataclasses import dataclass
from typing import Literal

from .graph import RoutingGraph, haversine_meters


CostMode = Literal["distance", "free_flow_time", "cycling_time"]
CYCLING_SPEED_KPH = 16.0


@dataclass(frozen=True)
class SnapResult:
    node_id: int
    snapped_coordinate: tuple[float, float]
    distance_meters: float


@dataclass(frozen=True)
class RouteResult:
    node_ids: list[int]
    distance_meters: float
    estimated_travel_time_seconds: float
    total_cost: float
    visited_node_count: int
    relaxed_edge_count: int


def snap_point(
    graph: RoutingGraph,
    point: tuple[float, float],
    max_distance_meters: float,
) -> SnapResult:
    best_node = -1
    best_distance = math.inf
    for node_id in range(graph.node_count):
        distance = haversine_meters(point, graph.coordinate(node_id))
        if distance < best_distance:
            best_node = node_id
            best_distance = distance

    if best_node < 0 or best_distance > max_distance_meters:
        raise ValueError("Point outside loaded road graph snap radius")

    return SnapResult(
        node_id=best_node,
        snapped_coordinate=graph.coordinate(best_node),
        distance_meters=best_distance,
    )


def shortest_path(
    graph: RoutingGraph,
    source_node_id: int,
    destination_node_id: int,
    cost_mode: CostMode,
) -> RouteResult:
    _check_node_id(graph, source_node_id)
    _check_node_id(graph, destination_node_id)

    distances = [math.inf] * graph.node_count
    previous = [-1] * graph.node_count
    distances[source_node_id] = 0.0
    queue: list[tuple[float, int]] = [(0.0, source_node_id)]
    visited_node_count = 0
    relaxed_edge_count = 0

    while queue:
        cost, node_id = heapq.heappop(queue)
        if cost != distances[node_id]:
            continue
        visited_node_count += 1
        if node_id == destination_node_id:
            break

        for edge_id in graph.outgoing_edges(node_id):
            target = graph.edge_targets[edge_id]
            relaxed_edge_count += 1
            candidate = cost + _edge_cost(graph, edge_id, cost_mode)
            if candidate < distances[target]:
                distances[target] = candidate
                previous[target] = node_id
                heapq.heappush(queue, (candidate, target))

    if not math.isfinite(distances[destination_node_id]):
        raise ValueError("No route found between selected points")

    node_ids = _reconstruct_path(previous, source_node_id, destination_node_id)
    distance_meters, free_flow_seconds = _path_metrics(graph, node_ids)
    estimated_seconds = (
        distance_meters / (CYCLING_SPEED_KPH * 1000 / 3600)
        if cost_mode == "cycling_time"
        else free_flow_seconds
    )

    return RouteResult(
        node_ids=node_ids,
        distance_meters=distance_meters,
        estimated_travel_time_seconds=estimated_seconds,
        total_cost=distances[destination_node_id],
        visited_node_count=visited_node_count,
        relaxed_edge_count=relaxed_edge_count,
    )


def _check_node_id(graph: RoutingGraph, node_id: int) -> None:
    if node_id < 0 or node_id >= graph.node_count:
        raise ValueError(f"Node id {node_id} is outside graph bounds")


def _edge_cost(graph: RoutingGraph, edge_id: int, cost_mode: CostMode) -> float:
    distance_meters = graph.edge_lengths_dm[edge_id] / 10
    if cost_mode == "distance":
        return distance_meters
    if cost_mode == "cycling_time":
        return distance_meters / (CYCLING_SPEED_KPH * 1000 / 3600)
    speed_mps = max(1.0, graph.edge_speeds_kph[edge_id] * 1000 / 3600)
    return distance_meters / speed_mps


def _reconstruct_path(
    previous: list[int],
    source_node_id: int,
    destination_node_id: int,
) -> list[int]:
    path = [destination_node_id]
    node_id = destination_node_id
    while node_id != source_node_id:
        node_id = previous[node_id]
        if node_id < 0:
            raise ValueError("No route found between selected points")
        path.append(node_id)
    path.reverse()
    return path


def _path_metrics(graph: RoutingGraph, node_ids: list[int]) -> tuple[float, float]:
    edge_by_pair: dict[tuple[int, int], int] = {}
    for node_id in node_ids:
        for edge_id in graph.outgoing_edges(node_id):
            edge_by_pair[(node_id, graph.edge_targets[edge_id])] = edge_id

    distance_meters = 0.0
    free_flow_seconds = 0.0
    for source, target in zip(node_ids, node_ids[1:]):
        edge_id = edge_by_pair[(source, target)]
        length = graph.edge_lengths_dm[edge_id] / 10
        distance_meters += length
        speed_mps = max(1.0, graph.edge_speeds_kph[edge_id] * 1000 / 3600)
        free_flow_seconds += length / speed_mps
    return distance_meters, free_flow_seconds
