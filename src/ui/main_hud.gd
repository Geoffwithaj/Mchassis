class_name MainHUD
extends CanvasLayer

## Live RC driving HUD: lap timer, speed/telemetry card, input monitor, quick buttons,
## lap and marshal alerts, and on-screen touch controls.

signal setup_requested()
signal calibration_requested()
signal camera_cycle_requested()
signal reset_car_requested()
signal sound_toggle_requested()

var _lbl_lap: Label
var _lbl_time: Label
var _lbl_last_best: Label
var _lbl_car_badge: Label
var _lbl_speed: Label
var _lbl_rpm: Label
var _lbl_telemetry: Label
var _lbl_alert: Label
var _lbl_reverse: Label      # Shown for as long as the button is held, so a missed press can be told from a stuck car
var _lbl_controls_hint: Label
var _btn_cam: Button
var _btn_sound: Button

var _bars: InputBars

var touch: TouchControls
var board: RaceBoard
var _lbl_count: Label         # The countdown
var _racing: bool = false

var _btn_setup: Button
var _btn_reset: Button
var _button_bar: HFlowContainer
var _panel_telemetry: Control
var _panel_inputs: Control
var _lbl_live: Label        # Speed and frame rate, when there is no room for the telemetry panel
var _show_keys: bool = true
var telemetry_on: bool = true # The small print. Phones start without it

var _alert_timer: float = 0.0
var _tip_mark: Panel         # Small light in the lap panel while the car corners on two wheels
var _tip_time: float = 0.0   # How long it has done so
var _tip_hold: float = 0.0
const TIP_DELAY_SECONDS := 0.06 # Longer than a knock
const TIP_HOLD_SECONDS := 0.4
var _reverse_box: StyleBox = UiTheme.box(UiTheme.ORANGE, 6, Vector2(18, 4))
var _waiting_box: StyleBox = UiTheme.box(Color(UiTheme.NAVY, UiTheme.GLASS), 6, Vector2(18, 4))

const SAVE_PATH := "user://screen.json"
var _chosen: bool = false     # The player has set telemetry_on

const TEXT_REFRESH_SECONDS := 0.05 # Digits are unreadable any faster, and re-laying out text every frame is costly
var _text_timer: float = 0.0


func _ready() -> void:
	layer = 10
	_build_ui()
	_load_choice()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.make()
	add_child(root)

	# --- Top-Left: Lap Timer & Active Spec Badge ---
	var tl_panel := _make_panel()
	tl_panel.position = Vector2(14, 14)
	tl_panel.custom_minimum_size = Vector2(310, 108)
	root.add_child(tl_panel)

	var tl_hb := HBoxContainer.new()
	tl_hb.add_theme_constant_override("separation", 16)
	tl_panel.add_child(tl_hb)
	var lap_vb := VBoxContainer.new()
	lap_vb.add_theme_constant_override("separation", -8)
	lap_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	tl_hb.add_child(lap_vb)
	var lap_name: Label = _add_label(lap_vb, 14, UiTheme.ORANGE)
	lap_name.text = "LAP"
	lap_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_lap = _add_label(lap_vb, 38, UiTheme.WHITE)
	_lbl_lap.custom_minimum_size.x = 48
	_lbl_lap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var tl_vb := VBoxContainer.new()
	tl_vb.add_theme_constant_override("separation", 0)
	tl_hb.add_child(tl_vb)
	_lbl_time = _add_label(tl_vb, 28, UiTheme.WHITE)
	_lbl_last_best = _add_label(tl_vb, 14, UiTheme.WHITE)
	_lbl_car_badge = _add_label(tl_vb, 12, UiTheme.SOFT)
	_lbl_live = _add_label(tl_vb, 13, UiTheme.SOFT)
	_lbl_live.visible = false

	# Lies over the panel's top right corner, so nothing else moves when it shows
	var over := Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl_panel.add_child(over)
	_tip_mark = Panel.new()
	_tip_mark.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_tip_mark.offset_left = -10
	_tip_mark.offset_top = 4
	_tip_mark.offset_right = 0
	_tip_mark.offset_bottom = 14
	_tip_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip_mark.add_theme_stylebox_override("panel", UiTheme.box(Color(1.0, 0.70, 0.20, 0.55), 5, Vector2.ZERO))
	_tip_mark.visible = false
	over.add_child(_tip_mark)

	# --- Top-Right: Quick Action Bar ---
	var tr_hb := HFlowContainer.new()
	_button_bar = tr_hb
	tr_hb.anchor_left = 1.0
	tr_hb.anchor_right = 1.0
	tr_hb.offset_left = -600
	tr_hb.offset_top = 14
	tr_hb.offset_right = -14
	tr_hb.offset_bottom = 54
	tr_hb.alignment = FlowContainer.ALIGNMENT_END
	tr_hb.add_theme_constant_override("h_separation", 6)
	tr_hb.add_theme_constant_override("v_separation", 6)
	root.add_child(tr_hb)

	_btn_setup = _make_btn("Pit Setup [Tab]", func(): setup_requested.emit())
	var btn_cal := _make_btn("Radio Cal", func(): calibration_requested.emit())
	_btn_cam = _make_btn("View: Stand [C]", func(): camera_cycle_requested.emit())
	_btn_reset = _make_btn("Reset [R]", func(): reset_car_requested.emit())
	_btn_sound = _make_btn("Sound: ON", func(): sound_toggle_requested.emit())
	for b in [_btn_setup, btn_cal, _btn_cam, _btn_reset, _btn_sound]:
		tr_hb.add_child(b)

	# --- Center-Top Alert Banner (New Best Lap / Rolled / Marshal) ---
	_lbl_alert = Label.new()
	_lbl_alert.anchor_left = 0.5
	_lbl_alert.anchor_right = 0.5
	_lbl_alert.offset_left = -220
	_lbl_alert.offset_right = 220
	_lbl_alert.offset_top = 66
	_lbl_alert.offset_bottom = 104
	_lbl_alert.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_alert.add_theme_font_size_override("font_size", 24)
	_lbl_alert.add_theme_color_override("font_outline_color", Color(UiTheme.NAVY, 0.9))
	_lbl_alert.add_theme_constant_override("outline_size", 10)
	_lbl_alert.add_theme_color_override("font_color", Color(1.0, 0.78, 0.15))
	_lbl_alert.visible = false
	root.add_child(_lbl_alert)

	_lbl_count = Label.new()
	_lbl_count.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_lbl_count.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lbl_count.offset_top = 120
	_lbl_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_count.add_theme_font_size_override("font_size", 110)
	_lbl_count.add_theme_color_override("font_outline_color", Color(UiTheme.NAVY, 0.9))
	_lbl_count.add_theme_constant_override("outline_size", 24)
	_lbl_count.add_theme_color_override("font_color", UiTheme.ORANGE)
	_lbl_count.visible = false
	root.add_child(_lbl_count)

	board = RaceBoard.new()
	board.visible = false
	root.add_child(board)

	_lbl_reverse = Label.new()
	_lbl_reverse.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_lbl_reverse.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_lbl_reverse.add_theme_font_size_override("font_size", 24)
	_lbl_reverse.visible = false
	root.add_child(_lbl_reverse)

	# --- Bottom-Left: Live Engineering Telemetry ---
	var bl_panel := _make_panel()
	bl_panel.anchor_top = 1.0
	bl_panel.anchor_bottom = 1.0
	bl_panel.offset_left = 14
	bl_panel.offset_top = -160
	bl_panel.offset_right = 344
	bl_panel.offset_bottom = -14
	root.add_child(bl_panel)
	_panel_telemetry = bl_panel

	var bl_vb := VBoxContainer.new()
	bl_vb.add_theme_constant_override("separation", -2)
	bl_panel.add_child(bl_vb)

	var speed_hb := HBoxContainer.new()
	speed_hb.add_theme_constant_override("separation", 8)
	bl_vb.add_child(speed_hb)
	_lbl_speed = _add_label(speed_hb, 38, UiTheme.WHITE)
	_lbl_speed.custom_minimum_size.x = 82
	_lbl_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var unit: Label = _add_label(speed_hb, 15, UiTheme.ORANGE)
	unit.text = "km/h"
	unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lbl_rpm = _add_label(speed_hb, 15, UiTheme.SOFT)
	_lbl_rpm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_lbl_telemetry = _add_label(bl_vb, 12, UiTheme.SOFT)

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
	_panel_inputs = br_panel

	var br_vb := VBoxContainer.new()
	br_vb.add_theme_constant_override("separation", 4)
	br_panel.add_child(br_vb)

	_lbl_controls_hint = _add_label(br_vb, 12, UiTheme.SOFT)
	_lbl_controls_hint.text = "Keyboard (WASD/Arrows)"
	_bars = InputBars.new()
	br_vb.add_child(_bars)

	touch = TouchControls.new()
	root.add_child(touch)
	root.move_child(touch, 0) # Behind the buttons and panels


## Fits the HUD to the screen. Touch sticks take the bottom corners, so the panels there make way.
func apply_layout(portrait: bool, touch_mode: bool) -> void:
	_panel_inputs.visible = not touch_mode and not portrait
	if not _chosen:
		telemetry_on = not touch_mode
	_show_keys = not touch_mode
	_name_setup_button()
	board.position = Vector2(14, 300 if portrait else 134)
	_btn_reset.text = "Reset" + _key("R")
	for b in _button_bar.get_children():
		b.custom_minimum_size.y = 48.0 if touch_mode else 36.0
	# Upright screens have the buttons under the lap timer, not beside it
	_button_bar.anchor_left = 0.0 if portrait else 1.0
	_button_bar.offset_left = 14.0 if portrait else -600.0
	_button_bar.offset_top = 146.0 if portrait else 14.0
	_button_bar.alignment = FlowContainer.ALIGNMENT_BEGIN if portrait else FlowContainer.ALIGNMENT_END
	_lbl_alert.offset_top = 252.0 if portrait else (146.0 if touch_mode else 66.0)
	_lbl_alert.offset_bottom = _lbl_alert.offset_top + 38.0
	_lbl_reverse.offset_top = _lbl_alert.offset_top + 44.0


## Shows the race board, and turns the setup button into a pause button.
func set_racing(on: bool) -> void:
	_racing = on
	board.visible = on
	_lbl_count.visible = false
	_name_setup_button()


func _name_setup_button() -> void:
	_btn_setup.text = ("Pause" if _racing else "Pit Setup") + _key("Tab")


## "" hides it.
func show_count(text: String) -> void:
	_lbl_count.text = text
	_lbl_count.visible = text != ""


func set_telemetry(on: bool) -> void:
	telemetry_on = on
	_chosen = true
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"telemetry": on}))


func _load_choice() -> void:
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH)) if FileAccess.file_exists(SAVE_PATH) else null
	if saved is Dictionary and saved.has("telemetry"):
		telemetry_on = bool(saved["telemetry"])
		_chosen = true


func _key(k: String) -> String:
	return " [%s]" % k if _show_keys else ""


func push_touch_to_radio(radio: RadioInput) -> void:
	radio.touch_active = touch.active and touch.is_held()
	radio.touch_steer = touch.steer
	radio.touch_throttle = max(0.0, touch.drive)
	radio.touch_brake = max(0.0, -touch.drive)
	radio.touch_reverse = touch.active and touch.reverse


func show_alert(msg: String, color: Color = Color(1.0, 0.80, 0.20), duration: float = 2.0) -> void:
	_lbl_alert.text = msg
	_lbl_alert.add_theme_color_override("font_color", color)
	_lbl_alert.visible = true
	_alert_timer = duration


func update_badge(cfg: ChassisConfig, track: TrackData) -> void:
	var tire_tag: String = "%dD" % roundi(cfg.front_tire_data.get("diameter_mm", 60.0))
	var motor_tag: String = str(cfg.motor_data.get("short", cfg.motor_id))
	var surf_tag: String = "Black Carpet" if cfg.surface_id == "crc_black_carpet" else ("Grey Carpet" if cfg.surface_id == "grey_carpet" else ("Dirt" if cfg.surface_data.has("loose") else "Asphalt"))
	_lbl_car_badge.text = "%s (%dmm | %s | %s) — %s" % [
		cfg.chassis_name.get_slice(" (", 0), int(cfg.wheelbase_mm), tire_tag, motor_tag, surf_tag
	]
	if track != null:
		_lbl_car_badge.tooltip_text = track.track_name


func set_camera_label(short_name: String) -> void:
	if _btn_cam != null:
		_btn_cam.text = "View: %s" % short_name + _key("C")


func set_sound_label(enabled: bool) -> void:
	if _btn_sound != null:
		_btn_sound.text = "Sound: ON" if enabled else "Sound: OFF"


func update_live(state: VehicleState, cfg: ChassisConfig, timer: LapTimer, radio: RadioInput, dt: float) -> void:
	if _alert_timer > 0.0:
		_alert_timer -= dt
		if _alert_timer <= 0.0:
			_lbl_alert.visible = false

	_panel_telemetry.visible = telemetry_on and not touch.active # The steering control sits there
	_lbl_live.visible = not _panel_telemetry.visible
	_text_timer -= dt
	if _text_timer <= 0.0:
		_text_timer = TEXT_REFRESH_SECONDS
		_refresh_text(state, cfg, timer, radio)

	if state.is_flipped:
		show_alert("Rolled over! Marshal coming", Color(1.0, 0.30, 0.25), 0.25)

	_tip_time = _tip_time + dt if state.is_tipping else 0.0
	_tip_hold = TIP_HOLD_SECONDS if _tip_time >= TIP_DELAY_SECONDS else _tip_hold - dt
	_tip_mark.visible = _tip_hold > 0.0 and not state.is_flipped

	if radio.reverse:
		var backing: bool = radio.is_backing_up()
		_lbl_reverse.text = "REVERSE" if backing else "REVERSE: let go of the throttle"
		_lbl_reverse.add_theme_stylebox_override("normal", _reverse_box if backing else _waiting_box)
	_lbl_reverse.visible = radio.reverse

	_bars.show_input(radio.steer, radio.throttle, radio.brake)


func _refresh_text(state: VehicleState, cfg: ChassisConfig, timer: LapTimer, radio: RadioInput) -> void:
	_lbl_lap.text = str(timer.lap_count)
	_lbl_time.text = LapTimer.format_time(timer.current_lap_time)
	_lbl_last_best.text = "Last %s   Best %s" % [
		LapTimer.format_time(timer.last_lap_time),
		LapTimer.format_time(timer.best_lap_time)
	]

	_lbl_speed.text = "%.1f" % state.speed_kmh
	_lbl_rpm.text = "%d rpm" % int(state.motor_rpm)

	if _lbl_live.visible:
		_lbl_live.text = "%.1f km/h   |   %d FPS" % [state.speed_kmh, int(Engine.get_frames_per_second())]
	if not _panel_telemetry.visible:
		return

	var fl_slip_deg: float = abs(rad_to_deg(state.wheel_slip_angle[0]))
	var fr_slip_deg: float = abs(rad_to_deg(state.wheel_slip_angle[1]))
	var front_slip_deg: float = 0.5 * (fl_slip_deg + fr_slip_deg)
	var front_spin_pct: float = 0.5 * (abs(state.wheel_slip_ratio[0]) + abs(state.wheel_slip_ratio[1])) * 100.0
	var diff_tag: String = "SPOOL" if cfg.diff_spool else ("%dk" % int(cfg.diff_oil_cst / 1000.0))

	_lbl_telemetry.text = (
		"Weight F/R: %4.1f%% / %4.1f%%   |   Lat/Long: %+.2fG / %+.2fG\n" +
		"Diff (%s): Δ%4d RPM   |   Front Slip: %4.1f° (%3.0f%%)\n" +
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
	_lbl_controls_hint.text = "%s%s" % [radio.active_source, "  REVERSE" if radio.get_drive() < 0.0 else "   %s: reverse" % (RadioInput.get_button_name(radio.reverse_button) if radio.pad_in_use else "X")]


func _make_panel() -> PanelContainer:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", UiTheme.hud_box())
	return pc


func _add_label(parent: Control, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l


func _make_btn(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(92, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, UiTheme.box(Color(UiTheme.NAVY, UiTheme.GLASS) if state == "normal" else UiTheme.LIFTED, 6, Vector2(12, 4)))
	b.pressed.connect(cb)
	return b
