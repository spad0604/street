from typing import Literal

from pydantic import BaseModel, Field


CostMode = Literal["distance", "free_flow_time", "cycling_time"]


class Coordinate(BaseModel):
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)


class SnapRequest(BaseModel):
    point: Coordinate
    maxDistanceMeters: float = Field(default=300.0, gt=0)


class RouteRequest(BaseModel):
    source: Coordinate | None = None
    destination: Coordinate | None = None
    sourceNodeId: int | None = Field(default=None, ge=0)
    destinationNodeId: int | None = Field(default=None, ge=0)
    maxSnapDistanceMeters: float = Field(default=300.0, gt=0)
    costMode: CostMode = "distance"


class SnapResponse(BaseModel):
    nodeId: int
    coordinate: Coordinate
    snappedCoordinate: Coordinate
    snapDistanceMeters: float


class RouteMetrics(BaseModel):
    distanceMeters: float
    estimatedTravelTimeSeconds: float
    totalCost: float
    visitedNodeCount: int
    relaxedEdgeCount: int
    pathNodeCount: int


class RouteResponse(BaseModel):
    source: SnapResponse
    destination: SnapResponse
    nodeIds: list[int]
    coordinates: list[Coordinate]
    metrics: RouteMetrics
