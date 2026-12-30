class_name MapData
extends RefCounted

## Single playable rural India village map matching the original game coordinates:
##   +X = East, -X = West
##   -Z = North (forward from spawn), +Z = South

const WORLD_HALF_SIZE: float = 195.0

const PLAYER_SPAWN := {"x": 0.0, "z": 108.0, "yaw": 0.0}
const POLICE_SPAWN := {"x": 0.0, "z": 132.0, "yaw": 0.0}

const MISSION_TITLE: String = "Village Breakout"
const MISSION_SUBTITLE: String = "Start the bike, clear the bazaar & reach the highway gate."

const ROAD_SEGMENTS: Array = [
	{"id": "village_south", "x1": 0.0, "z1": 148.0, "x2": 0.0, "z2": 40.0, "width": 7.4, "surface": "village"},
	{"id": "market_main", "x1": 0.0, "z1": 40.0, "x2": 0.0, "z2": -22.0, "width": 10.6, "surface": "village"},
	{"id": "west_alley_s", "x1": 0.0, "z1": 74.0, "x2": -34.0, "z2": 74.0, "width": 5.8, "surface": "dirt"},
	{"id": "west_alley_m", "x1": -34.0, "z1": 74.0, "x2": -34.0, "z2": 8.0, "width": 5.8, "surface": "dirt"},
	{"id": "west_alley_n", "x1": -34.0, "z1": 8.0, "x2": 0.0, "z2": 8.0, "width": 5.8, "surface": "dirt"},
	{"id": "dirt_east", "x1": 0.0, "z1": -22.0, "x2": 52.0, "z2": -22.0, "width": 7.2, "surface": "dirt"},
	{"id": "dirt_ne", "x1": 52.0, "z1": -22.0, "x2": 88.0, "z2": -62.0, "width": 7.6, "surface": "dirt"},
	{"id": "dirt_merge", "x1": 88.0, "z1": -62.0, "x2": 96.0, "z2": -94.0, "width": 8.6, "surface": "dirt"},
	{"id": "highway_west", "x1": -115.0, "z1": -98.0, "x2": 96.0, "z2": -98.0, "width": 14.5, "surface": "highway"},
	{"id": "highway_escape", "x1": 96.0, "z1": -98.0, "x2": 185.0, "z2": -98.0, "width": 15.0, "surface": "highway"},
	{"id": "north_link", "x1": 0.0, "z1": -22.0, "x2": 0.0, "z2": -98.0, "width": 6.4, "surface": "dirt"},
]

const CHECKPOINTS: Array = [
	{"id": 1, "label": "Bazaar Crossing", "hint": "Thread through the village market ahead", "x": 0.0, "z": -16.0, "radius": 9.5, "is_finish": false},
	{"id": 2, "label": "Dirt Bypass", "hint": "Turn right onto the dusty east track", "x": 56.0, "z": -26.0, "radius": 10.5, "is_finish": false},
	{"id": 3, "label": "NH-48 Merge", "hint": "Cut north-east to join the highway", "x": 96.0, "z": -98.0, "radius": 12.0, "is_finish": false},
	{"id": 4, "label": "Escape Gate", "hint": "Full throttle east down the highway!", "x": 168.0, "z": -98.0, "radius": 12.5, "is_finish": true},
]

const POLICE_ROUTE: Array = [
	Vector2(0.0, 112.0),
	Vector2(0.0, 70.0),
	Vector2(0.0, 32.0),
	Vector2(0.0, -18.0),
	Vector2(48.0, -22.0),
	Vector2(86.0, -60.0),
	Vector2(96.0, -98.0),
	Vector2(168.0, -98.0),
]

static func dist_to_segment(px: float, pz: float, x1: float, z1: float, x2: float, z2: float) -> float:
	var dx: float = x2 - x1
	var dz: float = z2 - z1
	var len_sq: float = dx * dx + dz * dz
	if len_sq < 0.000001:
		return Vector2(px - x1, pz - z1).length()
	var t: float = clampf(((px - x1) * dx + (pz - z1) * dz) / len_sq, 0.0, 1.0)
	var cx: float = x1 + t * dx
	var cz: float = z1 + t * dz
	return Vector2(px - cx, pz - cz).length()

static func get_surface_at(x: float, z: float) -> String:
	var best: String = "offroad"
	var priority: int = 0
	for seg in ROAD_SEGMENTS:
		var d: float = dist_to_segment(x, z, seg["x1"], seg["z1"], seg["x2"], seg["z2"])
		if d <= float(seg["width"]) * 0.52:
			var surf: String = seg["surface"]
			var p: int = 3 if surf == "highway" else (2 if surf == "village" else 1)
			if p > priority:
				priority = p
				best = surf
	return best

static func min_dist_to_any_road(x: float, z: float) -> float:
	var min_d: float = INF
	for seg in ROAD_SEGMENTS:
		var d: float = dist_to_segment(x, z, seg["x1"], seg["z1"], seg["x2"], seg["z2"]) - float(seg["width"]) * 0.5
		if d < min_d:
			min_d = d
	return min_d
