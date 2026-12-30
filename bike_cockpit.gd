class_name BikeCockpit
extends Node3D

## First-person green & black motocross dirt bike cockpit attached to Camera3D.
## Features turning triple-clamp handlebars, gold inverted forks, KX-250 pad,
## lime-green handguards, protruding front fender, working amber blinkers,
## live SubViewport LCD speedometer/tachometer/gear cluster, and lever animations.

var steer_pivot: Node3D
var brake_lever: MeshInstance3D
var clutch_lever: MeshInstance3D
var left_blinker_mat: StandardMaterial3D
var right_blinker_mat: StandardMaterial3D
var start_btn_mat: StandardMaterial3D

var _lcd_viewport: SubViewport
var _lcd_speed: Label
var _lcd_gear: Label
var _lcd_left_ind: ColorRect
var _lcd_right_ind: ColorRect
var _lcd_rpm_bars: Array[ColorRect] = []
var _last_lcd_key: String = ""

func build() -> void:
	var m_lime := StandardMaterial3D.new()
	m_lime.albedo_color = Color("#45c422")
	m_lime.roughness = 0.24
	m_lime.metallic = 0.08
	m_lime.clearcoat_enabled = true
	m_lime.clearcoat = 0.85

	var m_black := StandardMaterial3D.new()
	m_black.albedo_color = Color("#16191a")
	m_black.roughness = 0.72

	var m_grip := StandardMaterial3D.new()
	m_grip.albedo_color = Color("#1d1f20")
	m_grip.roughness = 0.92

	var m_bar := StandardMaterial3D.new()
	m_bar.albedo_color = Color("#202427")
	m_bar.roughness = 0.34
	m_bar.metallic = 0.82

	var m_silver := StandardMaterial3D.new()
	m_silver.albedo_color = Color("#c2c7cc")
	m_silver.roughness = 0.22
	m_silver.metallic = 0.92

	var m_gold := StandardMaterial3D.new()
	m_gold.albedo_color = Color("#d4a63a")
	m_gold.roughness = 0.25
	m_gold.metallic = 0.9

	var m_mirror := StandardMaterial3D.new()
	m_mirror.albedo_color = Color("#7b9bb8")
	m_mirror.roughness = 0.08
	m_mirror.metallic = 0.95

	start_btn_mat = StandardMaterial3D.new()
	start_btn_mat.albedo_color = Color("#cc2222")
	start_btn_mat.emission_enabled = true
	start_btn_mat.emission = Color("#550000")
	start_btn_mat.emission_energy_multiplier = 0.8

	left_blinker_mat = StandardMaterial3D.new()
	left_blinker_mat.albedo_color = Color("#4a3814")
	left_blinker_mat.emission_enabled = true
	left_blinker_mat.emission = Color("#ffa500")
	left_blinker_mat.emission_energy_multiplier = 0.0

	right_blinker_mat = StandardMaterial3D.new()
	right_blinker_mat.albedo_color = Color("#4a3814")
	right_blinker_mat.emission_enabled = true
	right_blinker_mat.emission = Color("#ffa500")
	right_blinker_mat.emission_energy_multiplier = 0.0

	# Fuel tank crest & shrouds at bottom edge of view
	_box(self, Vector3(0.32, 0.16, 0.42), m_black, Vector3(0.0, -0.56, -0.68), Vector3(0.22, 0.0, 0.0))
	_box(self, Vector3(0.11, 0.16, 0.38), m_lime, Vector3(-0.2, -0.54, -0.74), Vector3(0.24, 0.18, 0.25))
	_box(self, Vector3(0.11, 0.16, 0.38), m_lime, Vector3(0.2, -0.54, -0.74), Vector3(0.24, -0.18, -0.25))

	# Steering triple-clamp pivot
	steer_pivot = Node3D.new()
	steer_pivot.position = Vector3(0.0, -0.37, -0.82)
	add_child(steer_pivot)

	# Triple clamp & gold inverted fork caps/legs
	_box(steer_pivot, Vector3(0.36, 0.045, 0.11), m_bar, Vector3(0.0, -0.02, 0.0))
	_cyl(steer_pivot, 0.032, 0.055, m_gold, Vector3(-0.15, 0.005, 0.0))
	_cyl(steer_pivot, 0.032, 0.055, m_gold, Vector3(0.15, 0.005, 0.0))
	_cyl(steer_pivot, 0.027, 0.34, m_bar, Vector3(-0.15, -0.15, -0.05), Vector3(0.35, 0.0, 0.0))
	_cyl(steer_pivot, 0.027, 0.34, m_bar, Vector3(0.15, -0.15, -0.05), Vector3(0.35, 0.0, 0.0))

	# Risers
	_cyl(steer_pivot, 0.019, 0.085, m_silver, Vector3(-0.065, 0.035, 0.02))
	_cyl(steer_pivot, 0.019, 0.085, m_silver, Vector3(0.065, 0.035, 0.02))

	# Handlebar segments
	_cyl(steer_pivot, 0.017, 0.24, m_bar, Vector3(0.0, 0.065, 0.02), Vector3(0.0, 0.0, PI / 2))
	_cyl(steer_pivot, 0.017, 0.22, m_bar, Vector3(-0.18, 0.088, 0.03), Vector3(0.0, -0.2, 1.32))
	_cyl(steer_pivot, 0.017, 0.22, m_bar, Vector3(0.18, 0.088, 0.03), Vector3(0.0, 0.2, -1.32))
	_cyl(steer_pivot, 0.017, 0.22, m_bar, Vector3(-0.36, 0.1, 0.06), Vector3(0.0, -0.26, PI / 2))
	_cyl(steer_pivot, 0.017, 0.22, m_bar, Vector3(0.36, 0.1, 0.06), Vector3(0.0, 0.26, PI / 2))

	# Crossbar foam pad with KX-250 branding
	_cyl(steer_pivot, 0.032, 0.25, m_black, Vector3(0.0, 0.11, 0.025), Vector3(0.0, 0.0, PI / 2))
	_box(steer_pivot, Vector3(0.24, 0.012, 0.048), m_lime, Vector3(0.0, 0.141, 0.028))
	var pad_lbl := Label3D.new()
	pad_lbl.text = "KX-250"
	pad_lbl.font_size = 32
	pad_lbl.pixel_size = 0.0012
	pad_lbl.modulate = Color("#f4f8f2")
	pad_lbl.position = Vector3(0.0, 0.115, 0.059)
	steer_pivot.add_child(pad_lbl)

	# Grips & lime flange rings
	_cyl(steer_pivot, 0.024, 0.145, m_grip, Vector3(-0.4, 0.099, 0.072), Vector3(0.0, -0.26, PI / 2))
	_cyl(steer_pivot, 0.024, 0.145, m_grip, Vector3(0.4, 0.099, 0.072), Vector3(0.0, 0.26, PI / 2))
	_cyl(steer_pivot, 0.032, 0.014, m_lime, Vector3(-0.328, 0.103, 0.052), Vector3(0.0, -0.26, PI / 2))
	_cyl(steer_pivot, 0.032, 0.014, m_lime, Vector3(0.328, 0.103, 0.052), Vector3(0.0, 0.26, PI / 2))

	# Switchpods + Start/Horn buttons
	_box(steer_pivot, Vector3(0.058, 0.068, 0.062), m_black, Vector3(-0.295, 0.11, 0.044))
	_box(steer_pivot, Vector3(0.058, 0.068, 0.062), m_black, Vector3(0.295, 0.11, 0.044))
	_box(steer_pivot, Vector3(0.022, 0.024, 0.018), start_btn_mat, Vector3(0.295, 0.125, 0.076))
	var m_horn_btn := StandardMaterial3D.new()
	m_horn_btn.albedo_color = Color("#eab308")
	_box(steer_pivot, Vector3(0.024, 0.018, 0.016), m_horn_btn, Vector3(-0.295, 0.092, 0.075))

	# Clutch & front brake levers
	clutch_lever = _box(steer_pivot, Vector3(0.145, 0.014, 0.018), m_silver, Vector3(-0.37, 0.095, 0.008), Vector3(0.0, -0.34, 0.0))
	brake_lever = _box(steer_pivot, Vector3(0.145, 0.014, 0.018), m_silver, Vector3(0.37, 0.095, 0.008), Vector3(0.0, 0.34, 0.0))

	# Handguards
	_box(steer_pivot, Vector3(0.18, 0.078, 0.042), m_lime, Vector3(-0.4, 0.105, -0.028), Vector3(0.0, -0.32, 0.0))
	_box(steer_pivot, Vector3(0.18, 0.078, 0.042), m_lime, Vector3(0.4, 0.105, -0.028), Vector3(0.0, 0.32, 0.0))
	_box(steer_pivot, Vector3(0.12, 0.022, 0.046), m_black, Vector3(-0.4, 0.118, -0.029), Vector3(0.0, -0.32, 0.0))
	_box(steer_pivot, Vector3(0.12, 0.022, 0.046), m_black, Vector3(0.4, 0.118, -0.029), Vector3(0.0, 0.32, 0.0))

	# Side mirrors
	for side in [-1.0, 1.0]:
		_cyl(steer_pivot, 0.006, 0.16, m_bar, Vector3(side * 0.28, 0.19, 0.02), Vector3(0.0, 0.0, side * -0.45))
		_box(steer_pivot, Vector3(0.11, 0.068, 0.022), m_black, Vector3(side * 0.34, 0.255, 0.02), Vector3(0.0, side * -0.22, 0.0))
		_box(steer_pivot, Vector3(0.092, 0.052, 0.004), m_mirror, Vector3(side * 0.34, 0.255, 0.032), Vector3(0.0, side * -0.22, 0.0))

	# Headlight cowl & protruding lime-green front fender
	_box(steer_pivot, Vector3(0.24, 0.16, 0.09), m_black, Vector3(0.0, 0.05, -0.14), Vector3(-0.22, 0.0, 0.0))
	_box(steer_pivot, Vector3(0.165, 0.026, 0.44), m_lime, Vector3(0.0, -0.09, -0.34), Vector3(0.2, 0.0, 0.0))
	_box(steer_pivot, Vector3(0.055, 0.028, 0.38), m_black, Vector3(0.0, -0.088, -0.35), Vector3(0.2, 0.0, 0.0))

	# Left & Right amber blinker stalks
	_box(steer_pivot, Vector3(0.075, 0.02, 0.024), m_black, Vector3(-0.18, 0.06, -0.11))
	_box(steer_pivot, Vector3(0.048, 0.032, 0.028), left_blinker_mat, Vector3(-0.225, 0.06, -0.102))
	_box(steer_pivot, Vector3(0.075, 0.02, 0.024), m_black, Vector3(0.18, 0.06, -0.11))
	_box(steer_pivot, Vector3(0.048, 0.032, 0.028), right_blinker_mat, Vector3(0.225, 0.06, -0.102))

	# Digital LCD cluster backed by a tiny 256x128 SubViewport (cheap even on 3GB RAM)
	_box(steer_pivot, Vector3(0.185, 0.1, 0.042), m_black, Vector3(0.0, 0.075, -0.075), Vector3(-0.45, 0.0, 0.0))
	_build_lcd_viewport()
	var lcd_mat := StandardMaterial3D.new()
	lcd_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lcd_mat.albedo_texture = _lcd_viewport.get_texture()
	var lcd_plane := PlaneMesh.new()
	lcd_plane.size = Vector2(0.162, 0.08)
	var lcd_mi := MeshInstance3D.new()
	lcd_mi.mesh = lcd_plane
	lcd_mi.material_override = lcd_mat
	lcd_mi.position = Vector3(0.0, 0.077, -0.052)
	lcd_mi.rotation = Vector3(PI * 0.5 - 0.45, 0.0, 0.0)
	steer_pivot.add_child(lcd_mi)

	update_lcd(0.0, 0.0, 0, false, "off", false)

func _build_lcd_viewport() -> void:
	_lcd_viewport = SubViewport.new()
	_lcd_viewport.size = Vector2i(256, 128)
	_lcd_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_lcd_viewport.transparent_bg = false
	add_child(_lcd_viewport)

	var bg := ColorRect.new()
	bg.color = Color("#0c1810")
	bg.size = Vector2(256, 128)
	_lcd_viewport.add_child(bg)

	for i in range(14):
		var bar := ColorRect.new()
		bar.position = Vector2(14 + i * 16.5, 14)
		bar.size = Vector2(13, 18)
		bar.color = Color("#18241b")
		_lcd_viewport.add_child(bar)
		_lcd_rpm_bars.append(bar)

	_lcd_left_ind = ColorRect.new()
	_lcd_left_ind.position = Vector2(18, 60)
	_lcd_left_ind.size = Vector2(22, 22)
	_lcd_left_ind.color = Color("#1b261d")
	_lcd_viewport.add_child(_lcd_left_ind)

	_lcd_right_ind = ColorRect.new()
	_lcd_right_ind.position = Vector2(216, 60)
	_lcd_right_ind.size = Vector2(22, 22)
	_lcd_right_ind.color = Color("#1b261d")
	_lcd_viewport.add_child(_lcd_right_ind)

	_lcd_speed = Label.new()
	_lcd_speed.text = "00"
	_lcd_speed.position = Vector2(60, 42)
	_lcd_speed.size = Vector2(96, 64)
	_lcd_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lcd_speed.add_theme_font_size_override("font_size", 46)
	_lcd_speed.add_theme_color_override("font_color", Color("#58635b"))
	_lcd_viewport.add_child(_lcd_speed)

	_lcd_gear = Label.new()
	_lcd_gear.text = "-"
	_lcd_gear.position = Vector2(158, 52)
	_lcd_gear.size = Vector2(44, 48)
	_lcd_gear.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lcd_gear.add_theme_font_size_override("font_size", 30)
	_lcd_gear.add_theme_color_override("font_color", Color("#454b47"))
	_lcd_viewport.add_child(_lcd_gear)

	var kmh := Label.new()
	kmh.text = "KM/H"
	kmh.position = Vector2(68, 98)
	kmh.size = Vector2(88, 22)
	kmh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kmh.add_theme_font_size_override("font_size", 14)
	kmh.add_theme_color_override("font_color", Color("#7dd87d"))
	_lcd_viewport.add_child(kmh)

func update_lcd(speed_kmh: float, rpm_ratio: float, gear: int, engine_on: bool, indicator: String, blink_on: bool) -> void:
	var spd: int = roundi(speed_kmh)
	var rpm_bar: int = roundi(rpm_ratio * 14.0)
	var key: String = "%d|%d|%d|%d|%s|%d" % [spd, rpm_bar, gear, 1 if engine_on else 0, indicator, 1 if blink_on else 0]
	if key == _last_lcd_key:
		return
	_last_lcd_key = key

	left_blinker_mat.emission_energy_multiplier = 2.6 if (indicator == "left" and blink_on) else 0.0
	right_blinker_mat.emission_energy_multiplier = 2.6 if (indicator == "right" and blink_on) else 0.0
	start_btn_mat.albedo_color = Color("#22c55e") if engine_on else Color("#cc2222")
	start_btn_mat.emission = Color("#0a5522") if engine_on else Color("#550000")

	for i in range(14):
		if engine_on and i < rpm_bar:
			_lcd_rpm_bars[i].color = Color("#ef4444") if i >= 11 else (Color("#eab308") if i >= 8 else Color("#4ade80"))
		else:
			_lcd_rpm_bars[i].color = Color("#18241b")

	_lcd_left_ind.color = Color("#fbbf24") if (indicator == "left" and blink_on) else Color("#1b261d")
	_lcd_right_ind.color = Color("#fbbf24") if (indicator == "right" and blink_on) else Color("#1b261d")
	_lcd_speed.text = "%02d" % spd
	_lcd_speed.add_theme_color_override("font_color", Color("#e8fce8") if engine_on else Color("#58635b"))
	_lcd_gear.text = ("N" if gear == 0 else str(gear)) if engine_on else "-"
	_lcd_gear.add_theme_color_override("font_color", Color("#facc15") if engine_on else Color("#454b47"))

func update_kinematics(steer_angle: float, throttle_active: bool, brake_active: bool, engine_on: bool, vibration: float, elapsed: float) -> void:
	steer_pivot.rotation.y = steer_angle * 0.48
	brake_lever.rotation.y = 0.34 + (-0.22 if brake_active else 0.0)
	clutch_lever.rotation.y = -0.34 + (0.04 if throttle_active else 0.0)
	var vib_amt: float = (0.002 + vibration * 0.006) if engine_on else vibration * 0.005
	position.y = sin(elapsed * 42.0) * vib_amt + (-0.012 if brake_active else 0.0)
	position.x = cos(elapsed * 37.0) * vib_amt * 0.6

func _box(parent: Node3D, sz: Vector3, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi

func _cyl(parent: Node3D, r: float, h: float, mat: Material, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = 8
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi
