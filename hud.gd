class_name GameHud
extends CanvasLayer

## Full-screen landscape multitouch HUD for Android.
## Supports simultaneous steering + throttle/brake + horn via raw touch tracking.

signal start_pressed
signal restart_pressed
signal pause_pressed
signal mute_pressed
signal engine_pressed
signal indicator_pressed(side: String)
signal control_changed(control_name: String, active: bool)

var _siren_vignette: ColorRect
var _impact_flash: ColorRect

var _title_panel: Control
var _best_time_lbl: Label
var _play_root: Control
var _pause_panel: Control
var _escaped_panel: Control
var _caught_panel: Control
var _escaped_stats: Label
var _pause_sub: Label

var _minimap: MinimapControl
var _surface_lbl: Label
var _police_lbl: Label
var _cp_lbl: Label
var _cp_hint_lbl: Label
var _cp_arrow_lbl: Label
var _busted_bar: ProgressBar
var _busted_wrap: Control
var _speed_lbl: Label
var _gear_lbl: Label
var _engine_btn: Button
var _mute_btn: Button
var _ind_l_btn: Button
var _ind_r_btn: Button

# Multitouch button registry: control_name -> Control node
var _hold_buttons: Dictionary = {}
var _touch_map: Dictionary = {} # touch_index -> control_name

var _sb_eng_on: StyleBoxFlat
var _sb_eng_crank: StyleBoxFlat
var _sb_eng_off: StyleBoxFlat
var _sb_ind_on: StyleBoxFlat
var _sb_ind_dim: StyleBoxFlat
var _sb_ind_off: StyleBoxFlat

func _ready() -> void:
	layer = 10
	_sb_eng_on = _style_box(Color("#7f1d1d"), Color("#ef4444"))
	_sb_eng_crank = _style_box(Color("#854d0e"), Color("#facc15"))
	_sb_eng_off = _style_box(Color("#1e5c10"), Color("#5ee626"))
	_sb_ind_on = _style_box(Color("#f59e0b"), Color("#facc15"))
	_sb_ind_dim = _style_box(Color("#422c08"), Color("#f59e0b"))
	_sb_ind_off = _style_box(Color(0.08, 0.1, 0.085, 0.86), Color(1, 1, 1, 0.18))
	_build_flashes()
	_build_play_hud()
	_build_title_overlay()
	_build_pause_overlay()
	_build_result_overlays()

func _style_box(bg: Color, border: Color, radius: int = 10, bw: int = 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	return sb

func _make_btn(text: String, bg: Color, border: Color, fg: Color, min_sz: Vector2, font_sz: int = 18) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = min_sz
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_stylebox_override("normal", _style_box(bg, border))
	b.add_theme_stylebox_override("hover", _style_box(bg.lightened(0.08), border))
	b.add_theme_stylebox_override("pressed", _style_box(bg.lightened(0.18), border.lightened(0.2)))
	b.add_theme_color_override("font_color", fg)
	b.add_theme_font_size_override("font_size", font_sz)
	return b

func _make_hold_pad(name_key: String, text: String, bg: Color, border: Color, fg: Color, min_sz: Vector2, font_sz: int = 22) -> Button:
	var b := _make_btn(text, bg, border, fg, min_sz, font_sz)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hold_buttons[name_key] = b
	return b

func _input(event: InputEvent) -> void:
	if not _play_root.visible:
		if not _touch_map.is_empty():
			for key in _touch_map.values():
				emit_signal("control_changed", key, false)
			_touch_map.clear()
		return

	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			var hit_key: String = _find_hold_pad(te.position)
			if hit_key != "":
				_touch_map[te.index] = hit_key
				emit_signal("control_changed", hit_key, true)
				_set_pad_highlight(hit_key, true)
		else:
			if _touch_map.has(te.index):
				var old_key: String = _touch_map[te.index]
				_touch_map.erase(te.index)
				if not _touch_map.values().has(old_key):
					emit_signal("control_changed", old_key, false)
					_set_pad_highlight(old_key, false)
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		var hit_key: String = _find_hold_pad(de.position)
		var prev_key: String = _touch_map.get(de.index, "")
		if hit_key != prev_key:
			if prev_key != "":
				_touch_map.erase(de.index)
				if not _touch_map.values().has(prev_key):
					emit_signal("control_changed", prev_key, false)
					_set_pad_highlight(prev_key, false)
			if hit_key != "":
				_touch_map[de.index] = hit_key
				emit_signal("control_changed", hit_key, true)
				_set_pad_highlight(hit_key, true)

func _find_hold_pad(pos: Vector2) -> String:
	for k in _hold_buttons.keys():
		var ctrl: Control = _hold_buttons[k]
		if ctrl.is_visible_in_tree():
			var rect: Rect2 = ctrl.get_global_rect().grow(12.0)
			if rect.has_point(pos):
				return k
	return ""

func _set_pad_highlight(key: String, active: bool) -> void:
	if _hold_buttons.has(key):
		var ctrl: Control = _hold_buttons[key]
		ctrl.scale = Vector2(0.94, 0.94) if active else Vector2.ONE
		ctrl.modulate = Color(1.22, 1.22, 1.22) if active else Color.WHITE

func _build_flashes() -> void:
	_siren_vignette = ColorRect.new()
	_siren_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_siren_vignette.color = Color(0.95, 0.2, 0.2, 0.0)
	_siren_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_siren_vignette)

	_impact_flash = ColorRect.new()
	_impact_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_impact_flash.color = Color(0.86, 0.15, 0.15, 0.0)
	_impact_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_impact_flash)

func _build_play_hud() -> void:
	_play_root = Control.new()
	_play_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_play_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_play_root)

	# --- Top Row ---
	var top_margin := MarginContainer.new()
	top_margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_margin.add_theme_constant_override("margin_left", 16)
	top_margin.add_theme_constant_override("margin_right", 16)
	top_margin.add_theme_constant_override("margin_top", 12)
	top_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_root.add_child(top_margin)

	var top_bar := HBoxContainer.new()
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_margin.add_child(top_bar)

	# Top-left: Minimap + Surface card
	var left_info := HBoxContainer.new()
	left_info.add_theme_constant_override("separation", 10)
	left_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(left_info)

	_minimap = MinimapControl.new()
	left_info.add_child(_minimap)

	var info_panel := PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.1, 0.085, 0.85), Color(1, 1, 1, 0.14)))
	info_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_info.add_child(info_panel)

	var info_v := VBoxContainer.new()
	info_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_panel.add_child(info_v)

	_surface_lbl = Label.new()
	_surface_lbl.text = "Village Lane"
	_surface_lbl.add_theme_font_size_override("font_size", 15)
	_surface_lbl.add_theme_color_override("font_color", Color("#f4f6f1"))
	info_v.add_child(_surface_lbl)

	_police_lbl = Label.new()
	_police_lbl.text = "Police 24m"
	_police_lbl.add_theme_font_size_override("font_size", 14)
	_police_lbl.add_theme_color_override("font_color", Color("#facc15"))
	info_v.add_child(_police_lbl)

	# Spacer
	var sp1 := Control.new()
	sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(sp1)

	# Top-center: Checkpoint Direction Strip
	var cp_panel := PanelContainer.new()
	cp_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.1, 0.085, 0.88), Color(1, 1, 1, 0.18)))
	cp_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cp_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(cp_panel)

	var cp_v := VBoxContainer.new()
	cp_v.alignment = BoxContainer.ALIGNMENT_CENTER
	cp_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cp_panel.add_child(cp_v)

	var cp_h := HBoxContainer.new()
	cp_h.alignment = BoxContainer.ALIGNMENT_CENTER
	cp_h.add_theme_constant_override("separation", 10)
	cp_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cp_v.add_child(cp_h)

	_cp_arrow_lbl = Label.new()
	_cp_arrow_lbl.text = "↑"
	_cp_arrow_lbl.add_theme_font_size_override("font_size", 20)
	_cp_arrow_lbl.add_theme_color_override("font_color", Color("#7cff38"))
	cp_h.add_child(_cp_arrow_lbl)

	_cp_lbl = Label.new()
	_cp_lbl.text = "Bazaar Crossing · 124m"
	_cp_lbl.add_theme_font_size_override("font_size", 17)
	_cp_lbl.add_theme_color_override("font_color", Color.WHITE)
	cp_h.add_child(_cp_lbl)

	_cp_hint_lbl = Label.new()
	_cp_hint_lbl.text = "Tap Start Engine to ride"
	_cp_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cp_hint_lbl.add_theme_font_size_override("font_size", 13)
	_cp_hint_lbl.add_theme_color_override("font_color", Color("#c7cfc3"))
	cp_v.add_child(_cp_hint_lbl)

	_busted_wrap = VBoxContainer.new()
	_busted_wrap.visible = false
	_busted_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cp_v.add_child(_busted_wrap)

	_busted_bar = ProgressBar.new()
	_busted_bar.show_percentage = false
	_busted_bar.custom_minimum_size = Vector2(180, 8)
	_busted_bar.max_value = 100.0
	_busted_wrap.add_child(_busted_bar)

	var bust_lbl := Label.new()
	bust_lbl.text = "Police closing in — speed up"
	bust_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bust_lbl.add_theme_font_size_override("font_size", 11)
	bust_lbl.add_theme_color_override("font_color", Color("#fca5a5"))
	_busted_wrap.add_child(bust_lbl)

	# Spacer
	var sp2 := Control.new()
	sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(sp2)

	# Top-right: Mute, Restart, Pause
	var util_h := HBoxContainer.new()
	util_h.add_theme_constant_override("separation", 8)
	util_h.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top_bar.add_child(util_h)

	_mute_btn = _make_btn("SFX", Color(0.08, 0.1, 0.085, 0.88), Color(1, 1, 1, 0.18), Color("#e7ece5"), Vector2(54, 48), 14)
	_mute_btn.pressed.connect(func(): emit_signal("mute_pressed"))
	util_h.add_child(_mute_btn)

	var rst_btn := _make_btn("↺", Color(0.08, 0.1, 0.085, 0.88), Color(1, 1, 1, 0.18), Color("#e7ece5"), Vector2(48, 48), 22)
	rst_btn.pressed.connect(func(): emit_signal("restart_pressed"))
	util_h.add_child(rst_btn)

	var pause_btn := _make_btn("❚❚", Color(0.08, 0.1, 0.085, 0.88), Color(1, 1, 1, 0.18), Color("#e7ece5"), Vector2(48, 48), 16)
	pause_btn.pressed.connect(func(): emit_signal("pause_pressed"))
	util_h.add_child(pause_btn)

	# --- Bottom Row (Landscape Thumb Controls) ---
	var bot_margin := MarginContainer.new()
	bot_margin.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bot_margin.add_theme_constant_override("margin_left", 18)
	bot_margin.add_theme_constant_override("margin_right", 18)
	bot_margin.add_theme_constant_override("margin_bottom", 16)
	bot_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_root.add_child(bot_margin)

	var bot_bar := HBoxContainer.new()
	bot_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_margin.add_child(bot_bar)

	# Left thumb cluster: Indicators + Horn + Steer L/R
	var left_cluster := VBoxContainer.new()
	left_cluster.add_theme_constant_override("separation", 10)
	left_cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar.add_child(left_cluster)

	var ind_row := HBoxContainer.new()
	ind_row.add_theme_constant_override("separation", 8)
	left_cluster.add_child(ind_row)

	_ind_l_btn = _make_btn("◀ L", Color(0.08, 0.1, 0.085, 0.86), Color(1, 1, 1, 0.18), Color("#d7ddd4"), Vector2(68, 46), 15)
	_ind_l_btn.pressed.connect(func(): emit_signal("indicator_pressed", "left"))
	ind_row.add_child(_ind_l_btn)

	_ind_r_btn = _make_btn("R ▶", Color(0.08, 0.1, 0.085, 0.86), Color(1, 1, 1, 0.18), Color("#d7ddd4"), Vector2(68, 46), 15)
	_ind_r_btn.pressed.connect(func(): emit_signal("indicator_pressed", "right"))
	ind_row.add_child(_ind_r_btn)

	var horn_btn := _make_hold_pad("horn", "HORN", Color(0.14, 0.13, 0.07, 0.88), Color("#eab308"), Color("#facc15"), Vector2(86, 46), 15)
	ind_row.add_child(horn_btn)

	var steer_row := HBoxContainer.new()
	steer_row.add_theme_constant_override("separation", 14)
	steer_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_cluster.add_child(steer_row)

	steer_row.add_child(_make_hold_pad("left", "←", Color(0.1, 0.12, 0.1, 0.86), Color(1, 1, 1, 0.25), Color.WHITE, Vector2(98, 92), 34))
	steer_row.add_child(_make_hold_pad("right", "→", Color(0.1, 0.12, 0.1, 0.86), Color(1, 1, 1, 0.25), Color.WHITE, Vector2(98, 92), 34))

	var bsp1 := Control.new()
	bsp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bsp1.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar.add_child(bsp1)

	# Bottom-center: Speed/Gear + Start/Stop Engine button
	var center_v := VBoxContainer.new()
	center_v.alignment = BoxContainer.ALIGNMENT_END
	center_v.add_theme_constant_override("separation", 8)
	bot_bar.add_child(center_v)

	var spd_panel := PanelContainer.new()
	spd_panel.add_theme_stylebox_override("panel", _style_box(Color(0.08, 0.1, 0.085, 0.88), Color(1, 1, 1, 0.16)))
	center_v.add_child(spd_panel)

	var spd_h := HBoxContainer.new()
	spd_h.alignment = BoxContainer.ALIGNMENT_CENTER
	spd_h.add_theme_constant_override("separation", 10)
	spd_panel.add_child(spd_h)

	_speed_lbl = Label.new()
	_speed_lbl.text = "00"
	_speed_lbl.add_theme_font_size_override("font_size", 32)
	_speed_lbl.add_theme_color_override("font_color", Color.WHITE)
	spd_h.add_child(_speed_lbl)

	var kmh_lbl := Label.new()
	kmh_lbl.text = "KM/H"
	kmh_lbl.add_theme_font_size_override("font_size", 12)
	kmh_lbl.add_theme_color_override("font_color", Color("#9aa895"))
	spd_h.add_child(kmh_lbl)

	_gear_lbl = Label.new()
	_gear_lbl.text = "OFF"
	_gear_lbl.add_theme_font_size_override("font_size", 16)
	_gear_lbl.add_theme_color_override("font_color", Color("#facc15"))
	spd_h.add_child(_gear_lbl)

	_engine_btn = _make_btn("START ENGINE", Color("#1e5c10"), Color("#5ee626"), Color("#ecfccb"), Vector2(180, 52), 16)
	_engine_btn.pressed.connect(func(): emit_signal("engine_pressed"))
	center_v.add_child(_engine_btn)

	var bsp2 := Control.new()
	bsp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bsp2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar.add_child(bsp2)

	# Right thumb cluster: Brake & Gas
	var right_h := HBoxContainer.new()
	right_h.alignment = BoxContainer.ALIGNMENT_END
	right_h.add_theme_constant_override("separation", 14)
	right_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar.add_child(right_h)

	right_h.add_child(_make_hold_pad("brake", "BRAKE", Color(0.29, 0.08, 0.08, 0.9), Color("#f87171"), Color("#fecaca"), Vector2(96, 94), 19))
	right_h.add_child(_make_hold_pad("throttle", "GAS", Color(0.14, 0.42, 0.08, 0.92), Color("#5ee626"), Color("#f0fdf4"), Vector2(110, 118), 24))

func _build_title_overlay() -> void:
	_title_panel = ColorRect.new()
	_title_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.color = Color(0.05, 0.07, 0.055, 0.56)
	add_child(_title_panel)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_panel.add_child(center)

	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	center.add_child(v)

	var k := Label.new()
	k.text = "Mission 01 · %s" % MapData.MISSION_TITLE
	k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	k.add_theme_font_size_override("font_size", 16)
	k.add_theme_color_override("font_color", Color("#95e86f"))
	v.add_child(k)

	var title := Label.new()
	title.text = "Gali Escape"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 62)
	title.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(title)

	var sub := Label.new()
	sub.text = MapData.MISSION_SUBTITLE
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 19)
	sub.add_theme_color_override("font_color", Color("#e1e6dd"))
	v.add_child(sub)

	var play_btn := _make_btn("PLAY MISSION", Color("#48c825"), Color("#86efac"), Color("#0d1a0a"), Vector2(240, 62), 22)
	play_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_btn.pressed.connect(func(): emit_signal("start_pressed"))
	v.add_child(play_btn)

	_best_time_lbl = Label.new()
	_best_time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_best_time_lbl.add_theme_font_size_override("font_size", 15)
	_best_time_lbl.add_theme_color_override("font_color", Color("#facc15"))
	v.add_child(_best_time_lbl)

func _build_pause_overlay() -> void:
	_pause_panel = ColorRect.new()
	_pause_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.color = Color(0.05, 0.07, 0.055, 0.72)
	_pause_panel.visible = false
	add_child(_pause_panel)

	var c := CenterContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_panel.add_child(c)

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style_box(Color("#161c17"), Color(1, 1, 1, 0.16), 14, 2))
	c.add_child(card)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	card.add_child(v)

	var h := Label.new()
	h.text = "Paused"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", 34)
	h.add_theme_color_override("font_color", Color.WHITE)
	v.add_child(h)

	_pause_sub = Label.new()
	_pause_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_sub.add_theme_font_size_override("font_size", 15)
	_pause_sub.add_theme_color_override("font_color", Color("#b8c2b3"))
	v.add_child(_pause_sub)

	var res := _make_btn("Resume Ride", Color("#48c825"), Color("#86efac"), Color("#0e190b"), Vector2(240, 50), 18)
	res.pressed.connect(func(): emit_signal("pause_pressed"))
	v.add_child(res)

	var rst := _make_btn("Restart Mission", Color("#232b24"), Color(1, 1, 1, 0.2), Color.WHITE, Vector2(240, 50), 18)
	rst.pressed.connect(func(): emit_signal("restart_pressed"))
	v.add_child(rst)

func _build_result_overlays() -> void:
	# Escaped
	_escaped_panel = ColorRect.new()
	_escaped_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_escaped_panel.color = Color(0.04, 0.08, 0.05, 0.84)
	_escaped_panel.visible = false
	add_child(_escaped_panel)

	var ec := CenterContainer.new()
	ec.set_anchors_preset(Control.PRESET_FULL_RECT)
	_escaped_panel.add_child(ec)

	var ecard := PanelContainer.new()
	ecard.add_theme_stylebox_override("panel", _style_box(Color("#151d16"), Color("#5ee626"), 14, 2))
	ec.add_child(ecard)

	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 12)
	ecard.add_child(ev)

	var eh := Label.new()
	eh.text = "You escaped onto NH-48!"
	eh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eh.add_theme_font_size_override("font_size", 34)
	eh.add_theme_color_override("font_color", Color.WHITE)
	ev.add_child(eh)

	_escaped_stats = Label.new()
	_escaped_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_escaped_stats.add_theme_font_size_override("font_size", 18)
	_escaped_stats.add_theme_color_override("font_color", Color("#facc15"))
	ev.add_child(_escaped_stats)

	var er := _make_btn("Ride Again", Color("#48c825"), Color("#86efac"), Color("#0e190b"), Vector2(220, 52), 18)
	er.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	er.pressed.connect(func(): emit_signal("restart_pressed"))
	ev.add_child(er)

	# Caught
	_caught_panel = ColorRect.new()
	_caught_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caught_panel.color = Color(0.1, 0.04, 0.04, 0.85)
	_caught_panel.visible = false
	add_child(_caught_panel)

	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caught_panel.add_child(cc)

	var ccard := PanelContainer.new()
	ccard.add_theme_stylebox_override("panel", _style_box(Color("#1f1414"), Color("#ef4444"), 14, 2))
	cc.add_child(ccard)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 12)
	ccard.add_child(cv)

	var ch := Label.new()
	ch.text = "Patrol jeep blocked you"
	ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ch.add_theme_font_size_override("font_size", 32)
	ch.add_theme_color_override("font_color", Color.WHITE)
	cv.add_child(ch)

	var cs := Label.new()
	cs.text = "Keep the engine running, dodge stalls, and hit full gas on the highway."
	cs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cs.add_theme_font_size_override("font_size", 15)
	cs.add_theme_color_override("font_color", Color("#e0cece"))
	cv.add_child(cs)

	var cr := _make_btn("Retry Mission", Color("#ef4444"), Color("#fca5a5"), Color.WHITE, Vector2(220, 52), 18)
	cr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cr.pressed.connect(func(): emit_signal("restart_pressed"))
	cv.add_child(cr)

func _fmt_time(sec: float) -> String:
	var m: int = int(sec / 60.0)
	var s: int = int(sec) % 60
	var d: int = int(fmod(sec, 1.0) * 10.0)
	return "%d:%02d.%d" % [m, s, d]

func apply_snapshot(snap: Dictionary) -> void:
	var phase: String = snap["phase"]
	_title_panel.visible = (phase == "title")
	_play_root.visible = (phase == "playing" or phase == "paused")
	_pause_panel.visible = (phase == "paused")
	_escaped_panel.visible = (phase == "escaped")
	_caught_panel.visible = (phase == "caught")

	if snap["best_time"] != null:
		_best_time_lbl.text = "Best escape %s" % _fmt_time(snap["best_time"])
	else:
		_best_time_lbl.text = ""

	if phase == "escaped":
		var best_s: String = _fmt_time(snap["best_time"]) if snap["best_time"] != null else _fmt_time(snap["elapsed"])
		_escaped_stats.text = "Time %s  ·  Best %s  ·  Top %d km/h" % [_fmt_time(snap["elapsed"]), best_s, snap["top_speed"]]

	if phase == "paused":
		_pause_sub.text = "Checkpoint %d/%d · %s" % [snap["cp_index"] + 1, snap["cp_total"], snap["cp_label"]]

	# Flashes
	var s_flash: float = snap["siren_flash"]
	var sc := Color(0.94, 0.27, 0.27, s_flash * 0.22) if snap["siren_side"] == "red" else Color(0.23, 0.51, 0.96, s_flash * 0.22)
	_siren_vignette.color = sc
	_impact_flash.color = Color(0.86, 0.15, 0.15, float(snap["col_flash"]) * 0.25)

	var surf: String = snap["surface"]
	_surface_lbl.text = "Highway" if surf == "highway" else ("Village Lane" if surf == "village" else ("Dirt Track" if surf == "dirt" else "Off-road"))
	_police_lbl.text = "Police %dm" % snap["police_dist"]
	_police_lbl.add_theme_color_override("font_color", Color("#f87171") if snap["police_dist"] < 18 else Color("#facc15"))

	_cp_lbl.text = "%s · %dm" % [snap["cp_label"], snap["cp_dist"]]
	_cp_hint_lbl.text = snap["cp_hint"] if snap["engine_on"] else "Tap Start Engine to ride"
	_cp_arrow_lbl.pivot_offset = _cp_arrow_lbl.size * 0.5
	_cp_arrow_lbl.rotation_degrees = clampf(snap["cp_bearing_deg"], -110.0, 110.0)

	var busted: float = snap["busted_ratio"]
	_busted_wrap.visible = busted > 0.02
	_busted_bar.value = busted * 100.0

	_speed_lbl.text = "%02d" % snap["speed_kmh"]
	_gear_lbl.text = (("N" if snap["gear"] == 0 else "G%d" % snap["gear"]) if snap["engine_on"] else "OFF")

	if snap["engine_on"]:
		_engine_btn.text = "STOP ENGINE"
		_engine_btn.add_theme_stylebox_override("normal", _sb_eng_on)
	elif snap["engine_starting"]:
		_engine_btn.text = "CRANKING..."
		_engine_btn.add_theme_stylebox_override("normal", _sb_eng_crank)
	else:
		_engine_btn.text = "START ENGINE"
		_engine_btn.add_theme_stylebox_override("normal", _sb_eng_off)

	_mute_btn.text = "OFF" if snap["muted"] else "SFX"

	var ind: String = snap["indicator"]
	var blink: bool = snap["blink_on"]
	_ind_l_btn.add_theme_stylebox_override("normal", _sb_ind_on if (ind == "left" and blink) else (_sb_ind_dim if ind == "left" else _sb_ind_off))
	_ind_r_btn.add_theme_stylebox_override("normal", _sb_ind_on if (ind == "right" and blink) else (_sb_ind_dim if ind == "right" else _sb_ind_off))

	_minimap.update_data(snap["px"], snap["pz"], snap["pyaw"], snap["cop_x"], snap["cop_z"], snap["cp_index"], snap["siren_side"])
