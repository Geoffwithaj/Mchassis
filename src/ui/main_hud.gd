class_name MainHUD
extends CanvasLayer

## Live RC driving HUD: lap timer, speed/telemetry card, input monitor, quick buttons,
## traction-roll/marshal alerts, and optional Android touch controls.

signal setup_requested()
signal calibration_requested()
signal camera_cycle_requested()
signal reset_car_requested()
signal sound_toggle_requested()

var _lbl_lap: Label
var _lbl_last_best: Label
var _lbl_car_badge: Label
var _lbl_speed: Label
var _lbl_telemetry: Label
var _lbl_alert: Label
var _lbl_controls_hint: Label
var _btn_cam: Button
var _btn_sound: Button

var _bar_steer: ProgressBar
var _bar_throttle: ProgressBar
var _bar_brake: ProgressBar

# Optional Android on-screen touch controls
var _touch_container: Control
var _touch_steer_slider: HSlider
var _touch_throttle_slider: VSlider
var touch_controls_enabled: bool = false

var _alert_timer: float = 0.0

const TEXT_REFRESH_SECONDS := 0.05 # Digits are unreadable any faster, and re-laying out text every frame is costly
var _text_timer: float = 0.0


func _ready() -> void:
	layer = 10
	_build_ui()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- Top-Left: Lap Timer & Active Spec Badge ---
	var tl_panel := _make_panel()
	tl_panel.position = Vector2(14, 14)
	tl_panel.custom_minimum_size = Vector2(310, 108)
	root.add_child(tl_panel)

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 4)
	tl_panel.add_child(tl_vb)

	_lbl_car_badge = Label.new()
	_lbl_car_badge.add_theme_font_size_override("font_size", 13)
	_lbl_car_badge.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	tl_vb.add_child(_lbl_car_badge)

	_lbl_lap = Label.new()
	_lbl_lap.text = "LAP 0   --:--.---"
	_lbl_lap.add_theme_font_size_override("font_size", 24)
	_lbl_lap.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82))
	tl_vb.add_child(_lbl_lap)

	_lbl_last_best = Label.new()
	_lbl_last_best.text = "LAST --:--.---   |   BEST --:--.---"
	_lbl_last_best.add_theme_font_size_override("font_size", 13)
	_lbl_last_best.add_theme_color_override("font_color", Color(0.78, 0.82, 0.88))
	tl_vb.add_child(_lbl_last_best)

	# --- Top-Right: Quick Action Bar ---
	var tr_hb := HBoxContainer.new()
	tr_hb.anchor_left = 1.0
	tr_hb.anchor_right = 1.0
	tr_hb.offset_left = -640
	tr_hb.offset_top = 14
	tr_hb.offset_right = -14
	tr_hb.offset_bottom = 54
	tr_hb.alignment = BoxContainer.ALIGNMENT_END
	tr_hb.add_theme_constant_override("separation", 6)
	root.add_child(tr_hb)

	var btn_setup := _make_btn("Pit Setup [Tab]", func(): setup_requested.emit())
	var btn_cal := _make_btn("Radio Cal", func(): calibration_requested.emit())
	_btn_cam = _make_btn("Cam: Stand [C]", func(): camera_cycle_requested.emit())
	var btn_reset := _make_btn("Reset [R]", func(): reset_car_requested.emit())
	_btn_sound = _make_btn("Sound: ON", func(): sound_toggle_requested.emit())
	for b in [btn_setup, btn_cal, _btn_cam, btn_reset, _btn_sound]:
		tr_hb.add_child(b)

	# --- Center-Top Alert Banner (New Best Lap / Traction Roll / Marshal) ---
	_lbl_alert = Label.new()
	_lbl_alert.anchor_left = 0.5
	_lbl_alert.anchor_right = 0.5
	_lbl_alert.offset_left = -220
	_lbl_alert.offset_right = 220
	_lbl_alert.offset_top = 66
	_lbl_alert.offset_bottom = 104
	_lbl_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_alert.add_theme_font_size_override("font_size", 22)
	_lbl_alert.add_theme_color_override("font_color", Color(1.0, 0.78, 0.15))
	_lbl_alert.visible = false
	root.add_child(_lbl_alert)

	# --- Bottom-Left: Live Engineering Telemetry ---
	var bl_panel := _make_panel()
	bl_panel.anchor_top = 1.0
	bl_panel.anchor_bottom = 1.0
	bl_panel.offset_left = 14
	bl_panel.offset_top = -152
	bl_panel.offset_right = 344
	bl_panel.offset_bottom = -14
	root.add_child(bl_panel)

	var bl_vb := VBoxContainer.new()
	bl_vb.add_theme_constant_override("separation", 3)
	bl_panel.add_child(bl_vb)

	_lbl_speed = Label.new()
	_lbl_speed.text = "0.0 km/h   |   0 RPM"
	_lbl_speed.add_theme_font_size_override("font_size", 20)
	_lbl_speed.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	bl_vb.add_child(_lbl_speed)

	_lbl_telemetry = Label.new()
	_lbl_telemetry.add_theme_font_size_override("font_size", 12)
	_lbl_telemetry.add_theme_color_override("font_color", Color(0.80, 0.85, 0.90))
	bl_vb.add_child(_lbl_telemetry)

	# --- Bottom-Right: Live Radio Input Bars ---
	var br_panel := _make_panel()
	br_panel.anchor_left = 1.0
	br_panel.anchor_top = 1.0
	br_panel.anchor_right = 1.0
	br_panel.anchor_bottom = 1.0
	br_panel.offset_left = -270
	br_panel.offset_top = -124
	br_panel.offset_right = -14
	br_panel.offset_bottom = -14
	root.add_child(br_panel)

	var br_vb := VBoxContainer.new()
	br_vb.add_theme_constant_override("separation", 4)
	br_panel.add_child(br_vb)

	_lbl_controls_hint = Label.new()
	_lbl_controls_hint.text = "Input: Keyboard (WASD/Arrows)"
	_lbl_controls_hint.add_theme_font_size_override("font_size", 12)
	_lbl_controls_hint.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0))
	br_vb.add_child(_lbl_controls_hint)

	_bar_steer = _add_labeled_bar(br_vb, "STR", -100.0, 100.0, 0.0)
	_bar_throttle = _add_labeled_bar(br_vb, "THR", 0.0, 100.0, 0.0)
	_bar_brake = _add_labeled_bar(br_vb, "BRK", 0.0, 100.0, 0.0)

	# --- Android Touch Controls Overlay (only shown on mobile when no USB radio connected) ---
	_build_touch_controls(root)


func _build_touch_controls(root: Control) -> void:
	_touch_container = Control.new()
	_touch_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_touch_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_container.visible = false
	root.add_child(_touch_container)

	_touch_steer_slider = HSlider.new()
	_touch_steer_slider.min_value = -1.0
	_touch_steer_slider.max_value = 1.0
	_touch_steer_slider.step = 0.01
	_touch_steer_slider.value = 0.0
	_touch_steer_slider.anchor_top = 1.0
	_touch_steer_slider.anchor_bottom = 1.0
	_touch_steer_slider.offset_left = 40
	_touch_steer_slider.offset_top = -230
	_touch_steer_slider.offset_right = 320
	_touch_steer_slider.offset_bottom = -170
	_touch_steer_slider.drag_ended.connect(func(_changed): _touch_steer_slider.value = 0.0)
	_touch_container.add_child(_touch_steer_slider)

	_touch_throttle_slider = VSlider.new()
	_touch_throttle_slider.min_value = -1.0
	_touch_throttle_slider.max_value = 1.0
	_touch_throttle_slider.step = 0.01
	_touch_throttle_slider.value = 0.0
	_touch_throttle_slider.anchor_left = 1.0
	_touch_throttle_slider.anchor_right = 1.0
	_touch_throttle_slider.anchor_top = 1.0
	_touch_throttle_slider.anchor_bottom = 1.0
	_touch_throttle_slider.offset_left = -120
	_touch_throttle_slider.offset_top = -360
	_touch_throttle_slider.offset_right = -40
	_touch_throttle_slider.offset_bottom = -140
	_touch_throttle_slider.drag_ended.connect(func(_changed): _touch_throttle_slider.value = 0.0)
	_touch_container.add_child(_touch_throttle_slider)


func set_touch_enabled(enabled: bool) -> void:
	touch_controls_enabled = enabled
	if _touch_container != null:
		_touch_container.visible = enabled


func push_touch_to_radio(radio: RadioInput) -> void:
	if not touch_controls_enabled:
		radio.touch_active = false
		return
	var sv: float = _touch_steer_slider.value
	var tv: float = _touch_throttle_slider.value
	radio.touch_active = (abs(sv) > 0.01 or abs(tv) > 0.01)
	radio.touch_steer = sv
	radio.touch_throttle = max(0.0, tv)
	radio.touch_brake = max(0.0, -tv)


func show_alert(msg: String, color: Color = Color(1.0, 0.80, 0.20), duration: float = 2.0) -> void:
	_lbl_alert.text = msg
	_lbl_alert.add_theme_color_override("font_color", color)
	_lbl_alert.visible = true
	_alert_timer = duration


func update_badge(cfg: ChassisConfig, track: TrackData) -> void:
	var tire_tag: String = str(cfg.front_tire_data.get("diameter_mm", 60.0)) + "D"
	var motor_tag: String = "Silver" if cfg.motor_id == "silver_can" else ("21.5T" if cfg.motor_id == "bl_21_5t" else "17.5T")
	var surf_tag: String = "Black Carpet" if cfg.surface_id == "crc_black_carpet" else ("Grey Carpet" if cfg.surface_id == "grey_carpet" else "Asphalt")
	_lbl_car_badge.text = "%s (%dmm | %s | %s) — %s" % [
		cfg.chassis_id.to_upper(), int(cfg.wheelbase_mm), tire_tag, motor_tag, surf_tag
	]
	if track != null:
		_lbl_car_badge.tooltip_text = track.track_name


func set_camera_label(cam_name: String) -> void:
	if _btn_cam != null:
		var short_n: String = "Stand" if cam_name.begins_with("Driver") else ("Chase" if cam_name.begins_with("Chase") else "Top")
		_btn_cam.text = "Cam: %s [C]" % short_n


func set_sound_label(enabled: bool) -> void:
	if _btn_sound != null:
		_btn_sound.text = "Sound: ON" if enabled else "Sound: OFF"


func update_live(state: VehicleState, cfg: ChassisConfig, timer: LapTimer, radio: RadioInput, dt: float) -> void:
	if _alert_timer > 0.0:
		_alert_timer -= dt
		if _alert_timer <= 0.0:
			_lbl_alert.visible = false

	_text_timer -= dt
	if _text_timer <= 0.0:
		_text_timer = TEXT_REFRESH_SECONDS
		_refresh_text(state, cfg, timer, radio)

	if state.is_flipped:
		show_alert("TRACTION ROLLED! Corner marshal flipping...", Color(1.0, 0.30, 0.25), 0.25)
	elif state.traction_roll_warning > 0.72 and _alert_timer <= 0.0:
		show_alert("INSIDE WHEEL LIFT (Traction Roll Limit)", Color(1.0, 0.65, 0.15), 0.15)

	_bar_steer.value = radio.steer * 100.0
	_bar_throttle.value = radio.throttle * 100.0
	_bar_brake.value = radio.brake * 100.0


func _refresh_text(state: VehicleState, cfg: ChassisConfig, timer: LapTimer, radio: RadioInput) -> void:
	_lbl_lap.text = "LAP %d   %s" % [timer.lap_count, LapTimer.format_time(timer.current_lap_time)]
	_lbl_last_best.text = "LAST %s   |   BEST %s" % [
		LapTimer.format_time(timer.last_lap_time),
		LapTimer.format_time(timer.best_lap_time)
	]

	_lbl_speed.text = "%4.1f km/h   |   %5d RPM" % [state.speed_kmh, int(state.motor_rpm)]

	var fl_slip_deg: float = abs(rad_to_deg(state.wheel_slip_angle[0]))
	var fr_slip_deg: float = abs(rad_to_deg(state.wheel_slip_angle[1]))
	var front_slip_deg: float = 0.5 * (fl_slip_deg + fr_slip_deg)
	var front_spin_pct: float = 0.5 * (abs(state.wheel_slip_ratio[0]) + abs(state.wheel_slip_ratio[1])) * 100.0
	var diff_tag: String = "SPOOL" if cfg.diff_spool else ("%dk" % int(cfg.diff_oil_cst / 1000.0))

	_lbl_telemetry.text = (
		"Weight F/R: %4.1f%% / %4.1f%%   |   Lat/Long: %+.2fG / %+.2fG\n" +
		"Front Diff (%s): Δ%4d RPM   |   Front Slip: %4.1f° (%3.0f%%)\n" +
		"Roll: %+4.1f°  Pitch: %+4.1f°   |   FDR: %.2f (%dT)\n" +
		"%d FPS"
	) % [
		state.front_load_pct, 100.0 - state.front_load_pct,
		state.lateral_g, state.longitudinal_g,
		diff_tag, int(state.diff_delta_rpm),
		front_slip_deg, min(front_spin_pct, 199.0),
		state.roll_deg, state.pitch_deg,
		cfg.get_fdr(), cfg.pinion_teeth,
		int(Engine.get_frames_per_second())
	]
	_lbl_controls_hint.text = "Input: %s" % radio.active_source


func _make_panel() -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.08, 0.12, 0.80)
	sb.border_color = Color(0.24, 0.32, 0.44, 0.85)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	pc.add_theme_stylebox_override("panel", sb)
	return pc


func _make_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(92, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	return b


func _add_labeled_bar(parent: Control, lbl_text: String, mn: float, mx: float, val: float) -> ProgressBar:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	parent.add_child(hb)
	var l := Label.new()
	l.text = lbl_text
	l.custom_minimum_size = Vector2(34, 18)
	l.add_theme_font_size_override("font_size", 11)
	hb.add_child(l)
	var pb := ProgressBar.new()
	pb.min_value = mn
	pb.max_value = mx
	pb.value = val
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.custom_minimum_size = Vector2(160, 14)
	hb.add_child(pb)
	return pb
