class_name SetupSheetUI
extends CanvasLayer

## Live Tamiya-style Pit Setup Sheet.
## Racing class first, then the cars it allows, then the car's setup: wheelbase, tires, motor, gearing, diff oil, springs, shock oil,
## droop, ride height, camber, toe, sway bars, sidewall CA glue, surface, and track.

signal setup_changed(rebuild_car: bool, rebuild_track: bool)
signal closed()
signal calibration_requested()
signal camera_cycle_requested()
signal reset_car_requested()
signal sound_toggle_requested()
signal menu_requested()

const DIFF_OIL_OPTIONS: Array = [
	{"label": "1,000 cSt (Very Open)", "cst": 1000.0, "spool": false},
	{"label": "5,000 cSt (Light Oil)", "cst": 5000.0, "spool": false},
	{"label": "10,000 cSt (Touring Rear, M-07 Front)", "cst": 10000.0, "spool": false},
	{"label": "30,000 cSt (Medium)", "cst": 30000.0, "spool": false},
	{"label": "100,000 cSt (Thick / M-05 Club)", "cst": 100000.0, "spool": false},
	{"label": "300,000 cSt (Heavy)", "cst": 300000.0, "spool": false},
	{"label": "500,000 cSt (Very Heavy)", "cst": 500000.0, "spool": false},
	{"label": "1,000,000 cSt (Diff Putty)", "cst": 1000000.0, "spool": false},
	{"label": "Locked Spool (Solid Axle)", "cst": 2500000.0, "spool": true}
]

const GLUE_STEPS: Array[String] = ["None", "Part way", "Just short of the tread", "To the edge"]
const INSERTS: Array[String] = ["Soft", "Medium", "Hard"]
## Quarters of a tire's width sauced, from the inside edge
const SAUCE_WIDTHS: Array[String] = ["None", "Inner 1/4", "Inner 1/2", "Inner 3/4", "Full"]

const CHOICE_COLORS := {"normal": UiTheme.RAISED, "hover": UiTheme.LIFTED, "pressed": UiTheme.LINE}

var _tracks: Array[Dictionary] = TrackData.list_tracks()
var _cfg: ChassisConfig
var _current_track_id: String = "carcar_a"
var _panel: PanelContainer
var _scroll: ScrollContainer
var _content_vb: VBoxContainer
var pad_hint: Label
var _lbl_summary: Label
var _lbl_notice: Label # What the last class change did to the setup
var _btn_camera: Button
var _btn_sound: Button
var sound: CarSound
var hud: MainHUD
var radio: RadioInput
var _split: BoxContainer
var _quick: HFlowContainer
var _showroom: CarShowroom
var _new_section: bool = false # The next control added starts a section
var _building: bool = false
var records_only: bool = false  # Opened from the main menu for the lap records, and nothing else touched
var _board_open: bool = false # Showing the lap records instead of the setup
var _garage_open: bool = false # Showing the saved cars
var _garage_row: String = ""   # The one that's opened up
var _board_track: String = ""
var _board_class: String = "" # "" = all
var _board_row: int = -1 # The record that's opened up


func _ready() -> void:
	layer = 20
	visible = false
	_build_shell()


## Touch users get no highlight until a pad or keyboard asks for one.
func open_sheet(cfg: ChassisConfig, track_id: String, highlight: bool = true) -> void:
	_cfg = cfg
	_current_track_id = track_id
	_show_notice("")
	records_only = false
	_board_open = false
	_garage_open = false
	visible = true
	_rebuild_controls()
	show_car()
	await get_tree().process_frame # Rows have no size until they are laid out
	if highlight:
		focus_first()
		await get_tree().process_frame
	_scroll.scroll_vertical = 0


func open_records(cfg: ChassisConfig, track_id: String, highlight: bool) -> void:
	open_sheet(cfg, track_id, highlight)
	records_only = true
	_open_board()


func focus_first() -> void:
	_focus_row("board:back" if _board_open else "garage:back" if _garage_open else "class:" + _cfg.class_id)


## Loudness and what is on the screen. These belong to the player, not to the car's setup.
func _add_screen_and_sound() -> void:
	_add_section("7. Sound & Screen")
	_add_slider("Car Sound", 0.0, 100.0, 5.0, sound.car_volume * 100.0, "%", func(v: float):
		sound.set_volumes(v / 100.0, sound.place_volume)
		sound.save_settings()
	)
	_add_slider("Surroundings", 0.0, 100.0, 5.0, sound.place_volume * 100.0, "%", func(v: float):
		sound.set_volumes(sound.car_volume, v / 100.0)
		sound.save_settings()
	)
	_add_checkbox("Show live telemetry (weight, slip, roll) while driving", hud.telemetry_on, func(on: bool): hud.set_telemetry(on))


func set_quick_labels(camera_name: String, sound_on: bool) -> void:
	_btn_camera.text = "View: %s" % camera_name
	_btn_sound.text = "Sound: %s" % ("On" if sound_on else "Off")


## Fits the panel to the screen. The car stands beside the settings, or above them on an upright screen.
func fit(screen: Vector2) -> void:
	var half: float = min(640.0, screen.x * 0.5 - 8.0)
	_panel.offset_left = -half
	_panel.offset_right = half
	var upright: bool = screen.x < screen.y
	_split.vertical = upright
	_quick.alignment = FlowContainer.ALIGNMENT_BEGIN if upright else FlowContainer.ALIGNMENT_END # Above the list, where "up" on a pad finds them
	_showroom.custom_minimum_size = Vector2(0.0, screen.y * 0.24) if upright else Vector2(half * (0.86 if half > 560.0 else 0.72), 0.0)


## Puts the chosen car on the turntable.
func show_car() -> void:
	if visible:
		_showroom.show_car(_cfg)


func close_sheet() -> void:
	visible = false
	closed.emit()


func get_selected_track_id() -> String:
	return _current_track_id


func _build_shell() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.03, 0.07, 0.62)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.05
	_panel.anchor_bottom = 0.95
	_panel.offset_left = -430
	_panel.offset_right = 430
	_panel.add_theme_stylebox_override("panel", UiTheme.menu_box())
	_panel.theme = UiTheme.make()
	add_child(_panel)

	var outer_vb := VBoxContainer.new()
	outer_vb.add_theme_constant_override("separation", 10)
	_panel.add_child(outer_vb)

	# Header
	var hdr := HBoxContainer.new()
	outer_vb.add_child(hdr)
	var title := Label.new()
	title.text = "MRC  Pit Setup"
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 24)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var btn_save := Button.new()
	btn_save.text = "Save"
	btn_save.pressed.connect(func(): _save_car(false))
	hdr.add_child(btn_save)

	var btn_load := Button.new()
	btn_load.text = "Saved Cars"
	btn_load.pressed.connect(_open_garage)
	hdr.add_child(btn_load)

	var btn_close := Button.new()
	btn_close.text = "Drive!"
	btn_close.pressed.connect(func():
		records_only = false
		close_sheet()
	)
	UiTheme.make_primary(btn_close)
	hdr.add_child(btn_close)

	# The buttons at the top of the game screen, for gamepads
	var quick := HFlowContainer.new()
	_quick = quick
	outer_vb.add_child(quick)
	_btn_camera = _add_quick(quick, func(): camera_cycle_requested.emit())
	_btn_sound = _add_quick(quick, func(): sound_toggle_requested.emit())
	_add_quick(quick, func(): reset_car_requested.emit()).text = "Put Car on the Grid"
	_add_quick(quick, func(): calibration_requested.emit()).text = "Radio Cal"
	_add_quick(quick, _open_board).text = "Lap Records"
	_add_quick(quick, func(): menu_requested.emit()).text = "Main Menu"

	_lbl_summary = Label.new()
	_lbl_summary.add_theme_font_size_override("font_size", 13)
	_lbl_summary.add_theme_color_override("font_color", UiTheme.SOFT)
	_lbl_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	outer_vb.add_child(_lbl_summary)

	_lbl_notice = Label.new()
	_lbl_notice.add_theme_font_size_override("font_size", 14)
	_lbl_notice.add_theme_color_override("font_color", UiTheme.ORANGE)
	_lbl_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_notice.visible = false
	outer_vb.add_child(_lbl_notice)

	_split = BoxContainer.new()
	_split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_split.add_theme_constant_override("separation", 14)
	outer_vb.add_child(_split)
	_showroom = CarShowroom.new()
	_split.add_child(_showroom)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true # For gamepads
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_split.add_child(scroll)
	_scroll = scroll
	pad_hint = UiTheme.make_pad_hint()
	outer_vb.add_child(pad_hint)

	_content_vb = VBoxContainer.new()
	_content_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_vb.add_theme_constant_override("separation", 10)
	scroll.add_child(_content_vb)


func _add_quick(row: Control, cb: Callable) -> Button:
	var b := Button.new()
	b.pressed.connect(cb)
	row.add_child(b)
	return b


func _rebuild_controls() -> void:
	if _cfg == null:
		return
	_building = true
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and _content_vb.is_ancestor_of(focused):
		_return_to.call_deferred(str(focused.get_meta("row", "")), _scroll.scroll_vertical)
	elif visible:
		_return_to.call_deferred("", _scroll.scroll_vertical)
	for c in _content_vb.get_children():
		_content_vb.remove_child(c)
		c.queue_free()

	_update_summary()
	if _board_open:
		_build_board()
		_building = false
		return

	if _garage_open:
		_build_garage()
		_building = false
		return

	# --- 1. CLASS & CAR ---
	_add_section("1. Racing Class")
	var class_labels: Dictionary = {}
	for cid in _cfg.class_catalog:
		var info: Dictionary = _cfg.class_catalog[cid]
		class_labels[cid] = "%s\n%s" % [info["title"], info["summary"]]
		if cid != "open":
			class_labels[cid] += ", %d g min" % int(info["min_weight_g"])
	_add_choices("class:", class_labels, _cfg.class_id, 2, func(id: String):
		var changes: Array[String] = _cfg.change_class(id)
		_show_notice("" if changes.is_empty() else "Changed to fit %s: %s." % [_cfg.get_class_rules()["title"], ", ".join(changes)])
		_rebuild_controls()
		setup_changed.emit(true, false)
	)

	var rules: Dictionary = _cfg.get_class_rules()
	_add_section("2. Car")
	var car_labels: Dictionary = {}
	for cid in rules["chassis"]:
		car_labels[cid] = str(_cfg.chassis_catalog[cid]["name"])
	_add_choices("car:", car_labels, _cfg.chassis_id, 3, func(id: String):
		_cfg.apply_chassis_preset(id)
		_show_notice("")
		_rebuild_controls()
		setup_changed.emit(true, false)
	)
	var btn_reset := Button.new()
	btn_reset.text = "Reset to the car's starting setup" if _cfg.class_id == "open" else "Reset to class setup"
	btn_reset.custom_minimum_size = Vector2(0, 40)
	btn_reset.mouse_filter = Control.MOUSE_FILTER_PASS
	btn_reset.set_meta("row", "reset")
	btn_reset.pressed.connect(func():
		_cfg.apply_chassis_preset(_cfg.chassis_id)
		_show_notice("Setup reset.")
		_rebuild_controls()
		setup_changed.emit(true, false)
	)
	_content_vb.add_child(btn_reset)

	# --- 3. TRACK & SURFACE ---
	_add_section("3. Track & Surface")
	var trk_labels: Array[String] = []
	var trk_idx: int = 0
	for i in range(_tracks.size()):
		trk_labels.append(_tracks[i]["label"])
		if _tracks[i]["id"] == _current_track_id:
			trk_idx = i
	_add_dropdown("Circuit Layout", trk_labels, trk_idx, func(idx: int):
		_current_track_id = _tracks[idx]["id"]
		setup_changed.emit(false, true)
		_rebuild_controls() # The track brings its own surface, and a dirt lot its own class
	)
	var credit := Label.new() # The map data's license asks for this
	credit.text = "Flowing Carpet and Flowing Asphalt lines: © OpenStreetMap contributors (openstreetmap.org/copyright)"
	credit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credit.add_theme_font_size_override("font_size", 12)
	credit.add_theme_color_override("font_color", UiTheme.SOFT)
	_content_vb.add_child(credit)

	# Dirt belongs to the dirt lots, and the other surfaces to the flat ones
	var surf_ids: Array = _cfg.surface_catalog.keys().filter(func(s): return _cfg.surface_catalog[s].has("loose") == _cfg.surface_data.has("loose"))
	var surf_labels: Array[String] = []
	var surf_idx: int = 0
	for i in range(surf_ids.size()):
		var sid: String = surf_ids[i]
		surf_labels.append(str(_cfg.surface_catalog.get(sid, {}).get("name", sid)))
		if sid == _cfg.surface_id:
			surf_idx = i
	_add_dropdown("Track Surface", surf_labels, surf_idx, func(idx: int):
		_cfg.apply_surface_preset(surf_ids[idx])
		_update_summary()
		setup_changed.emit(false, true)
	)

	# --- 4. WHEELBASE, WEIGHT, BODY & TIRES ---
	_add_section("4. Wheelbase, Weight, Body & Tires")
	var wb_labels: Array[String] = []
	var wb_idx: int = 0
	for i in range(_cfg.wheelbase_options_mm.size()):
		wb_labels.append(str(_cfg.wheelbase_labels[i]))
		if abs(float(_cfg.wheelbase_options_mm[i]) - _cfg.wheelbase_mm) < 1.0:
			wb_idx = i
	_add_dropdown("Wheelbase", wb_labels, wb_idx, func(idx: int):
		_cfg.wheelbase_mm = float(_cfg.wheelbase_options_mm[idx])
		_update_summary()
		setup_changed.emit(true, false)
	)

	_add_slider("Car Weight" + _limit("min %d g" % roundi(_cfg.get_min_mass_kg() * 1000.0)), _cfg.get_min_mass_kg() * 1000.0, _cfg.get_setup_limit("mass_kg", 1.5) * 1000.0, 10.0, _cfg.mass_kg * 1000.0, " g", func(v: float):
		_cfg.mass_kg = v * 0.001
		setup_changed.emit(false, false)
	)
	# Moves the CG between the axles, so the car model is rebuilt around it
	_add_slider("Front Weight (battery, ballast)", 30.0, 70.0, 0.5, _cfg.front_weight_bias * 100.0, " %", func(v: float):
		_cfg.front_weight_bias = v * 0.01
		setup_changed.emit(true, false)
	)

	var bodies: Array = _cfg.get_legal_bodies()
	var body_labels: Array[String] = []
	var body_idx: int = 0
	for i in range(bodies.size()):
		var bid: String = bodies[i]
		body_labels.append(BodyBuilder.get_body_label(bid))
		if bid == _cfg.body_style:
			body_idx = i
	_add_dropdown("Body Shell", body_labels, body_idx, func(idx: int):
		_cfg.apply_body(bodies[idx])
		_rebuild_controls()
		setup_changed.emit(true, false)
	)

	var paint_labels: Array[String] = []
	var paint_idx: int = 0
	for i in range(BodyBuilder.PAINT_ORDER.size()):
		var pid: String = BodyBuilder.PAINT_ORDER[i]
		paint_labels.append(str(BodyBuilder.PAINT_COLORS[pid]["name"]))
		if pid == _cfg.body_color_id:
			paint_idx = i
	var custom_paint: bool = _cfg.body_color_id.begins_with("#")
	paint_labels.append("Custom colour...")
	if custom_paint:
		paint_idx = paint_labels.size() - 1
	_add_dropdown("Body Paint", paint_labels, paint_idx, func(idx: int):
		if idx < BodyBuilder.PAINT_ORDER.size():
			_cfg.body_color_id = BodyBuilder.PAINT_ORDER[idx]
		else: # Start from the current paint
			_cfg.body_color_id = "#" + (BodyBuilder.get_paint(_cfg.body_color_id)["main"] as Color).to_html(false)
			_cfg.body_trim_color = ""
		_rebuild_controls()
		setup_changed.emit(true, false)
	)
	if custom_paint:
		var paint: Dictionary = BodyBuilder.get_paint(_cfg.body_color_id, _cfg.body_trim_color)
		var pickers: Array[ColorPickerButton] = []
		pickers.append(_add_color_picker("Main Colour", paint["main"], func(c: Color):
			_cfg.body_color_id = "#" + c.to_html(false)
			pickers[1].color = BodyBuilder.get_paint(_cfg.body_color_id, _cfg.body_trim_color)["accent"] # Follows until it's chosen
			setup_changed.emit(true, false)
		))
		pickers.append(_add_color_picker("Trim Colour", paint["accent"], func(c: Color):
			_cfg.body_trim_color = "#" + c.to_html(false)
			setup_changed.emit(true, false)
		))

	for is_front in [true, false]:
		var tire_ids: Array = _cfg.get_legal_tires(is_front)
		var tire_labels: Array[String] = []
		for tid in tire_ids:
			tire_labels.append(str(_cfg.tire_catalog[tid]["name"]))
		_add_dropdown("Front Tires" if is_front else "Rear Tires", tire_labels, tire_ids.find(_cfg.front_tire_id if is_front else _cfg.rear_tire_id), func(idx: int):
			if is_front:
				_cfg.apply_front_tire_preset(tire_ids[idx])
			else:
				_cfg.apply_rear_tire_preset(tire_ids[idx])
			_rebuild_controls()
			setup_changed.emit(true, false)
		)
	if _cfg.uses_tire_prep():
		_add_slider("Tire Sauce (how well it works)", 0.0, 100.0, 5.0, _cfg.tire_sauce * 100.0, " %", func(v: float):
			_cfg.tire_sauce = v * 0.01
			setup_changed.emit(false, false)
		)
		_add_dropdown("Front Sauce Width", SAUCE_WIDTHS, roundi(_cfg.sauce_front_width * 4.0), func(idx: int):
			_cfg.sauce_front_width = idx * 0.25
			setup_changed.emit(false, false)
		)
		_add_dropdown("Rear Sauce Width", SAUCE_WIDTHS, roundi(_cfg.sauce_rear_width * 4.0), func(idx: int):
			_cfg.sauce_rear_width = idx * 0.25
			setup_changed.emit(false, false)
		)
		_add_help("In a corner the outside front tire leans on its outer edge, so a dry outer edge pushes more and rolls less. Less on the rear lets the tail come around more.")
		_add_dropdown("Front Sidewall Glue", GLUE_STEPS, roundi(_cfg.front_glue), func(idx: int):
			_cfg.front_glue = idx
			setup_changed.emit(false, false)
		)
		_add_help("How far up the outside of the front sidewalls the glue goes. More glue means less rolling, but more push.")
	if _cfg.has_inserts(true) or _cfg.has_inserts(false):
		for is_front in [true, false]:
			if not _cfg.has_inserts(is_front):
				continue
			_add_dropdown("Front Insert" if is_front else "Rear Insert", INSERTS, roundi(_cfg.front_insert if is_front else _cfg.rear_insert), func(idx: int):
				if is_front:
					_cfg.front_insert = idx
				else:
					_cfg.rear_insert = idx
				setup_changed.emit(false, false)
			)
		_add_help("A softer insert grips a little more, but lets the tire fold over sooner. A harder one is the reverse.")

	# --- 5. MOTOR, GEARING, DIFF & ESC ---
	_add_section("5. Motor Class, Gearing, Diff & ESC")
	var mot_ids: Array = rules["motors"]
	var mot_labels: Array[String] = []
	var mot_idx: int = 0
	for i in range(mot_ids.size()):
		var mid: String = mot_ids[i]
		mot_labels.append(str(_cfg.motor_catalog.get(mid, {}).get("name", mid)))
		if mid == _cfg.motor_id:
			mot_idx = i
	_add_dropdown("Motor Class", mot_labels, mot_idx, func(idx: int):
		_cfg.apply_motor_preset(mot_ids[idx])
		_rebuild_controls()
		setup_changed.emit(false, false)
	)

	var pinions: Array = _cfg.get_legal_pinions()
	var pin_labels: Array[String] = []
	var pin_idx: int = 0
	for i in range(pinions.size()):
		var p: int = int(pinions[i])
		var fdr: float = _cfg.internal_gear_numerator / float(p)
		pin_labels.append("%dT Pinion  (FDR %.2f:1)" % [p, fdr])
		if p == _cfg.pinion_teeth:
			pin_idx = i
	_add_dropdown("Pinion / FDR" + _limit("max %dT" % int(pinions.max())), pin_labels, pin_idx, func(idx: int):
		_cfg.pinion_teeth = int(pinions[idx])
		_update_summary()
		setup_changed.emit(false, false)
	)

	if _cfg.drivetrain == "AWD":
		_add_diff_dropdown("Front Diff / Spool", _cfg.front_diff_oil_cst, _cfg.front_diff_spool, func(cst: float, spool: bool):
			_cfg.front_diff_oil_cst = cst
			_cfg.front_diff_spool = spool
		)
	_add_diff_dropdown("Front Differential" if _cfg.drivetrain == "FWD" else "Rear Differential", _cfg.diff_oil_cst, _cfg.diff_spool, func(cst: float, spool: bool):
		_cfg.diff_oil_cst = cst
		_cfg.diff_spool = spool
	)

	_add_slider("ESC Drag Brake", 0.0, 40.0, 1.0, _cfg.esc_drag_brake * 100.0, "%", func(v: float):
		_cfg.esc_drag_brake = v * 0.01
		setup_changed.emit(false, false)
	)
	_add_slider("ESC Brake Strength", 10.0, 100.0, 5.0, _cfg.esc_brake_strength * 100.0, "%", func(v: float):
		_cfg.esc_brake_strength = v * 0.01
		setup_changed.emit(false, false)
	)
	_add_slider("ESC Punch", 30.0, 100.0, 5.0, _cfg.esc_punch * 100.0, "%", func(v: float):
		_cfg.esc_punch = v * 0.01
		setup_changed.emit(false, false)
	)
	_add_slider("Servo Speed", 0.06, 0.14, 0.01, _cfg.servo_speed_s60, "s/60°", func(v: float):
		_cfg.servo_speed_s60 = v
		setup_changed.emit(false, false)
	)
	var throw_help: Array[Label] = []
	_add_slider("Steering Throw", 50.0, 100.0, 5.0, _cfg.steering_throw * 100.0, "%", func(v: float):
		_cfg.steering_throw = v * 0.01
		throw_help[0].text = _describe_throw()
		setup_changed.emit(false, false)
	)
	throw_help.append(_add_help(_describe_throw()))
	_add_checkbox("Allow ESC Reverse (off = Race Mode: Forward / Brake only)", _cfg.esc_reverse_enabled, func(on: bool):
		_cfg.esc_reverse_enabled = on
		setup_changed.emit(false, false)
	)

	# --- 6. SUSPENSION & ALIGNMENT ---
	_add_section("6. Suspension, Springs, Droop & Geometry")
	_add_spring_dropdown("Front Springs", "front", "front_spring")
	_add_spring_dropdown("Centre Spring (Rear Pod)" if _cfg.is_formula else "Rear Springs", "rear", "rear_spring")
	if _cfg.has_side_springs():
		_add_spring_dropdown("Side Springs (Rear Pod)", "side", "side_spring")
		_add_slider("Side Damper Tubes", 5000.0, 30000.0, 1000.0, _cfg.side_tube_cst, " cSt", func(v: float):
			_cfg.side_tube_cst = v
			setup_changed.emit(false, false)
		)

	_add_slider("Front Shock Oil", 200.0, 600.0, 25.0, _cfg.shock_oil_front_cst, " cSt", func(v: float):
		_cfg.shock_oil_front_cst = v
		setup_changed.emit(false, false)
	)
	_add_slider("Centre Shock Oil" if _cfg.is_formula else "Rear Shock Oil", 200.0, 600.0, 25.0, _cfg.shock_oil_rear_cst, " cSt", func(v: float):
		_cfg.shock_oil_rear_cst = v
		setup_changed.emit(false, false)
	)
	_add_slider("Front Ride Height" + _limit("min %.0f mm" % _cfg.get_min_ride_height_mm()), _cfg.get_min_ride_height_mm(), _cfg.get_setup_limit("default_ride_height_front_mm", 7.5), 0.5, _cfg.ride_height_front_mm, " mm", func(v: float):
		_cfg.ride_height_front_mm = v
		setup_changed.emit(true, false)
	)
	_add_slider("Rear Ride Height" + _limit("min %.0f mm" % _cfg.get_min_ride_height_mm()), _cfg.get_min_ride_height_mm(), _cfg.get_setup_limit("default_ride_height_rear_mm", 7.5), 0.5, _cfg.ride_height_rear_mm, " mm", func(v: float):
		_cfg.ride_height_rear_mm = v
		setup_changed.emit(true, false)
	)
	_add_slider("Front Droop (Downstop)", 1.0, _cfg.get_setup_limit("default_droop_front_mm", 5.0), 0.5, _cfg.droop_front_mm, " mm", func(v: float):
		_cfg.droop_front_mm = v
		setup_changed.emit(false, false)
	)
	_add_slider("Rear Droop (Downstop)", 1.0, _cfg.get_setup_limit("default_droop_rear_mm", 5.0), 0.5, _cfg.droop_rear_mm, " mm", func(v: float):
		_cfg.droop_rear_mm = v
		setup_changed.emit(false, false)
	)
	_add_slider("Front Camber", -3.0, 0.0, 0.5, _cfg.camber_front_deg, "°", func(v: float):
		_cfg.camber_front_deg = v
		setup_changed.emit(false, false)
	)
	if not _cfg.is_formula: # Rigid rear axle
		_add_slider("Rear Camber", -3.0, 0.0, 0.5, _cfg.camber_rear_deg, "°", func(v: float):
			_cfg.camber_rear_deg = v
			setup_changed.emit(false, false)
		)
	if _cfg.is_formula:
		_add_slider("Caster", 0.0, 10.5, 0.5, _cfg.caster_deg, "°", func(v: float):
			_cfg.caster_deg = v
			setup_changed.emit(false, false)
		)
	_add_slider("Front Toe (- = Toe-Out)", -2.0, 1.0, 0.5, _cfg.toe_front_deg, "°", func(v: float):
		_cfg.toe_front_deg = v
		setup_changed.emit(false, false)
	)
	if not _cfg.is_formula: # Rigid rear axle
		_add_slider("Rear Toe-In", 0.0, 3.5, 0.5, _cfg.toe_rear_deg, "°", func(v: float):
			_cfg.toe_rear_deg = v
			setup_changed.emit(false, false)
		)
	if not _cfg.is_formula:
		_add_slider("Front Sway Bar", 0.0, 100.0, 10.0, _cfg.swaybar_front * 100.0, "%", func(v: float):
			_cfg.swaybar_front = v * 0.01
			setup_changed.emit(false, false)
		)
		_add_slider("Rear Sway Bar", 0.0, 100.0, 10.0, _cfg.swaybar_rear * 100.0, "%", func(v: float):
			_cfg.swaybar_rear = v * 0.01
			setup_changed.emit(false, false)
		)

	_add_screen_and_sound()
	_building = false


func _open_board() -> void:
	_garage_open = false
	_board_open = true
	_board_track = _current_track_id
	_board_class = ""
	_board_row = -1
	_show_notice("")
	_rebuild_controls()
	_to_top()


## Leaves the lap records or the saved cars. False if neither was open.
func go_back() -> bool:
	if _garage_open:
		_garage_open = false
		_rebuild_controls()
		_to_top()
		return true
	if not _board_open:
		return false
	if records_only:
		close_sheet()
		return true
	_board_open = false
	_rebuild_controls()
	_to_top()
	return true


func _to_top() -> void:
	for _i in range(2): # After the rebuilt sheet has put itself back where it was
		await get_tree().process_frame
	_scroll.scroll_vertical = 0
	focus_first()


## The quickest clean laps on one track.
func _build_board() -> void:
	_add_section("Lap Records")
	_add_wide_button("Back to the Main Menu" if records_only else "Back to Pit Setup", "board:back", go_back)
	var names: Array[String] = []
	var at: int = 0
	for i in range(_tracks.size()):
		names.append(_tracks[i]["label"])
		if _tracks[i]["id"] == _board_track:
			at = i
	_add_dropdown("Track", names, at, func(idx: int):
		_board_track = _tracks[idx]["id"]
		_board_row = -1
		_rebuild_controls()
	)
	var classes: Array = [""] + _cfg.class_catalog.keys()
	var titles: Array[String] = ["All classes"]
	for id in _cfg.class_catalog:
		titles.append(str(_cfg.class_catalog[id]["title"]))
	_add_dropdown("Class", titles, classes.find(_board_class), func(idx: int):
		_board_class = classes[idx]
		_board_row = -1
		_rebuild_controls()
	)
	var board: Array = LapRecords.get_board(_board_track, _board_class)
	if board.is_empty():
		_add_help("No laps yet. Each car's best clean lap is kept here, on this device only.")
		return
	for i in range(board.size()):
		var lap: Dictionary = board[i]
		var car: String = str(_cfg.chassis_catalog.get(lap["chassis"], {}).get("name", lap["chassis"]))
		var b: Button = _add_wide_button("%d.  %s   %s   %s\n%s  |  %s  |  %s  |  v%s" % [i + 1, LapTimer.format_time(lap["time"]),
			"quickest" if i == 0 else "+%.3f" % (lap["time"] - board[0]["time"]), car,
			_cfg.class_catalog.get(lap["class"], {}).get("title", lap["class"]), _cfg.motor_catalog.get(lap["motor"], {}).get("name", lap["motor"]),
			lap.get("date", ""), lap["version"]], "board:%d" % i, func():
				_board_row = -1 if _board_row == i else i
				_rebuild_controls()
		)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 14)
		if lap["version"] != LapRecords.get_version():
			b.modulate = Color(1, 1, 1, 0.65)
		if _board_row == i:
			_add_help(_describe(lap["setup"]))
			_add_wide_button("Use this setup on this track", "board:use", func(): _use_record(lap))
	_add_help("Best clean lap for each car, on this device only. Laps with a reset, a marshal's help, a setup change or a cut across the grass don't count. Times from other versions of the game are dimmed: the cars drove differently.")


## The parts of a setup that matter most to a lap time.
func _describe(setup: Dictionary) -> String:
	var parts: Array[String] = [
		str(_cfg.surface_catalog.get(setup.get("surface_id", ""), {}).get("name", "")),
		"%d g" % roundi(float(setup.get("mass_kg", 0.0)) * 1000.0),
		"%dT pinion" % int(setup.get("pinion_teeth", 0)),
		"front %s" % _cfg.tire_catalog.get(setup.get("front_tire_id", ""), {}).get("name", "?"),
		"rear %s" % _cfg.tire_catalog.get(setup.get("rear_tire_id", ""), {}).get("name", "?"),
		"sauce %d%%" % roundi(float(setup.get("tire_sauce", 0.0)) * 100.0)]
	return "  |  ".join(parts.filter(func(p): return p != ""))


func _use_record(lap: Dictionary) -> void:
	records_only = false
	_board_open = false
	if _current_track_id != _board_track: # First, because a dirt lot changes the car
		_current_track_id = _board_track
		setup_changed.emit(false, true)
	_cfg.from_setup_dict(lap["setup"])
	_rebuild_controls()
	setup_changed.emit(true, true)
	_show_notice("Setup from the %s lap." % LapTimer.format_time(lap["time"]))
	_to_top()


func _add_wide_button(text: String, row: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.custom_minimum_size = Vector2(0, 54 if "\n" in text else 40)
	b.mouse_filter = Control.MOUSE_FILTER_PASS # Lets a drag that starts on a button scroll the sheet
	b.set_meta("row", row)
	b.pressed.connect(cb)
	_content_vb.add_child(b)
	_mark(b)
	return b


func _describe_throw() -> String:
	var text: String = "How far full steering turns the front wheels. At speed, more than about 70% mostly slides the front."
	if radio != null and radio.steer_dual_rate < 0.995:
		text += " Your Dual Rate in Radio Cal is %d%%, so full steering gives %d%% of the lock." % [roundi(radio.steer_dual_rate * 100.0), roundi(radio.steer_dual_rate * _cfg.steering_throw * 100.0)]
	return text


func _add_spring_dropdown(label_text: String, which: String, field: String) -> void:
	var options: Array = _cfg.get_spring_options(which)
	var labels: Array[String] = []
	var chosen: int = 0
	for i in range(options.size()):
		labels.append(options[i][1])
		if options[i][0] == _cfg.get(field):
			chosen = i
	_add_dropdown(label_text, labels, chosen, func(idx: int):
		_cfg.set(field, options[idx][0])
		setup_changed.emit(false, false)
	)


func _update_summary() -> void:
	if _cfg == null or _lbl_summary == null:
		return
	_lbl_summary.text = "%s  |  WB: %d mm  |  CG: %.1f mm  |  FDR: %.2f:1  |  Est. Top Speed: %.1f km/h" % [
		_cfg.chassis_name,
		int(_cfg.wheelbase_mm),
		_cfg.get_cg_height_m() * 1000.0,
		_cfg.get_fdr(),
		_cfg.get_theoretical_top_speed_kmh()
	]


func _save_car(as_new: bool) -> void:
	if _cfg == null:
		return
	var name: String = SavedCars.save(_cfg, as_new)
	_garage_row = name
	if _garage_open:
		_rebuild_controls()
	_show_notice("Saved as \"%s\". It's under Saved Cars, and on the Race page for its class." % name)


func _open_garage() -> void:
	_board_open = false
	records_only = false
	_garage_open = true
	_garage_row = SavedCars.current
	_show_notice("")
	_rebuild_controls()
	_to_top()


func _build_garage() -> void:
	_add_section("Saved Cars")
	_add_wide_button("Back to Pit Setup", "garage:back", go_back)
	_add_wide_button("Save the car you have now as a new one", "garage:new", func(): _save_car(true))
	var cars: Array = SavedCars.get_all()
	if cars.is_empty():
		_add_help("None yet. They are kept on this device only.")
	for c in cars:
		var name: String = c["name"]
		var setup: Dictionary = c["setup"]
		var b: Button = _add_wide_button("%s\n%s  |  %s" % [name, _cfg.chassis_catalog.get(setup.get("chassis_id", ""), {}).get("name", "?"),
			_cfg.class_catalog.get(setup.get("class_id", "open"), {}).get("title", "?")], "garage:" + name, func():
				_garage_row = "" if _garage_row == name else name
				_rebuild_controls()
		)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if _garage_row != name:
			continue
		_add_help(_describe(setup))
		_add_wide_button("Use this car", "garage:use", func(): _use_saved(c))
		var edit := LineEdit.new()
		edit.text = name
		edit.max_length = 40
		edit.custom_minimum_size = Vector2(0, 40)
		edit.set_meta("row", "garage:name")
		edit.text_submitted.connect(func(to: String): _rename_car(name, to))
		_content_vb.add_child(edit)
		_mark(edit)
		_add_wide_button("Rename to the name above", "garage:rename", func(): _rename_car(name, edit.text))
		_add_wide_button("Delete", "garage:delete", func():
			var sure: Button = _content_vb.find_children("*", "Button", true, false).filter(func(x): return x.get_meta("row", "") == "garage:delete")[0]
			if sure.text == "Delete":
				sure.text = "Delete for good? Press again"
				return
			SavedCars.remove(name)
			_garage_row = ""
			_rebuild_controls()
			_show_notice("Deleted \"%s\"." % name)
		)


func _rename_car(name: String, to: String) -> void:
	if not SavedCars.rename(name, to):
		_show_notice("That name is empty or already used.")
		return
	_garage_row = to.strip_edges().left(40)
	_rebuild_controls()
	_show_notice("Renamed.")


func _use_saved(car: Dictionary) -> void:
	_garage_open = false
	_cfg.from_setup_dict(car["setup"])
	SavedCars.current = car["name"]
	_rebuild_controls()
	setup_changed.emit(true, true)
	_show_notice("You have \"%s\"." % car["name"])
	_to_top()


## A class limit to show beside the setting it affects.
func _limit(text: String) -> String:
	return "" if _cfg.class_id == "open" else " (%s)" % text


func _show_notice(text: String) -> void:
	_lbl_notice.text = text
	_lbl_notice.visible = text != ""


## After the sheet is rebuilt: back to the same place, with the same row picked.
func _return_to(row: String, scrolled: int) -> void:
	await get_tree().process_frame # Rows have no size until they are laid out
	_scroll.scroll_vertical = scrolled
	_focus_row(row)


## Moves focus to a row by its name, so gamepad users keep their place when the sheet is rebuilt.
func _focus_row(row: String) -> void:
	for c in _content_vb.find_children("*", "Control", true, false):
		if str(c.get_meta("row", "")) == row and row != "" and c.focus_mode != Control.FOCUS_NONE:
			c.grab_focus()
			return


## A grid of buttons with one picked. Labels are by id; rows are named prefix + id.
func _add_choices(prefix: String, labels: Dictionary, selected: String, columns: int, cb: Callable) -> void:
	var grid := GridContainer.new()
	grid.columns = columns if _panel.offset_right - _panel.offset_left > 600.0 else columns - 1
	_content_vb.add_child(grid)
	var group := ButtonGroup.new()
	for id in labels:
		var b := Button.new()
		b.text = labels[id]
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = id == selected
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 66 if "\n" in b.text else 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.size_flags_vertical = Control.SIZE_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS # Lets a drag that starts on a button scroll the sheet
		b.add_theme_font_size_override("font_size", 14)
		for state in CHOICE_COLORS:
			var sb: StyleBoxFlat = UiTheme.box(CHOICE_COLORS[state], 6, Vector2(10, 6))
			if state == "pressed": # The one in use
				sb.border_color = UiTheme.ORANGE
				sb.border_width_left = 5
			b.add_theme_stylebox_override(state, sb)
		b.set_meta("row", prefix + id)
		b.pressed.connect(func():
			if id != selected:
				cb.call(id)
		)
		grid.add_child(b)
		_mark(b)


func _add_section(title_text: String) -> void:
	var sep := HSeparator.new()
	_content_vb.add_child(sep)
	var l := Label.new()
	l.text = title_text
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", UiTheme.ORANGE)
	_content_vb.add_child(l)
	_new_section = true


func _mark(c: Control) -> void:
	if _new_section:
		c.set_meta("section", true)
		_new_section = false


func _add_help(text: String) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.modulate = Color(1, 1, 1, 0.65)
	_content_vb.add_child(lbl)
	return lbl


func _add_dropdown(label_text: String, items: Array[String], selected_idx: int, cb: Callable) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_content_vb.add_child(hb)

	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(220, 26)
	hb.add_child(l)

	if items.size() == 1: # Nothing to choose
		var only := Label.new()
		only.text = items[0]
		only.clip_text = true
		only.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_child(only)
		return

	var ob := OptionButton.new()
	ob.set_meta("row", label_text)
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.fit_to_longest_item = false
	ob.clip_text = true
	for it in items:
		ob.add_item(it)
	ob.selected = clamp(selected_idx, 0, max(items.size() - 1, 0))
	ob.item_selected.connect(func(idx: int):
		if not _building:
			cb.call(idx)
	)
	hb.add_child(ob)
	_mark(ob)


func _add_diff_dropdown(label_text: String, oil_cst: float, spool: bool, apply: Callable) -> void:
	var labels: Array[String] = []
	var selected: int = 0
	var best_err: float = INF
	for i in range(DIFF_OIL_OPTIONS.size()):
		var option: Dictionary = DIFF_OIL_OPTIONS[i]
		labels.append(option["label"])
		if bool(option["spool"]) == spool and abs(float(option["cst"]) - oil_cst) < best_err:
			best_err = abs(float(option["cst"]) - oil_cst)
			selected = i
	_add_dropdown(label_text, labels, selected, func(idx: int):
		apply.call(float(DIFF_OIL_OPTIONS[idx]["cst"]), bool(DIFF_OIL_OPTIONS[idx]["spool"]))
		_update_summary()
		setup_changed.emit(false, false)
	)


func _add_slider(label_text: String, mn: float, mx: float, step_val: float, current: float, suffix: String, cb: Callable) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_content_vb.add_child(hb)

	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(220, 26)
	hb.add_child(l)

	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step_val
	sl.value = current
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.set_meta("row", label_text)
	hb.add_child(sl)
	_mark(sl)
	UiTheme.outline_row(hb, sl)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(85, 26)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.text = ("%.2f%s" if step_val < 0.1 else ("%.1f%s" if step_val < 1.0 else "%.0f%s")) % [current, suffix]
	hb.add_child(val_lbl)

	sl.value_changed.connect(func(v: float):
		val_lbl.text = ("%.2f%s" if step_val < 0.1 else ("%.1f%s" if step_val < 1.0 else "%.0f%s")) % [v, suffix]
		if not _building:
			cb.call(v)
	)


func _add_color_picker(label_text: String, current: Color, cb: Callable) -> ColorPickerButton:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_content_vb.add_child(hb)

	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(220, 32)
	hb.add_child(l)

	var picker := ColorPickerButton.new()
	picker.color = current
	picker.edit_alpha = false
	picker.custom_minimum_size = Vector2(0, 32)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	picker.color_changed.connect(cb)
	picker.set_meta("row", label_text)
	hb.add_child(picker)
	return picker


func _add_checkbox(label_text: String, checked: bool, cb: Callable) -> void:
	var cb_node := CheckBox.new()
	cb_node.text = label_text
	cb_node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cb_node.button_pressed = checked
	cb_node.toggled.connect(func(on: bool):
		if not _building:
			cb.call(on)
	)
	_content_vb.add_child(cb_node)
