class_name PoliceJeep
extends Node3D

## Composite Indian Police Pursuit Jeep (white & navy/red patrol SUV silhouette)
## with rotating wheels, front bullbar, headlights, spare tire, and flashing lightbar.

var _red_mat: StandardMaterial3D
var _blue_mat: StandardMaterial3D
var _wheels: Array[MeshInstance3D] = []

func build(tex: TextureBundle) -> void:
	var body_white := StandardMaterial3D.new()
	body_white.albedo_color = Color("#f0f1ec")
	body_white.roughness = 0.42
	body_white.metallic = 0.12

	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_texture = tex.police_door
	door_mat.roughness = 0.44

	var dark_trim := StandardMaterial3D.new()
	dark_trim.albedo_color = Color("#1d2124")
	dark_trim.roughness = 0.68
	dark_trim.metallic = 0.25

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color("#1f3347")
	glass_mat.roughness = 0.12
	glass_mat.metallic = 0.85

	var hl_mat := StandardMaterial3D.new()
	hl_mat.albedo_color = Color("#fff8d6")
	hl_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_red_mat = StandardMaterial3D.new()
	_red_mat.albedo_color = Color("#ef4444")
	_red_mat.emission_enabled = true
	_red_mat.emission = Color("#ff1111")
	_red_mat.emission_energy_multiplier = 2.6

	_blue_mat = StandardMaterial3D.new()
	_blue_mat.albedo_color = Color("#3b82f6")
	_blue_mat.emission_enabled = true
	_blue_mat.emission = Color("#1d4ed8")
	_blue_mat.emission_energy_multiplier = 0.2

	# Lower hull + side police decals
	_box(Vector3(2.05, 0.92, 4.35), body_white, Vector3(0.0, 0.88, 0.0))
	_box(Vector3(0.04, 0.84, 4.2), door_mat, Vector3(-1.03, 0.88, 0.0))
	_box(Vector3(0.04, 0.84, 4.2), door_mat, Vector3(1.03, 0.88, 0.0))

	# Upper cabin & glass
	_box(Vector3(1.9, 0.82, 2.55), body_white, Vector3(0.0, 1.72, 0.25))
	_box(Vector3(1.66, 0.62, 0.05), glass_mat, Vector3(0.0, 1.72, -1.03))
	_box(Vector3(0.05, 0.54, 2.15), glass_mat, Vector3(-0.96, 1.72, 0.25))
	_box(Vector3(0.05, 0.54, 2.15), glass_mat, Vector3(0.96, 1.72, 0.25))

	# Front bumper, bullbar & headlights (forward = -Z)
	_box(Vector3(2.18, 0.28, 0.34), dark_trim, Vector3(0.0, 0.56, -2.24))
	_box(Vector3(1.38, 0.42, 0.14), dark_trim, Vector3(0.0, 0.86, -2.32))
	_box(Vector3(0.36, 0.24, 0.08), hl_mat, Vector3(-0.68, 0.96, -2.18))
	_box(Vector3(0.36, 0.24, 0.08), hl_mat, Vector3(0.68, 0.96, -2.18))

	# Rooftop flashing lightbar
	_box(Vector3(1.32, 0.1, 0.28), dark_trim, Vector3(0.0, 2.18, -0.35))
	_box(Vector3(0.56, 0.18, 0.24), _red_mat, Vector3(-0.34, 2.28, -0.35))
	_box(Vector3(0.56, 0.18, 0.24), _blue_mat, Vector3(0.34, 2.28, -0.35))

	# Wheels + rear spare tire
	var w_mesh := CylinderMesh.new()
	w_mesh.top_radius = 0.42
	w_mesh.bottom_radius = 0.42
	w_mesh.height = 0.26
	w_mesh.radial_segments = 10

	var spare := MeshInstance3D.new()
	spare.mesh = w_mesh
	spare.material_override = dark_trim
	spare.position = Vector3(0.0, 1.15, 2.25)
	spare.rotation = Vector3(PI / 2, 0.0, 0.0)
	add_child(spare)

	for wp in [Vector3(-1.02, 0.42, -1.35), Vector3(1.02, 0.42, -1.35), Vector3(-1.02, 0.42, 1.35), Vector3(1.02, 0.42, 1.35)]:
		var w := MeshInstance3D.new()
		w.mesh = w_mesh
		w.material_override = dark_trim
		w.position = wp
		w.rotation = Vector3(0.0, 0.0, PI / 2)
		add_child(w)
		_wheels.append(w)

	# Soft grounded contact shadow
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = tex.contact_shadow
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var sp := PlaneMesh.new()
	sp.size = Vector2(3.2, 5.4)
	var shadow := MeshInstance3D.new()
	shadow.mesh = sp
	shadow.material_override = sm
	shadow.position = Vector3(0.0, 0.08, 0.0)
	add_child(shadow)

func update_lights(elapsed: float, wheel_spin: float) -> String:
	var red_active: bool = (int(floorf(elapsed * 6.5)) % 2) == 0
	_red_mat.emission_energy_multiplier = 3.0 if red_active else 0.15
	_blue_mat.emission_energy_multiplier = 0.15 if red_active else 3.0
	for w in _wheels:
		w.rotation.x += wheel_spin
	return "red" if red_active else "blue"

func _box(sz: Vector3, mat: Material, pos: Vector3) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	add_child(mi)
	return mi
