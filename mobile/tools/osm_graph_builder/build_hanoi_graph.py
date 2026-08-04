#!/usr/bin/env python3
import json
import math
import os
import urllib.parse
import urllib.request


BBOX = (20.8000, 105.5500, 21.2500, 106.0000)
GRID_SIZE = 4
OUTPUT = "assets/graph/hanoi_inner.roads.json"
PBF_INPUT = os.environ.get("OSM_PBF", "/tmp/vietnam-latest.osm.pbf")

HIGHWAY_SPEEDS = {
    "motorway": 80,
    "motorway_link": 40,
    "trunk": 60,
    "trunk_link": 35,
    "primary": 50,
    "primary_link": 30,
    "secondary": 40,
    "secondary_link": 25,
    "tertiary": 35,
    "tertiary_link": 25,
    "unclassified": 30,
    "residential": 25,
    "living_street": 10,
    "service": 15,
}


def haversine(a, b):
    lat1, lon1 = math.radians(a[0]), math.radians(a[1])
    lat2, lon2 = math.radians(b[0]), math.radians(b[1])
    dlat = lat2 - lat1
    dlon = lon2 - lon1
    h = math.sin(dlat / 2) ** 2 + math.cos(lat1) * math.cos(lat2) * math.sin(dlon / 2) ** 2
    return 6371008.8 * 2 * math.asin(math.sqrt(h))


def parse_speed(tags, fallback):
    raw = tags.get("maxspeed")
    if not raw:
        return fallback
    raw = raw.lower().strip()
    first = raw.split(";")[0].strip()
    try:
        if first.endswith("mph"):
            return max(5, min(130, round(float(first[:-3].strip()) * 1.609344)))
        return max(5, min(130, round(float("".join(ch for ch in first if ch.isdigit() or ch == ".")))))
    except ValueError:
        return fallback


def is_allowed(tags):
    highway = tags.get("highway")
    if highway not in HIGHWAY_SPEEDS:
        return False
    for key in ("access", "vehicle", "motor_vehicle"):
        if tags.get(key) in ("no", "private"):
            return False
    return True


def is_oneway(tags):
    if tags.get("junction") == "roundabout":
        return 1
    value = tags.get("oneway", "").lower()
    if value in ("yes", "1", "true"):
        return 1
    if value == "-1":
        return -1
    return 0


def fetch_tile(bounds, endpoint_offset):
    south, west, north, east = bounds
    allowed_highways = "|".join(HIGHWAY_SPEEDS)
    query = f"""
    [out:json][timeout:120];
    (
      way["highway"~"^({allowed_highways})$"]({south},{west},{north},{east});
    );
    (._;>;);
    out body;
    """
    data = urllib.parse.urlencode({"data": query}).encode()
    endpoints = [
        "https://overpass-api.de/api/interpreter",
        "https://overpass.kumi.systems/api/interpreter",
        "https://overpass.openstreetmap.ru/api/interpreter",
    ]
    last_error = None
    ordered_endpoints = endpoints[endpoint_offset:] + endpoints[:endpoint_offset]
    for endpoint in ordered_endpoints:
        try:
            request = urllib.request.Request(
                endpoint,
                data=data,
                headers={"User-Agent": "RouteLab local graph builder"},
            )
            with urllib.request.urlopen(request, timeout=150) as response:
                return json.loads(response.read().decode())
        except Exception as error:
            last_error = error
    raise last_error


def fetch_osm():
    south, west, north, east = BBOX
    lat_step = (north - south) / GRID_SIZE
    lon_step = (east - west) / GRID_SIZE
    elements = {}
    tile_count = GRID_SIZE * GRID_SIZE
    tile_index = 0
    for row in range(GRID_SIZE):
        for column in range(GRID_SIZE):
            tile_index += 1
            tile_bounds = (
                south + row * lat_step,
                west + column * lon_step,
                south + (row + 1) * lat_step,
                west + (column + 1) * lon_step,
            )
            print(f"Fetching OSM tile {tile_index}/{tile_count}: {tile_bounds}", flush=True)
            tile = fetch_tile(tile_bounds, (tile_index - 1) % 3)
            for element in tile["elements"]:
                elements[(element["type"], element["id"])] = element
    return {"elements": list(elements.values())}


def read_pbf():
    import osmium

    south, west, north, east = BBOX

    class RoadHandler(osmium.SimpleHandler):
        def __init__(self):
            super().__init__()
            self.raw_nodes = {}
            self.ways = []

        def way(self, way):
            tags = dict(way.tags)
            if not is_allowed(tags):
                return
            nodes = []
            intersects = False
            for node in way.nodes:
                if not node.location.valid():
                    return
                coordinate = (node.lat, node.lon)
                nodes.append((node.ref, coordinate))
                if south <= node.lat <= north and west <= node.lon <= east:
                    intersects = True
            if not intersects:
                return
            for node_id, coordinate in nodes:
                self.raw_nodes[node_id] = coordinate
            self.ways.append({"nodes": [node_id for node_id, _ in nodes], "tags": tags})

    handler = RoadHandler()
    print(f"Reading OSM PBF {PBF_INPUT}", flush=True)
    handler.apply_file(PBF_INPUT, locations=True, idx="flex_mem")
    return handler.raw_nodes, handler.ways


def main():
    if os.path.exists(PBF_INPUT):
        raw_nodes, ways = read_pbf()
        source = "OpenStreetMap Geofabrik Vietnam PBF"
    else:
        osm = fetch_osm()
        raw_nodes = {}
        ways = []
        for element in osm["elements"]:
            if element["type"] == "node":
                raw_nodes[element["id"]] = (element["lat"], element["lon"])
            elif element["type"] == "way" and is_allowed(element.get("tags", {})):
                ways.append(element)
        source = "OpenStreetMap Overpass API"

    used_node_ids = []
    used = set()
    for way in ways:
        for node_id in way["nodes"]:
            if node_id in raw_nodes and node_id not in used:
                used.add(node_id)
                used_node_ids.append(node_id)

    id_to_index = {node_id: index for index, node_id in enumerate(used_node_ids)}
    adjacency = [[] for _ in used_node_ids]
    edge_seen = set()

    for way in ways:
        tags = way.get("tags", {})
        speed = parse_speed(tags, HIGHWAY_SPEEDS[tags["highway"]])
        direction = is_oneway(tags)
        nodes = [node_id for node_id in way["nodes"] if node_id in id_to_index]
        for a, b in zip(nodes, nodes[1:]):
            ia, ib = id_to_index[a], id_to_index[b]
            length_dm = max(1, round(haversine(raw_nodes[a], raw_nodes[b]) * 10))
            if direction >= 0 and (ia, ib) not in edge_seen:
                adjacency[ia].append((ib, length_dm, speed))
                edge_seen.add((ia, ib))
            if direction <= 0 and (ib, ia) not in edge_seen:
                adjacency[ib].append((ia, length_dm, speed))
                edge_seen.add((ib, ia))

    edge_offsets = [0]
    edge_targets = []
    edge_lengths_dm = []
    edge_speeds = []
    for edges in adjacency:
        edges.sort(key=lambda item: item[0])
        for target, length_dm, speed in edges:
            edge_targets.append(target)
            edge_lengths_dm.append(length_dm)
            edge_speeds.append(speed)
        edge_offsets.append(len(edge_targets))

    lats = [round(raw_nodes[node_id][0] * 10000000) for node_id in used_node_ids]
    lons = [round(raw_nodes[node_id][1] * 10000000) for node_id in used_node_ids]
    payload = {
        "regionId": "hanoi-50km-osm",
        "graphVersion": "hanoi-50km-osm-overpass-2026-08-04",
        "formatVersion": 1,
        "source": source,
        "bounds": {
            "minLat": BBOX[0],
            "minLon": BBOX[1],
            "maxLat": BBOX[2],
            "maxLon": BBOX[3],
        },
        "nodeLatitudesE7": lats,
        "nodeLongitudesE7": lons,
        "edgeOffsets": edge_offsets,
        "edgeTargets": edge_targets,
        "edgeLengthsDecimeters": edge_lengths_dm,
        "edgeFreeFlowSpeedsKph": edge_speeds,
        "maxSpeedKph": max(edge_speeds) if edge_speeds else 1,
        "buildStats": {
            "nodeCount": len(used_node_ids),
            "edgeCount": len(edge_targets),
            "wayCount": len(ways),
        },
    }
    with open(OUTPUT, "w", encoding="utf-8") as handle:
        json.dump(payload, handle, separators=(",", ":"))
    print(f"Wrote {OUTPUT}: {len(used_node_ids)} nodes, {len(edge_targets)} edges")


if __name__ == "__main__":
    main()
