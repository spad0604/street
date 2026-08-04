from __future__ import annotations

from dataclasses import asdict

from fastapi import FastAPI, HTTPException

from .graph import RoutingGraph, graph_path, load_graph
from .routing import shortest_path, snap_point
from .schemas import (
    Coordinate,
    RouteMetrics,
    RouteRequest,
    RouteResponse,
    SnapRequest,
    SnapResponse,
)


app = FastAPI(title="RouteLab Routing Backend")
graph: RoutingGraph | None = None


@app.on_event("startup")
def load_graph_on_startup() -> None:
    global graph
    graph = load_graph()


@app.get("/health")
def health() -> dict[str, object]:
    return {"ok": True, "graphPath": str(graph_path()), "graphLoaded": graph is not None}


@app.get("/graph")
def graph_info() -> dict[str, object]:
    active_graph = _graph()
    return asdict(active_graph.info())


@app.post("/snap", response_model=SnapResponse)
def snap(request: SnapRequest) -> SnapResponse:
    active_graph = _graph()
    try:
        result = snap_point(
            active_graph,
            (request.point.latitude, request.point.longitude),
            request.maxDistanceMeters,
        )
    except ValueError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error
    return _snap_response(request.point, result)


@app.post("/route", response_model=RouteResponse)
def route(request: RouteRequest) -> RouteResponse:
    active_graph = _graph()
    try:
        source = _resolve_endpoint(
            active_graph,
            request.source,
            request.sourceNodeId,
            request.maxSnapDistanceMeters,
            "source",
        )
        destination = _resolve_endpoint(
            active_graph,
            request.destination,
            request.destinationNodeId,
            request.maxSnapDistanceMeters,
            "destination",
        )
        result = shortest_path(
            active_graph,
            source.nodeId,
            destination.nodeId,
            request.costMode,
        )
    except ValueError as error:
        raise HTTPException(status_code=400, detail=str(error)) from error

    return RouteResponse(
        source=source,
        destination=destination,
        nodeIds=result.node_ids,
        coordinates=[
            Coordinate(latitude=active_graph.latitude(node_id), longitude=active_graph.longitude(node_id))
            for node_id in result.node_ids
        ],
        metrics=RouteMetrics(
            distanceMeters=result.distance_meters,
            estimatedTravelTimeSeconds=result.estimated_travel_time_seconds,
            totalCost=result.total_cost,
            visitedNodeCount=result.visited_node_count,
            relaxedEdgeCount=result.relaxed_edge_count,
            pathNodeCount=len(result.node_ids),
        ),
    )


def _graph() -> RoutingGraph:
    if graph is None:
        raise HTTPException(status_code=503, detail="Graph is not loaded")
    return graph


def _resolve_endpoint(
    active_graph: RoutingGraph,
    coordinate: Coordinate | None,
    node_id: int | None,
    max_snap_distance_meters: float,
    field_name: str,
) -> SnapResponse:
    if node_id is not None:
        if node_id >= active_graph.node_count:
            raise ValueError(f"{field_name}NodeId is outside graph bounds")
        point = Coordinate(
            latitude=active_graph.latitude(node_id),
            longitude=active_graph.longitude(node_id),
        )
        return SnapResponse(
            nodeId=node_id,
            coordinate=point,
            snappedCoordinate=point,
            snapDistanceMeters=0.0,
        )
    if coordinate is None:
        raise ValueError(f"{field_name} coordinate or {field_name}NodeId is required")
    return _snap_response(
        coordinate,
        snap_point(
            active_graph,
            (coordinate.latitude, coordinate.longitude),
            max_snap_distance_meters,
        ),
    )


def _snap_response(coordinate: Coordinate, result: object) -> SnapResponse:
    return SnapResponse(
        nodeId=result.node_id,
        coordinate=coordinate,
        snappedCoordinate=Coordinate(
            latitude=result.snapped_coordinate[0],
            longitude=result.snapped_coordinate[1],
        ),
        snapDistanceMeters=result.distance_meters,
    )
