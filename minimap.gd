class_name MinimapControl
extends Control

## Compact village road radar rendering roads, checkpoint dot, flashing police jeep,
## and player heading triangle. Zero allocations per frame.

var player_x: float = 0.0
var player_z: float = 108.0
var player_yaw: float = 0.0
var police_x: float = 0.0
var police_z: float = 132.0
var checkpoint_index: int = 0
var siren_side: String = "red"

func _ready() -> void:
	custom_minimum_size = Vector2(118, 100)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func update_data(px: float, pz: float, pyaw: float, cx: float, cz: float, cp_idx: int, s_side: String) -> void:
	player_x = px
	player_z = pz
	player_yaw = pyaw
	police_x = cx
	police_z = cz
	checkpoint_index = cp_idx
	siren_side = s_side
	queue_redraw()

func _map_pt(wx: float, wz: float) -> Vector2:
	var w: float = size.x
	var h: float = size.y
	return Vector2(((wx + 120.0) / 315.0) * (w - 14.0) + 7.0, ((wz + 125.0) / 285.0) * (h - 14.0) + 7.0)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.09, 0.075, 0.85), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.16), false, 1.5)

	# Roads
	for seg in MapData.ROAD_SEGMENTS:
		var p1 := _map_pt(seg["x1"], seg["z1"])
		var p2 := _map_pt(seg["x2"], seg["z2"])
		var surf: String = seg["surface"]
		var lw: float = 5.0 if surf == "highway" else (3.5 if surf == "village" else 2.5)
		var col := Color("#9ca3af") if surf == "highway" else (Color("#d4c3a3") if surf == "village" else Color("#b48755"))
		draw_line(p1, p2, col, lw, true)

	# Active checkpoint
	var idx: int = mini(checkpoint_index, MapData.CHECKPOINTS.size() - 1)
	var cp: Dictionary = MapData.CHECKPOINTS[idx]
	var cpt := _map_pt(cp["x"], cp["z"])
	draw_circle(cpt, 4.8, Color("#facc15") if cp["is_finish"] else Color("#65e628"))

	# Police dot (flashes red/blue)
	var cop_pt := _map_pt(police_x, police_z)
	draw_circle(cop_pt, 4.0, Color("#ef4444") if siren_side == "red" else Color("#3b82f6"))

	# Player heading arrow
	var pp := _map_pt(player_x, player_z)
	var fwd := Vector2(-sin(player_yaw), -cos(player_yaw))
	var right := Vector2(cos(player_yaw), -sin(player_yaw))
	var pts := PackedVector2Array([
		pp + fwd * 7.0,
		pp - fwd * 4.5 + right * 4.8,
		pp - fwd * 2.0,
		pp - fwd * 4.5 - right * 4.8,
	])
	draw_colored_polygon(pts, Color("#5ee626"))
