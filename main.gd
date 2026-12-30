extends Node3D

## Root controller for Gali Escape (Native Android — Godot 4.3 Compatibility Renderer).
## Manages the 3D scene, lighting rig, first-person motorcycle physics, police pursuit AI,
## collision resolution, best-time save file, and throttled HUD updates for 60 FPS on 3GB RAM.

const BEST_TIME_FILE: String = "user://best_time.cfg"

const MAX_SPEED_VILLAGE: float = 21.5
const MAX_SPEED_DIRT: float = 24.0
const MAX_SPEED_HIGHWAY: float = 33.5
const MAX_SPEED_OFFROAD: float = 12.5
const ACCELERATION: float = 13.8
const BRAKING: float = 22.0
const COASTING_DRAG: float = 5.2

var _textures: TextureBundle
var _world: WorldBuilder
var _camera: Camera3D
var _cockpit: BikeCockpit
var _police: PoliceJeep
var _audio: AudioManager
var _hud: GameHud

# Game state
var _phase: String = "title"
var _touch_input := {"throttle": false, "brake": false, "left": false, "right": false, "horn": false}
var _total_elapsed: float = 0.0
var _elapsed_sec: float = 0.0
var _best_time: Variant = null
var _hud_accum: float = 0.0

# Player physics
var _px: float = MapData.PLAYER_SPAWN["x"]
var _pz: float = MapData.PLAYER_SPAWN["z"]
var _pyaw: float = MapData.PLAYER_SPAWN["yaw"]
var _speed: float = 0.0
var _steer_angle: float = 0.0
var _lean_angle: float = 0.0
var _top_speed_kmh: float = 0.0
var _engine_on: bool = false
var _engine_starting: bool = false
var _engine_start_timer: float = 0.0
var _indicator: String = "off"
var _blink_timer: float = 0.0
var _blink_on: bool = false

# Mission & pursuit
var _cp_index: int = 0
var _col_flash: float = 0.0
var _shake_timer: float = 0.0
var _busted_timer: float = 0.0

# Police jeep state
var _cop_x: float = MapData.POLICE_SPAWN["x"]
var _cop_z: float = MapData.POLICE_SPAWN["z"]
var _cop_yaw: float = MapData.POLICE_SPAWN["yaw"]
var _cop_speed: float = 0.0
var _cop_wp_idx: int = 1
var _cop_stuck_timer: float = 0.0
var _last_cop_x: float = MapData.POLICE_SPAWN["x"]
var _last_cop_z: float = MapData.POLICE_SPAWN["z"]
var _siren_side: String = "red"

func _ready() -> void:
	_load_best_time()
	_setup_environment()

	_textures = TextureBundle.new()

	_world = WorldBuilder.new()
	add_child(_world)
	_world.build(_textures)

	_camera = Camera3D.new()
	_camera.fov = 68.0
	_camera.near = 0.08
	_camera.far = 420.0
	_camera.rotation_order = EULER_ORDER_YXZ
	add_child(_camera)

	_cockpit = BikeCockpit.new()
	_camera.add_child(_cockpit)
	_cockpit.build()

	_police = PoliceJeep.new()
	add_child(_police)
	_police.build(_textures)

	_audio = AudioManager.new()
	add_child(_audio)

	_hud = GameHud.new()
	add_child(_hud)
	_hud.start_pressed.connect(_start_mission)
	_hud.restart_pressed.connect(_start_mission)
	_hud.pause_pressed.connect(_toggle_pause)
	_hud.mute_pressed.connect(_toggle_mute)
	_hud.engine_pressed.connect(_toggle_engine)
	_hud.indicator_pressed.connect(_toggle_indicator)
	_hud.control_changed.connect(_on_touch_control)

	_reset_world_positions()
	_emit_hud()

func _setup_environment() -> void:
	# Lightweight golden-hour atmosphere with linear fog (Compatibility-friendly)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#dcc296")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#aad0f0")
	env.ambient_light_energy = 0.65
	env.fog_enabled = true
	env.fog_light_color = Color("#dcc296")
	env.fog_density = 0.0055
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC

	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffe7ba")
	sun.light_energy = 1.45
	sun.rotation_degrees = Vector3(-48.0, 52.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	add_child(sun)

func _notification(what: int) -> void:
	# Android back button pauses instead of abruptly quitting
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _phase == "playing" or _phase == "paused":
			_toggle_pause()

func _load_best_time() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(BEST_TIME_FILE) == OK:
		var val: float = float(cfg.get_value("records", "best_time", -1.0))
		if val > 0.0:
			_best_time = val

func _save_best_time(t: float) -> void:
	_best_time = t
	var cfg := ConfigFile.new()
	cfg.set_value("records", "best_time", t)
	cfg.save(BEST_TIME_FILE)

func _reset_world_positions() -> void:
	_px = MapData.PLAYER_SPAWN["x"]
	_pz = MapData.PLAYER_SPAWN["z"]
	_pyaw = MapData.PLAYER_SPAWN["yaw"]
	_speed = 0.0
	_steer_angle = 0.0
	_lean_angle = 0.0
	_top_speed_kmh = 0.0
	_elapsed_sec = 0.0
	_cp_index = 0
	_col_flash = 0.0
	_shake_timer = 0.0
	_busted_timer = 0.0
	_indicator = "off"
	_blink_timer = 0.0
	_blink_on = false

	_cop_x = MapData.POLICE_SPAWN["x"]
	_cop_z = MapData.POLICE_SPAWN["z"]
	_cop_yaw = MapData.POLICE_SPAWN["yaw"]
	_cop_speed = 0.0
	_cop_wp_idx = 1
	_cop_stuck_timer = 0.0
	_last_cop_x = _cop_x
	_last_cop_z = _cop_z

	_police.position = Vector3(_cop_x, 0.0, _cop_z)
	_police.rotation.y = _cop_yaw
	_camera.position = Vector3(_px, 1.48, _pz)
	_camera.rotation = Vector3(-0.04, _pyaw, 0.0)
	_world.update_beacon(0, 0.0)

func _start_mission() -> void:
	_reset_world_positions()
	_engine_on = false
	_engine_starting = false
	_engine_start_timer = 0.0
	_phase = "playing"
	_cockpit.update_lcd(0.0, 0.0, 0, false, "off", false)
	_emit_hud()

func _toggle_pause() -> void:
	if _phase == "playing":
		_phase = "paused"
		_audio.set_horn(false)
	elif _phase == "paused":
		_phase = "playing"
	_emit_hud()

func _toggle_mute() -> void:
	_audio.set_muted(not _audio.muted)
	_emit_hud()

func _toggle_engine() -> void:
	if _engine_on or _engine_starting:
		_engine_on = false
		_engine_starting = false
		_engine_start_timer = 0.0
		_audio.play_engine_stop()
	else:
		_engine_starting = true
		_engine_start_timer = 0.42
		_audio.play_starter_crank()
	_emit_hud()

func _toggle_indicator(side: String) -> void:
	if _indicator == side:
		_indicator = "off"
		_blink_on = false
	else:
		_indicator = side
		_blink_timer = 0.0
		_blink_on = true
		_audio.play_indicator_tick(true)
	_emit_hud()

func _on_touch_control(control_name: String, active: bool) -> void:
	_touch_input[control_name] = active

func _normalize_angle(rad: float) -> float:
	var a: float = rad
	while a > PI:
		a -= TAU
	while a < -PI:
		a += TAU
	return a

func _resolve_circle_collisions(x: float, z: float, radius: float) -> Dictionary:
	var rx: float = x
	var rz: float = z
	var hit: bool = false
	var speed_factor: float = 1.0
	for c in _world.colliders:
		var closest_x: float = clampf(rx, c["min_x"], c["max_x"])
		var closest_z: float = clampf(rz, c["min_z"], c["max_z"])
		var dx: float = rx - closest_x
		var dz: float = rz - closest_z
		var d_sq: float = dx * dx + dz * dz
		if d_sq < radius * radius:
			hit = true
			var d: float = sqrt(d_sq)
			if d > 0.0001:
				var push: float = radius - d
				rx += (dx / d) * push
				rz += (dz / d) * push
			else:
				rx = c["min_x"] - radius
			speed_factor = minf(speed_factor, 0.58 if c["kind"] == "prop" else 0.42)
	return {"x": rx, "z": rz, "hit": hit, "factor": speed_factor}

func _process(raw_dt: float) -> void:
	var dt: float = minf(raw_dt, 0.05)
	_total_elapsed += dt

	if _phase == "title":
		var sway: float = sin(_total_elapsed * 0.42) * 0.08
		_camera.position = Vector3(_px + sway * 1.4, 1.48, _pz + cos(_total_elapsed * 0.35) * 0.15)
		_camera.rotation = Vector3(-0.04, _pyaw + sway * 0.5, 0.0)
		_cockpit.update_kinematics(sway * 0.5, false, false, false, 0.0, _total_elapsed)
		_siren_side = _police.update_lights(_total_elapsed, 0.0)
		_world.update_beacon(0, _total_elapsed)
		_audio.update_state(false, false, 0.0, false, 999.0)
		return

	if _phase != "playing":
		_siren_side = _police.update_lights(_total_elapsed, 0.0)
		_audio.update_state(false, false, 0.0, false, 999.0)
		_audio.set_horn(false)
		return

	_elapsed_sec += dt

	# Combine touchscreen + hardware keyboard (for testing in Godot desktop editor too)
	var throttle: bool = _touch_input["throttle"] or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brake: bool = _touch_input["brake"] or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var left: bool = _touch_input["left"] or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
	var right: bool = _touch_input["right"] or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
	var horn: bool = _touch_input["horn"] or Input.is_key_pressed(KEY_H) or Input.is_key_pressed(KEY_SPACE)

	_audio.set_horn(horn)

	if _engine_starting:
		_engine_start_timer -= dt
		if _engine_start_timer <= 0.0:
			_engine_starting = false
			_engine_on = true

	if _indicator != "off":
		_blink_timer += dt
		if _blink_timer >= 0.42:
			_blink_timer -= 0.42
			_blink_on = not _blink_on
			_audio.play_indicator_tick(_blink_on)

	var surface: String = MapData.get_surface_at(_px, _pz)
	var max_spd: float = MAX_SPEED_HIGHWAY if surface == "highway" else (MAX_SPEED_DIRT if surface == "dirt" else (MAX_SPEED_VILLAGE if surface == "village" else MAX_SPEED_OFFROAD))

	if _engine_on and throttle:
		_speed += ACCELERATION * dt
	elif brake:
		if _speed > 0.25:
			_speed -= BRAKING * dt
		elif _engine_on:
			_speed = maxf(-5.2, _speed - 9.0 * dt)
		else:
			_speed = maxf(0.0, _speed - BRAKING * dt)
	else:
		var drag: float = COASTING_DRAG * 1.9 if surface == "offroad" else COASTING_DRAG
		if _speed > 0.0:
			_speed = maxf(0.0, _speed - drag * dt)
		elif _speed < 0.0:
			_speed = minf(0.0, _speed + drag * 1.6 * dt)

	if _speed > max_spd:
		_speed = lerpf(_speed, max_spd, minf(1.0, 3.2 * dt))

	var steer_target: float = (1.0 if left else 0.0) - (1.0 if right else 0.0)
	_steer_angle = lerpf(_steer_angle, steer_target, minf(1.0, 9.5 * dt))

	var abs_speed: float = absf(_speed)
	var steer_factor: float = minf(1.0, abs_speed / 6.5) * (1.0 if _speed >= 0.0 else -0.6)
	var turn_rate: float = 1.95 - minf(0.62, abs_speed * 0.017)
	_pyaw += _steer_angle * turn_rate * steer_factor * dt

	var lean_target: float = _steer_angle * minf(0.24, abs_speed * 0.0085)
	_lean_angle = lerpf(_lean_angle, lean_target, minf(1.0, 8.0 * dt))

	var fwd_x: float = -sin(_pyaw)
	var fwd_z: float = -cos(_pyaw)
	var col := _resolve_circle_collisions(_px + fwd_x * _speed * dt, _pz + fwd_z * _speed * dt, 0.72)
	_px = col["x"]
	_pz = col["z"]
	if col["hit"] and abs_speed > 3.2:
		var impact: float = minf(1.0, abs_speed / 22.0)
		_speed *= float(col["factor"])
		_col_flash = maxf(_col_flash, 0.7 * impact)
		_shake_timer = maxf(_shake_timer, 0.2)
		_audio.play_collision(impact)

	_col_flash = maxf(0.0, _col_flash - dt * 2.8)
	_shake_timer = maxf(0.0, _shake_timer - dt)

	var kmh: float = abs_speed * 3.6
	if kmh > _top_speed_kmh:
		_top_speed_kmh = kmh

	var speed_norm: float = minf(1.0, abs_speed / MAX_SPEED_HIGHWAY)
	var gear: int = 0 if abs_speed < 0.8 else mini(5, int(speed_norm * 5.0) + 1)
	var gear_ratio: float = (0.45 if throttle else 0.08) if gear == 0 else fmod(speed_norm * 5.0, 1.0) * 0.65 + 0.3
	var rpm_ratio: float = clampf(gear_ratio + (0.14 if throttle else 0.0), 0.12, 1.0) if _engine_on else 0.0

	_update_police(dt, abs_speed)

	# Checkpoints
	var cp: Dictionary = MapData.CHECKPOINTS[mini(_cp_index, MapData.CHECKPOINTS.size() - 1)]
	if Vector2(cp["x"] - _px, cp["z"] - _pz).length() <= float(cp["radius"]):
		if cp["is_finish"]:
			_phase = "escaped"
			_audio.play_escape_fanfare()
			if _best_time == null or _elapsed_sec < float(_best_time):
				_save_best_time(_elapsed_sec)
			_emit_hud()
			return
		else:
			_cp_index += 1
			_audio.play_checkpoint()

	# Capture check
	var police_dist: float = Vector2(_cop_x - _px, _cop_z - _pz).length()
	if police_dist < 4.7 and abs_speed < 16.0:
		_busted_timer += dt * (1.15 if police_dist < 3.4 else 0.65)
	elif police_dist < 3.6:
		_busted_timer += dt * 0.85
	else:
		_busted_timer = maxf(0.0, _busted_timer - dt * 0.9)

	if _busted_timer >= 1.5:
		_phase = "caught"
		_audio.play_caught_sting()
		_emit_hud()
		return

	# Camera pose, lean, vibration & dynamic FOV
	var vib: float = minf(1.0, abs_speed / 14.0) if (surface == "dirt" or surface == "offroad") else 0.14 * (abs_speed / 26.0)
	var shake_x: float = (randf() - 0.5) * 0.18 * (_shake_timer / 0.2) if _shake_timer > 0.0 else 0.0
	var shake_y: float = (randf() - 0.5) * 0.14 * (_shake_timer / 0.2) if _shake_timer > 0.0 else 0.0

	_camera.position = Vector3(_px + shake_x, 1.48 + sin(_total_elapsed * 22.0) * vib * 0.018 + shake_y, _pz)
	var pitch_kick: float = -0.025 if brake else (0.014 if (throttle and _engine_on) else 0.0)
	_camera.rotation = Vector3(-0.04 + pitch_kick, _pyaw, _lean_angle)

	var target_fov: float = 68.0 + minf(15.0, abs_speed * 0.42)
	_camera.fov = lerpf(_camera.fov, target_fov, minf(1.0, 5.5 * dt))

	_cockpit.update_kinematics(_steer_angle, throttle and _engine_on, brake, _engine_on, vib, _total_elapsed)
	_cockpit.update_lcd(kmh, rpm_ratio, gear, _engine_on, _indicator, _blink_on)
	_world.update_beacon(_cp_index, _total_elapsed)
	_audio.update_state(true, _engine_on, rpm_ratio, throttle, police_dist)

	# Throttle HUD updates to ~15Hz for ultra-smooth frame times on 3GB RAM Android
	_hud_accum += dt
	if _hud_accum >= 0.065:
		_hud_accum = 0.0
		_emit_hud()

func _update_police(dt: float, player_speed: float) -> void:
	var dist_to_player: float = Vector2(_px - _cop_x, _pz - _cop_z).length()
	var target_x: float = _px
	var target_z: float = _pz

	if dist_to_player > 28.0 and _cop_wp_idx < MapData.POLICE_ROUTE.size():
		var wp: Vector2 = MapData.POLICE_ROUTE[_cop_wp_idx]
		if Vector2(wp.x - _cop_x, wp.y - _cop_z).length() < 12.0:
			_cop_wp_idx += 1
		var active_wp: Vector2 = MapData.POLICE_ROUTE[mini(_cop_wp_idx, MapData.POLICE_ROUTE.size() - 1)]
		if Vector2(_px - active_wp.x, _pz - active_wp.y).length() < dist_to_player:
			target_x = active_wp.x
			target_z = active_wp.y

	var desired_yaw: float = atan2(-(target_x - _cop_x), -(target_z - _cop_z))
	var diff: float = _normalize_angle(desired_yaw - _cop_yaw)
	_cop_yaw += clampf(diff, -2.1 * dt, 2.1 * dt)

	var desired_speed: float = 18.8 if _engine_on else 4.2
	if _engine_on:
		if dist_to_player > 48.0:
			desired_speed = maxf(22.0, player_speed + 4.0)
		elif dist_to_player > 24.0:
			desired_speed = 20.5
		else:
			desired_speed = 18.2
		if _cp_index >= MapData.CHECKPOINTS.size() - 1 and _px > 118.0:
			desired_speed = minf(desired_speed, 23.5)

	_cop_speed = lerpf(_cop_speed, desired_speed, minf(1.0, 2.4 * dt))
	var cop_col := _resolve_circle_collisions(_cop_x - sin(_cop_yaw) * _cop_speed * dt, _cop_z - cos(_cop_yaw) * _cop_speed * dt, 1.35)
	_cop_x = cop_col["x"]
	_cop_z = cop_col["z"]

	var moved: float = Vector2(_cop_x - _last_cop_x, _cop_z - _last_cop_z).length()
	if _engine_on and moved < 0.08 * dt * 60.0 and dist_to_player > 8.0:
		_cop_stuck_timer += dt
		if _cop_stuck_timer > 1.2:
			_cop_yaw += 0.9
			_cop_stuck_timer = 0.0
	else:
		_cop_stuck_timer = 0.0
	_last_cop_x = _cop_x
	_last_cop_z = _cop_z

	_police.position = Vector3(_cop_x, 0.0, _cop_z)
	_police.rotation.y = _cop_yaw
	_siren_side = _police.update_lights(_total_elapsed, -_cop_speed * dt * 1.9)

func _emit_hud() -> void:
	var cp: Dictionary = MapData.CHECKPOINTS[mini(_cp_index, MapData.CHECKPOINTS.size() - 1)]
	var cp_dx: float = cp["x"] - _px
	var cp_dz: float = cp["z"] - _pz
	var cp_dist: float = Vector2(cp_dx, cp_dz).length()
	var target_yaw: float = atan2(-cp_dx, -cp_dz)
	var bearing_deg: float = rad_to_deg(_normalize_angle(_pyaw - target_yaw))
	var police_dist: float = Vector2(_cop_x - _px, _cop_z - _pz).length()
	var abs_speed: float = absf(_speed)
	var speed_norm: float = minf(1.0, abs_speed / MAX_SPEED_HIGHWAY)
	var gear: int = 0 if abs_speed < 0.8 else mini(5, int(speed_norm * 5.0) + 1)

	_hud.apply_snapshot({
		"phase": _phase,
		"speed_kmh": roundi(abs_speed * 3.6),
		"gear": gear,
		"engine_on": _engine_on,
		"engine_starting": _engine_starting,
		"indicator": _indicator,
		"blink_on": _blink_on,
		"muted": _audio.muted,
		"elapsed": _elapsed_sec,
		"best_time": _best_time,
		"top_speed": roundi(_top_speed_kmh),
		"cp_index": _cp_index,
		"cp_total": MapData.CHECKPOINTS.size(),
		"cp_label": cp["label"],
		"cp_hint": cp["hint"],
		"cp_dist": roundi(cp_dist),
		"cp_bearing_deg": bearing_deg,
		"police_dist": roundi(police_dist),
		"busted_ratio": minf(1.0, _busted_timer / 1.5),
		"surface": MapData.get_surface_at(_px, _pz),
		"col_flash": _col_flash,
		"siren_flash": maxf(0.0, 1.0 - police_dist / 52.0) if _phase == "playing" else 0.0,
		"siren_side": _siren_side,
		"px": _px,
		"pz": _pz,
		"pyaw": _pyaw,
		"cop_x": _cop_x,
		"cop_z": _cop_z,
	})
