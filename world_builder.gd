class_name WorldBuilder
extends Node3D

## Builds the rural India village, bazaar, dirt bypass, and NH-48 highway escape gate.
## Uses MultiMeshInstance3D for neem trees, utility poles, and rolling hills to keep draw
## calls low and sustain 60 FPS on 3GB RAM Android devices under the Compatibility renderer.

var colliders: Array[Dictionary] = []
var beacon_root: Node3D
var beacon_diamond: MeshInstance3D
var beacon_ring: MeshInstance3D
var beacon_col: MeshInstance3D
var _beacon_mat: StandardMaterial3D
var _col_mat: StandardMaterial3D

var _wall_mats: Array[StandardMaterial3D] = []
var _tarp_mats: Array[StandardMaterial3D] = []
var _tin_mat: StandardMaterial3D
var _concrete_mat: StandardMaterial3D
var _wood_mat: StandardMaterial3D
var _dark_metal_mat: StandardMaterial3D
var _unit_box := BoxMesh.new()
var _unit_cyl := CylinderMesh.new()

func build(tex: TextureBundle) -> void:
	_unit_box.size = Vector3.ONE
	_unit_cyl.top_radius = 0.5
	_unit_cyl.bottom_radius = 0.5
	_unit_cyl.height = 1.0
	_unit_cyl.radial_segments = 8

	# Shared materials
	for t in tex.walls:
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.roughness = 0.88
		_wall_mats.append(m)

	for t in tex.tarp_stripes:
		var m := StandardMaterial3D.new()
		m.albedo_texture = t
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.85
		_tarp_mats.append(m)

	_tin_mat = StandardMaterial3D.new()
	_tin_mat.albedo_texture = tex.tin_roof
	_tin_mat.roughness = 0.58
	_tin_mat.metallic = 0.45

	_concrete_mat = StandardMaterial3D.new()
	_concrete_mat.albedo_color = Color("#a69d8e")
	_concrete_mat.roughness = 0.9

	_wood_mat = StandardMaterial3D.new()
	_wood_mat.albedo_color = Color("#6b472a")
	_wood_mat.roughness = 0.95

	_dark_metal_mat = StandardMaterial3D.new()
	_dark_metal_mat.albedo_color = Color("#26292c")
	_dark_metal_mat.roughness = 0.45
	_dark_metal_mat.metallic = 0.72

	_build_sky_and_ground(tex)
	_build_fields()
	_build_roads(tex)
	_build_village_houses()
	_build_signs()
	_build_market_stalls()
	_build_auto_rickshaws(tex)
	_build_hay_bales()
	_build_bunting()
	_build_escape_gate()
	_build_instanced_trees()
	_build_instanced_poles()
	_build_instanced_hills()
	_build_world_bounds()
	_build_beacon()

func _add_collider(cx: float, cz: float, w: float, d: float, kind: String) -> void:
	colliders.append({
		"min_x": cx - w * 0.5,
		"max_x": cx + w * 0.5,
		"min_z": cz - d * 0.5,
		"max_z": cz + d * 0.5,
		"kind": kind,
	})

func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, scale_v: Vector3 = Vector3.ONE, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _build_sky_and_ground(tex: TextureBundle) -> void:
	# Golden-hour sky sphere (zero shader cost)
	var sky_mesh := SphereMesh.new()
	sky_mesh.radius = 360.0
	sky_mesh.height = 720.0
	sky_mesh.radial_segments = 16
	sky_mesh.rings = 10
	var sky_mat := StandardMaterial3D.new()
	sky_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sky_mat.albedo_texture = tex.sky_gradient
	sky_mat.cull_mode = BaseMaterial3D.CULL_FRONT
	sky_mat.disable_fog = true
	sky_mat.no_depth_test = false
	var sky_mi := MeshInstance3D.new()
	sky_mi.mesh = sky_mesh
	sky_mi.material_override = sky_mat
	add_child(sky_mi)

	# Continuous rural ground plane
	var g_mesh := PlaneMesh.new()
	g_mesh.size = Vector2(580.0, 580.0)
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_texture = tex.ground_field
	g_mat.albedo_color = Color("#e6decb")
	g_mat.uv1_scale = Vector3(28.0, 28.0, 1.0)
	g_mat.roughness = 0.96
	_add_mesh(self, g_mesh, g_mat, Vector3.ZERO)

func _build_fields() -> void:
	var colors := [Color("#bca243"), Color("#6f8b3e"), Color("#c9b051"), Color("#5c7a36")]
	var mats: Array[StandardMaterial3D] = []
	for c in colors:
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.98
		mats.append(m)
	var p_mesh := PlaneMesh.new()
	p_mesh.size = Vector2(46.0, 38.0)
	var placements := [
		[-82, 42, 1.3, 0], [-86, -34, 1.4, 1], [48, 56, 1.2, 2], [60, 18, 1.0, 1],
		[130, -40, 1.35, 3], [128, -148, 1.4, 0], [-40, -146, 1.5, 1], [45, -146, 1.3, 2],
		[-125, -40, 1.4, 3], [42, 118, 1.2, 1], [-68, 118, 1.3, 2],
	]
	for p in placements:
		_add_mesh(self, p_mesh, mats[p[3]], Vector3(p[0], 0.015, p[1]), Vector3(p[2], 1.0, p[2] * 0.9))

func _build_roads(tex: TextureBundle) -> void:
	for seg in MapData.ROAD_SEGMENTS:
		var dx: float = seg["x2"] - seg["x1"]
		var dz: float = seg["z2"] - seg["z1"]
		var width: float = seg["width"]
		var length: float = Vector2(dx, dz).length() + width * 0.35
		var mx: float = (seg["x1"] + seg["x2"]) * 0.5
		var mz: float = (seg["z1"] + seg["z2"]) * 0.5
		var angle: float = atan2(dx, dz)
		var surf: String = seg["surface"]

		var p_mesh := PlaneMesh.new()
		p_mesh.size = Vector2(width, length)
		var mat := StandardMaterial3D.new()
		if surf == "highway":
			mat.albedo_texture = tex.highway_asphalt
			mat.roughness = 0.84
			mat.uv1_scale = Vector3(1.0, maxf(1.0, length / 14.0), 1.0)
		elif surf == "village":
			mat.albedo_texture = tex.village_road
			mat.roughness = 0.92
			mat.uv1_scale = Vector3(1.0, maxf(1.0, length / 9.0), 1.0)
		else:
			mat.albedo_texture = tex.dirt_road
			mat.roughness = 0.96
			mat.uv1_scale = Vector3(1.0, maxf(1.0, length / 9.0), 1.0)

		var y_off: float = 0.055 if surf == "highway" else (0.04 if surf == "village" else 0.028)
		_add_mesh(self, p_mesh, mat, Vector3(mx, y_off, mz), Vector3.ONE, Vector3(0.0, angle, 0.0))

func _add_house(x: float, z: float, w: float, d: float, h: float, wall_idx: int, facing_yaw: float, two_story: bool = false, has_tin: bool = false) -> void:
	var hg := Node3D.new()
	hg.position = Vector3(x, 0.0, z)
	hg.rotation.y = facing_yaw
	add_child(hg)

	_add_mesh(hg, _unit_box, _wall_mats[wall_idx % _wall_mats.size()], Vector3(0.0, h * 0.5, 0.0), Vector3(w, h, d))
	_add_mesh(hg, _unit_box, _tin_mat if has_tin else _concrete_mat, Vector3(0.0, h + 0.14, 0.0), Vector3(w + 0.4, 0.28, d + 0.4))

	if has_tin:
		_add_mesh(hg, _unit_box, _tin_mat, Vector3(0.0, h + 0.62, 0.0), Vector3(w + 0.6, 0.16, d * 0.95), Vector3(0.0, 0.0, 0.16))
	else:
		_add_mesh(hg, _unit_box, _concrete_mat, Vector3(0.0, h + 0.55, d * 0.46), Vector3(w + 0.1, 0.6, 0.25))
		if two_story:
			_add_mesh(hg, _unit_box, _wall_mats[(wall_idx + 2) % _wall_mats.size()], Vector3(0.0, h + 1.55, -d * 0.08), Vector3(w * 0.72, 2.8, d * 0.78))
			_add_mesh(hg, _unit_cyl, _dark_metal_mat, Vector3(w * 0.22, h + 3.45, -d * 0.15), Vector3(1.15, 1.15, 1.15))

	var awn_mat: Material = _tin_mat if has_tin else _tarp_mats[wall_idx % _tarp_mats.size()]
	_add_mesh(hg, _unit_box, awn_mat, Vector3(0.0, 2.65, d * 0.5 + 0.62), Vector3(w * 0.86, 0.1, 1.35), Vector3(0.24, 0.0, 0.0))

	var rotated: bool = absf(sin(facing_yaw)) > 0.7
	_add_collider(x, z, d if rotated else w, w if rotated else d, "building")

func _build_village_houses() -> void:
	_add_house(-8.4, 118, 7.6, 9.2, 4.1, 0, PI / 2, false, false)
	_add_house(8.8, 116, 7.4, 10.0, 4.5, 1, -PI / 2, true, false)
	_add_house(-8.8, 102, 7.8, 8.8, 3.8, 2, PI / 2, false, true)
	_add_house(8.4, 99, 7.2, 9.0, 4.2, 3, -PI / 2, false, false)
	_add_house(-8.6, 86, 7.6, 8.4, 4.6, 4, PI / 2, true, false)
	_add_house(8.6, 84, 7.8, 8.6, 3.9, 0, -PI / 2, false, true)
	_add_house(8.9, 66, 7.2, 9.4, 4.3, 1, -PI / 2, false, false)
	_add_house(-8.7, 58, 7.4, 8.6, 4.0, 3, PI / 2, false, true)
	_add_house(8.6, 51, 7.8, 9.0, 4.7, 2, -PI / 2, true, false)
	_add_house(-8.9, 44, 7.6, 8.4, 3.9, 4, PI / 2, false, false)
	_add_house(-11.2, 26, 8.2, 10.5, 4.8, 1, PI / 2, true, false)
	_add_house(11.4, 24, 8.0, 10.0, 4.4, 0, -PI / 2, false, false)
	_add_house(-11.8, -6, 8.6, 11.2, 4.6, 2, PI / 2, false, false)
	_add_house(11.5, -2, 8.2, 9.8, 4.3, 3, -PI / 2, true, false)
	_add_house(24, -12.5, 7.8, 6.8, 3.8, 4, PI, false, true)
	_add_house(38, -32.2, 8.0, 7.0, 4.2, 1, 0.0, false, false)
	_add_house(78, -112, 12.0, 8.5, 4.2, 3, 0.0, false, true)
	_add_house(126, -114, 10.5, 7.8, 4.0, 0, 0.0, false, false)
	_add_house(-22, 104, 7.5, 7.5, 4.4, 1, 0.0, false, false)
	_add_house(-23, 88, 7.0, 8.0, 3.7, 4, 0.0, false, true)
	_add_house(22, 96, 8.0, 8.2, 4.2, 2, PI, true, false)
	_add_house(24, 76, 7.4, 7.6, 3.9, 3, PI, false, true)

func _add_sign_board(title: String, sub: String, bg: Color, border: Color, pos: Vector3, ry: float, w: float, h: float) -> void:
	var board := Node3D.new()
	board.position = pos
	board.rotation.y = ry
	add_child(board)

	var frame_mat := StandardMaterial3D.new()
	frame_mat.albedo_color = border
	frame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_mesh(board, _unit_box, frame_mat, Vector3.ZERO, Vector3(w, h, 0.12))

	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = bg
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_add_mesh(board, _unit_box, bg_mat, Vector3(0.0, 0.0, 0.07), Vector3(w - 0.18, h - 0.18, 0.03))

	var lbl := Label3D.new()
	lbl.text = "%s\n%s" % [title, sub]
	lbl.font_size = 42
	lbl.pixel_size = 0.009
	lbl.modulate = Color.WHITE
	lbl.position = Vector3(0.0, 0.0, 0.1)
	lbl.outline_size = 0
	board.add_child(lbl)

func _build_signs() -> void:
	_add_sign_board("CHAI STALL", "FRESH TEA · SNACKS", Color("#7c2d12"), Color("#facc15"), Vector3(4.25, 3.35, 99.0), -PI / 2, 3.4, 1.25)
	_add_sign_board("GRAMIN STORE", "BAZAAR ROAD", Color("#14532d"), Color("#fbbf24"), Vector3(-6.5, 3.55, 26.0), PI / 2, 4.2, 1.45)
	_add_sign_board("NH-48 HIGHWAY →", "ESCAPE ROUTE · 120M", Color("#0d6a3d"), Color("#f8fafc"), Vector3(62.0, 4.2, -31.5), -PI / 4, 5.2, 1.85)
	_add_sign_board("NH-48", "GATE 0.1 KM", Color("#eab308"), Color("#18181b"), Vector3(106.0, 2.1, -90.0), -PI / 2, 2.4, 1.15)

func _add_stall(x: float, z: float, ry: float, tarp_idx: int) -> void:
	var st := Node3D.new()
	st.position = Vector3(x, 0.0, z)
	st.rotation.y = ry
	add_child(st)
	for px in [-1.4, 1.4]:
		for pz in [-0.9, 0.9]:
			_add_mesh(st, _unit_cyl, _wood_mat, Vector3(px, 1.275, pz), Vector3(0.11, 2.55, 0.11))
	_add_mesh(st, _unit_box, _tarp_mats[tarp_idx % _tarp_mats.size()], Vector3(0.0, 2.55, 0.0), Vector3(3.2, 0.08, 2.35), Vector3(0.14, 0.0, 0.0))
	_add_mesh(st, _unit_box, _wood_mat, Vector3(0.0, 0.425, 0.25), Vector3(2.8, 0.85, 1.0))

	var crate_cols := [Color("#d95f24"), Color("#4b9928"), Color("#dfbe32")]
	for i in range(3):
		var cm := StandardMaterial3D.new()
		cm.albedo_color = crate_cols[(tarp_idx + i) % 3]
		cm.roughness = 0.9
		_add_mesh(st, _unit_box, cm, Vector3(-0.82 + i * 0.82, 1.02, 0.24), Vector3(0.68, 0.34, 0.56))

	var rot: bool = absf(sin(ry)) > 0.7
	_add_collider(x, z, 1.8 if rot else 2.9, 2.9 if rot else 1.8, "stall")

func _build_market_stalls() -> void:
	_add_stall(-4.9, 32, PI / 2, 0)
	_add_stall(5.1, 30, -PI / 2, 1)
	_add_stall(-5.2, 18, PI / 2, 2)
	_add_stall(5.0, 14, -PI / 2, 3)
	_add_stall(5.1, 0, -PI / 2, 0)
	_add_stall(-5.2, -14, PI / 2, 1)

func _add_rickshaw(x: float, z: float, ry: float, tex: TextureBundle) -> void:
	var auto := Node3D.new()
	auto.position = Vector3(x, 0.0, z)
	auto.rotation.y = ry
	add_child(auto)

	var m_green := StandardMaterial3D.new()
	m_green.albedo_color = Color("#166534")
	m_green.roughness = 0.45
	var m_yellow := StandardMaterial3D.new()
	m_yellow.albedo_color = Color("#eab308")
	m_yellow.roughness = 0.4
	var m_roof := StandardMaterial3D.new()
	m_roof.albedo_color = Color("#1f2421")
	m_roof.roughness = 0.85

	_add_mesh(auto, _unit_box, m_green, Vector3(0.0, 0.62, 0.0), Vector3(1.38, 0.78, 2.45))
	_add_mesh(auto, _unit_box, m_yellow, Vector3(0.0, 1.24, -0.3), Vector3(1.32, 0.56, 1.55))
	_add_mesh(auto, _unit_box, m_roof, Vector3(0.0, 1.62, -0.05), Vector3(1.4, 0.18, 2.35))

	for wp in [Vector3(0.0, 0.23, 1.05), Vector3(-0.64, 0.23, -0.82), Vector3(0.64, 0.23, -0.82)]:
		_add_mesh(auto, _unit_cyl, _dark_metal_mat, wp, Vector3(0.46, 0.18, 0.46), Vector3(0.0, 0.0, PI / 2))

	var sm := StandardMaterial3D.new()
	sm.albedo_texture = tex.contact_shadow
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sp := PlaneMesh.new()
	sp.size = Vector2(2.1, 3.1)
	_add_mesh(auto, sp, sm, Vector3(0.0, 0.06, 0.0))

	var rot: bool = absf(sin(ry)) > 0.7
	_add_collider(x, z, 2.4 if rot else 1.45, 1.45 if rot else 2.4, "rickshaw")

func _build_auto_rickshaws(tex: TextureBundle) -> void:
	_add_rickshaw(-2.9, 54, 0.08, tex)
	_add_rickshaw(3.6, -4, -0.25, tex)
	_add_rickshaw(66, -104, PI / 2 + 0.12, tex)

func _build_hay_bales() -> void:
	var hm := StandardMaterial3D.new()
	hm.albedo_color = Color("#c29e4a")
	hm.roughness = 0.96
	for h in [Vector2(2.6, 80.0), Vector2(-3.1, 16.0), Vector2(28.0, -24.4), Vector2(45.0, -19.8)]:
		_add_mesh(self, _unit_cyl, hm, Vector3(h.x, 0.475, h.y), Vector3(1.25, 0.95, 1.25))
		_add_collider(h.x, h.y, 1.15, 1.15, "prop")

func _build_bunting() -> void:
	var cols := [Color("#e85d04"), Color("#fbbf24"), Color("#16a34a"), Color("#2563eb"), Color("#dc2626")]
	var flag_mesh := CylinderMesh.new()
	flag_mesh.top_radius = 0.28
	flag_mesh.bottom_radius = 0.0
	flag_mesh.height = 0.56
	flag_mesh.radial_segments = 3
	for bz in [34, 20, 6, -8]:
		_add_mesh(self, _unit_box, _dark_metal_mat, Vector3(0.0, 4.9, float(bz)), Vector3(11.4, 0.04, 0.04))
		for i in range(-4, 5):
			var fm := StandardMaterial3D.new()
			fm.albedo_color = cols[(i + 5 + absi(bz)) % cols.size()]
			fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_add_mesh(self, flag_mesh, fm, Vector3(i * 1.1, 4.62, float(bz)))

func _build_escape_gate() -> void:
	var gate := Node3D.new()
	gate.position = Vector3(168.0, 0.0, -98.0)
	gate.rotation.y = PI / 2
	add_child(gate)

	var pylon_mat := StandardMaterial3D.new()
	pylon_mat.albedo_color = Color("#e5e7eb")
	pylon_mat.roughness = 0.65
	var banner_mat := StandardMaterial3D.new()
	banner_mat.albedo_color = Color("#15803d")
	banner_mat.roughness = 0.55

	_add_mesh(gate, _unit_box, pylon_mat, Vector3(-8.6, 4.1, 0.0), Vector3(1.2, 8.2, 1.2))
	_add_mesh(gate, _unit_box, pylon_mat, Vector3(8.6, 4.1, 0.0), Vector3(1.2, 8.2, 1.2))
	_add_mesh(gate, _unit_box, banner_mat, Vector3(0.0, 7.6, 0.0), Vector3(18.6, 2.2, 0.9))

	for side_z in [-0.52, 0.52]:
		var lbl := Label3D.new()
		lbl.text = "NH-48 ESCAPE GATE"
		lbl.font_size = 76
		lbl.pixel_size = 0.02
		lbl.modulate = Color.WHITE
		lbl.position = Vector3(0.0, 7.6, side_z)
		if side_z < 0.0:
			lbl.rotation.y = PI
		gate.add_child(lbl)

	var strip_m := StandardMaterial3D.new()
	strip_m.albedo_color = Color(0.98, 0.8, 0.08, 0.72)
	strip_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	strip_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sp := PlaneMesh.new()
	sp.size = Vector2(15.2, 2.8)
	_add_mesh(gate, sp, strip_m, Vector3(0.0, 0.09, 0.0))

func _build_instanced_trees() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42071
	var spots: Array[Dictionary] = []
	for i in range(210):
		var tx: float = (rng.randf() - 0.5) * 370.0
		var tz: float = (rng.randf() - 0.5) * 340.0
		if MapData.min_dist_to_any_road(tx, tz) < 6.8:
			continue
		if absf(tx) < 17.0 and tz > -25.0 and tz < 130.0:
			continue
		spots.append({"x": tx, "z": tz, "s": 0.8 + rng.randf() * 0.65})

	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.24
	trunk_mesh.bottom_radius = 0.38
	trunk_mesh.height = 3.8
	trunk_mesh.radial_segments = 6
	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color("#5c422c")
	trunk_mat.roughness = 0.96

	var canopy_mesh := SphereMesh.new()
	canopy_mesh.radius = 2.55
	canopy_mesh.height = 3.8
	canopy_mesh.radial_segments = 7
	canopy_mesh.rings = 4
	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.vertex_color_use_as_albedo = true
	canopy_mat.roughness = 0.95

	var mm_trunks := MultiMesh.new()
	mm_trunks.transform_format = MultiMesh.TRANSFORM_3D
	mm_trunks.mesh = trunk_mesh
	mm_trunks.instance_count = spots.size()

	var mm_canopies := MultiMesh.new()
	mm_canopies.transform_format = MultiMesh.TRANSFORM_3D
	mm_canopies.use_colors = true
	mm_canopies.mesh = canopy_mesh
	mm_canopies.instance_count = spots.size()

	var palette := [Color("#3d6e2e"), Color("#4b7d35"), Color("#355e28"), Color("#578439"), Color("#456b2e")]
	for i in range(spots.size()):
		var tp: Dictionary = spots[i]
		var s: float = tp["s"]
		var t_xf := Transform3D(Basis.IDENTITY.rotated(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(tp["x"], 1.9 * s, tp["z"]))
		mm_trunks.set_instance_transform(i, t_xf)

		var c_xf := Transform3D(
			Basis.IDENTITY.scaled(Vector3(s * (0.95 + rng.randf() * 0.25), s * (0.78 + rng.randf() * 0.2), s * (0.95 + rng.randf() * 0.25))),
			Vector3(tp["x"], 4.4 * s, tp["z"])
		)
		mm_canopies.set_instance_transform(i, c_xf)
		mm_canopies.set_instance_color(i, palette[i % palette.size()])

	var t_inst := MultiMeshInstance3D.new()
	t_inst.multimesh = mm_trunks
	t_inst.material_override = trunk_mat
	add_child(t_inst)

	var c_inst := MultiMeshInstance3D.new()
	c_inst.multimesh = mm_canopies
	c_inst.material_override = canopy_mat
	add_child(c_inst)

func _build_instanced_poles() -> void:
	var spots := [
		Vector2(-4.6, 124), Vector2(-4.6, 94), Vector2(-4.6, 64), Vector2(-4.6, 36), Vector2(-5.8, 4),
		Vector2(16, -27), Vector2(38, -27), Vector2(60, -34), Vector2(80, -56),
		Vector2(-40, -106), Vector2(10, -106), Vector2(56, -106), Vector2(116, -106), Vector2(148, -106),
	]
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.11
	mesh.bottom_radius = 0.14
	mesh.height = 7.2
	mesh.radial_segments = 5
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#6b6a64")
	mat.roughness = 0.9

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = spots.size()
	for i in range(spots.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(spots[i].x, 3.6, spots[i].y)))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = mat
	add_child(inst)

func _build_instanced_hills() -> void:
	var hill_mesh := CylinderMesh.new()
	hill_mesh.top_radius = 0.5
	hill_mesh.bottom_radius = 42.0
	hill_mesh.height = 18.0
	hill_mesh.radial_segments = 7
	var hill_mat := StandardMaterial3D.new()
	hill_mat.albedo_color = Color("#998b63")
	hill_mat.roughness = 1.0

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = hill_mesh
	var count: int = 14
	mm.instance_count = count
	for i in range(count):
		var a: float = (float(i) / float(count)) * TAU
		var dist: float = 228.0 + float(i % 3) * 18.0
		var b := Basis.IDENTITY.rotated(Vector3.UP, a).scaled(Vector3(1.2 + float(i % 2) * 0.6, 0.9 + float(i % 3) * 0.4, 1.0))
		mm.set_instance_transform(i, Transform3D(b, Vector3(cos(a) * dist, 7.0, sin(a) * dist)))
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = mm
	inst.material_override = hill_mat
	add_child(inst)

func _build_world_bounds() -> void:
	var b: float = MapData.WORLD_HALF_SIZE - 4.0
	colliders.append({"min_x": -b - 5.0, "max_x": -b, "min_z": -b, "max_z": b, "kind": "boundary"})
	colliders.append({"min_x": b, "max_x": b + 5.0, "min_z": -b, "max_z": b, "kind": "boundary"})
	colliders.append({"min_x": -b, "max_x": b, "min_z": -b - 5.0, "max_z": -b, "kind": "boundary"})
	colliders.append({"min_x": -b, "max_x": b, "min_z": b, "max_z": b + 5.0, "kind": "boundary"})

func _build_beacon() -> void:
	beacon_root = Node3D.new()
	add_child(beacon_root)

	_beacon_mat = StandardMaterial3D.new()
	_beacon_mat.albedo_color = Color("#84ff2a")
	_beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var d_mesh := SphereMesh.new()
	d_mesh.radius = 1.15
	d_mesh.height = 2.3
	d_mesh.radial_segments = 4
	d_mesh.rings = 2
	beacon_diamond = _add_mesh(beacon_root, d_mesh, _beacon_mat, Vector3(0.0, 4.6, 0.0))

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 2.6
	ring_mesh.outer_radius = 3.5
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 6
	var r_mat := StandardMaterial3D.new()
	r_mat.albedo_color = Color(0.98, 0.8, 0.08, 0.85)
	r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_ring = _add_mesh(beacon_root, ring_mesh, r_mat, Vector3(0.0, 0.14, 0.0), Vector3(1.0, 0.08, 1.0))

	var col_mesh := CylinderMesh.new()
	col_mesh.top_radius = 0.42
	col_mesh.bottom_radius = 0.95
	col_mesh.height = 18.0
	col_mesh.radial_segments = 8
	_col_mat = StandardMaterial3D.new()
	_col_mat.albedo_color = Color(0.49, 1.0, 0.22, 0.14)
	_col_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_col_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_col_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beacon_col = _add_mesh(beacon_root, col_mesh, _col_mat, Vector3(0.0, 9.0, 0.0))

func update_beacon(checkpoint_index: int, elapsed: float) -> void:
	var idx: int = mini(checkpoint_index, MapData.CHECKPOINTS.size() - 1)
	var cp: Dictionary = MapData.CHECKPOINTS[idx]
	beacon_root.position = Vector3(cp["x"], 0.0, cp["z"])
	beacon_diamond.rotation.y = elapsed * 2.2
	beacon_diamond.position.y = 4.6 + sin(elapsed * 3.1) * 0.45
	var pulse: float = 1.0 + sin(elapsed * 3.6) * 0.1
	beacon_ring.scale = Vector3(pulse, 0.08, pulse)
	var tint := Color("#facc15") if cp["is_finish"] else Color("#7cff38")
	_beacon_mat.albedo_color = tint
	_col_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.14)
