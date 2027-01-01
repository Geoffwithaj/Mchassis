class_name CalibrationUI
extends CanvasLayer

## Interactive USB RC Transmitter Calibration Wizard for Windows & Android USB-OTG adapters.
## Shows live raw axis monitors (Axes 0..7), auto-detects Steering & Throttle channels,
## captures endpoints/center, and exposes Dual Rate, Expo, Trim, and Deadzone.

signal closed()

var _radio: RadioInput
var _lbl_device: Label
var _lbl_status: Label
var _opt_mode: OptionButton
var _axis_bars: Array[ProgressBar] = []
var _axis_vals: Array[Label] = []
var _btn_reverse: Button
var _waiting_for_button: bool = false
var _lbl_pad: Label
var pad_hint: Label
var _swap: CheckBox
var _radio_box: VBoxContainer # Only RC radios need their channels set up
var _lbl_steer_info: Label
var _lbl_thr_info: Label
var _bar_out_steer: ProgressBar
var _bar_out_thr: ProgressBar
var _bar_out_brk: ProgressBar

var _tuning_sliders: Array[Dictionary] = []

var _detect_mode: String = "" # "" | "steer" | "throttle"
var _panel: PanelContainer
var _baseline_axes: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	layer = 25
	visible = false
	_build_ui()


func open_wizard(radio: RadioInput) -> void:
	_radio = radio
	_detect_mode = ""
	_waiting_for_button = false
	_swap.set_pressed_no_signal(_radio.triggers_swapped)
	if _opt_mode != null and _radio != null:
		var m: String = _radio.controller_mode
		_opt_mode.selected = 0 if m == "auto" else (1 if m == "gamepad" else 2)
	for t in _tuning_sliders:
		var pct: float = float(_radio.get(t["property"])) * 100.0
		t["slider"].set_value_no_signal(pct)
		t["label"].text = "%.1f%%" % pct
	visible = true
	_refresh_labels()
	await get_tree().process_frame # Nothing has a size until it is laid out
	focus_first()


func focus_first() -> void:
	_btn_reverse.grab_focus()


## While waiting for the player to pick a reverse button, takes the press. True if it did.
func take_button(presses: Array[int]) -> bool:
	if not _waiting_for_button or presses.is_empty():
		return _waiting_for_button
	_waiting_for_button = false
	if presses[0] == JOY_BUTTON_START:
		_lbl_status.text = "%s opens the menu, so it can't be reverse." % RadioInput.get_button_name(JOY_BUTTON_START)
	else:
		_radio.reverse_button = presses[0]
		_radio.save_calibration()
		_lbl_status.text = "Reverse is now %s." % RadioInput.get_button_name(presses[0])
	_refresh_labels()
	return true


## Narrows the panel on screens it would not fit.
func fit_width(available: float) -> void:
	var half: float = min(380.0, available * 0.5 - 8.0)
	_panel.offset_left = -half
	_panel.offset_right = half


func close_wizard() -> void:
	if _radio != null:
		_radio.save_calibration()
	visible = false
	closed.emit()


func _process(_dt: float) -> void:
	if not visible or _radio == null:
		return

	var pads: Array[int] = _radio.get_connected_devices()
	_lbl_device.text = "Connected Device: %s" % _radio.get_device_label()
	if pads.is_empty():
		_lbl_pad.text = "Connect a controller to set its buttons."
		return

	var dev: int = _radio.device_id if (_radio.device_id in pads) else pads[0]
	var pulls: Vector2 = _radio.get_triggers(dev)
	_lbl_pad.text = "Last button: %s   |   Throttle trigger: %.2f   |   Brake trigger: %.2f" % [
		"none yet" if _radio.last_button < 0 else "%s (no. %d)" % [RadioInput.get_button_name(_radio.last_button), _radio.last_button], pulls.x, pulls.y]
	_radio_box.visible = not _radio.is_using_gamepad_triggers(dev)

	for ax in range(8):
		var v: float = Input.get_joy_axis(dev, ax)
		_axis_bars[ax].value = v * 100.0
		_axis_vals[ax].text = "%+.2f" % v

		if _detect_mode != "" and abs(v - _baseline_axes[ax]) > 0.35:
			if _detect_mode == "steer":
				_radio.steer_axis = ax
				_lbl_status.text = "Detected Steering on Axis %d! Now click Center / Left / Right." % ax
			elif _detect_mode == "throttle":
				_radio.throttle_axis = ax
				_lbl_status.text = "Detected Throttle on Axis %d! Now click Neutral / Full Thr / Full Brk." % ax
			_detect_mode = ""
			_refresh_labels()

	_bar_out_steer.value = _radio.steer * 100.0
	_bar_out_thr.value = _radio.throttle * 100.0
	_bar_out_brk.value = _radio.brake * 100.0


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.03, 0.07, 0.62)
	add_child(bg)

	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.06
	_panel.anchor_bottom = 0.94
	_panel.offset_left = -380
	_panel.offset_right = 380
	_panel.add_theme_stylebox_override("panel", UiTheme.menu_box())
	_panel.theme = UiTheme.make()
	add_child(_panel)

	var scroll := ScrollContainer.new()
	scroll.follow_focus = true # For gamepads
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scroll.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "Controller & USB RC Radio Calibration"
	title.clip_text = true
	title.add_theme_font_size_override("font_size", 19)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var btn_done := Button.new()
	btn_done.text = "Save & Close"
	btn_done.pressed.connect(close_wizard)
	UiTheme.make_primary(btn_done)
	hdr.add_child(btn_done)

	_lbl_device = Label.new()
	_lbl_device.add_theme_color_override("font_color", UiTheme.SOFT)
	vb.add_child(_lbl_device)
	pad_hint = UiTheme.make_pad_hint()
	vb.add_child(pad_hint)

	# Controller Mode selector (Auto / Xbox LT+RT / RC Radio Combined Trigger)
	var mode_hb := HBoxContainer.new()
	mode_hb.add_theme_constant_override("separation", 10)
	vb.add_child(mode_hb)
	var mode_lbl := Label.new()
	mode_lbl.text = "Controller Mode:"
	mode_lbl.custom_minimum_size = Vector2(140, 24)
	mode_hb.add_child(mode_lbl)
	_opt_mode = OptionButton.new()
	_opt_mode.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_opt_mode.add_item("Auto-Detect (Xbox LT/RT or USB RC Radio)")
	_opt_mode.add_item("Xbox / Gamepad (Left Stick + RT Throttle / LT Brake)")
	_opt_mode.add_item("USB RC Transmitter (Single Combined Trigger Axis)")
	_opt_mode.item_selected.connect(func(idx: int):
		if _radio != null:
			_radio.controller_mode = "auto" if idx == 0 else ("gamepad" if idx == 1 else "rc_radio")
			_refresh_labels()
	)
	mode_hb.add_child(_opt_mode)

	_lbl_status = Label.new()
	_lbl_status.text = "Xbox / PlayStation controllers work plug-and-play (Left Stick + RT/LT, X=Reverse, Y=Cam, B=Reset, Start=Setup). For RC USB adapters, calibrate endpoints below."
	_lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lbl_status.add_theme_color_override("font_color", UiTheme.WHITE)
	vb.add_child(_lbl_status)

	_lbl_pad = Label.new()
	_lbl_pad.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_pad.add_theme_color_override("font_color", UiTheme.SOFT)
	vb.add_child(_lbl_pad)
	var pad_row := HFlowContainer.new()
	vb.add_child(pad_row)
	_btn_reverse = Button.new()
	_btn_reverse.custom_minimum_size = Vector2(0, 40)
	_btn_reverse.pressed.connect(func():
		_waiting_for_button = not _waiting_for_button
		_refresh_labels()
	)
	pad_row.add_child(_btn_reverse)
	_swap = CheckBox.new()
	_swap.text = "Swap throttle and brake triggers"
	_swap.toggled.connect(func(on: bool): _radio.triggers_swapped = on)
	pad_row.add_child(_swap)

	# --- Live Raw Axis Monitor ---
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 4)
	vb.add_child(grid)

	for ax in range(8):
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Label.new()
		l.text = "Axis %d" % ax
		l.custom_minimum_size = Vector2(54, 18)
		row.add_child(l)
		var pb := ProgressBar.new()
		pb.min_value = -100.0
		pb.max_value = 100.0
		pb.value = 0.0
		pb.show_percentage = false
		pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pb.custom_minimum_size = Vector2(120, 16)
		row.add_child(pb)
		var vl := Label.new()
		vl.text = "+0.00"
		vl.custom_minimum_size = Vector2(46, 18)
		row.add_child(vl)
		grid.add_child(row)
		_axis_bars.append(pb)
		_axis_vals.append(vl)

	vb.add_child(HSeparator.new())

	# --- Steering Channel Controls ---
	_radio_box = VBoxContainer.new()
	_radio_box.add_theme_constant_override("separation", 8)
	var whole: VBoxContainer = vb
	vb.add_child(_radio_box)
	vb = _radio_box
	_lbl_steer_info = Label.new()
	vb.add_child(_lbl_steer_info)
	var shb := HBoxContainer.new()
	shb.add_theme_constant_override("separation", 6)
	vb.add_child(shb)
	_add_btn(shb, "Auto-Detect Wheel", func(): _start_detect("steer"))
	_add_btn(shb, "Set Center", func(): _capture_endpoint("steer_center"))
	_add_btn(shb, "Set Full Left", func(): _capture_endpoint("steer_min"))
	_add_btn(shb, "Set Full Right", func(): _capture_endpoint("steer_max"))
	_add_btn(shb, "Invert", func():
		if _radio != null:
			_radio.steer_invert = not _radio.steer_invert
			_refresh_labels()
	)

	# --- Throttle Channel Controls ---
	_lbl_thr_info = Label.new()
	vb.add_child(_lbl_thr_info)
	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 6)
	vb.add_child(thb)
	_add_btn(thb, "Auto-Detect Trigger", func(): _start_detect("throttle"))
	_add_btn(thb, "Set Neutral", func(): _capture_endpoint("throttle_center"))
	_add_btn(thb, "Set Full Throttle", func(): _capture_endpoint("throttle_max"))
	_add_btn(thb, "Set Full Brake", func(): _capture_endpoint("throttle_min"))
	_add_btn(thb, "Invert", func():
		if _radio != null:
			_radio.throttle_invert = not _radio.throttle_invert
			_refresh_labels()
	)

	vb.add_child(HSeparator.new())
	vb = whole

	# --- Transmitter Dual Rate / Expo / Trim / Deadzone ---
	_add_tuning_slider(vb, "Steering Dual Rate (D/R)", 40.0, 100.0, 1.0, "steer_dual_rate")
	_add_tuning_slider(vb, "Steering Expo, Gamepad", -50.0, 50.0, 5.0, "pad_steer_expo")
	_add_tuning_slider(vb, "Steering Expo, RC Radio", -50.0, 50.0, 5.0, "steer_expo")
	var help := Label.new()
	help.text = "More expo is softer around the center. The RC Radio value is also used for touch and keys. These settings are yours and apply to every car. Each car also has its own Steering Throw in Pit Setup, and Dual Rate comes on top of it: 70% of 70% leaves only 49%."
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.add_theme_font_size_override("font_size", 13)
	help.modulate = Color(1, 1, 1, 0.65)
	vb.add_child(help)
	_add_tuning_slider(vb, "Steering Trim", -15.0, 15.0, 1.0, "steer_trim")
	_add_tuning_slider(vb, "Throttle Expo", -40.0, 40.0, 5.0, "throttle_expo")
	_add_tuning_slider(vb, "Deadzone", 0.0, 12.0, 0.5, "deadzone")

	vb.add_child(HSeparator.new())
	var out_lbl := Label.new()
	out_lbl.text = "Calibrated Live Output Preview:"
	vb.add_child(out_lbl)
	_bar_out_steer = _add_out_bar(vb, "Steer", -100.0, 100.0)
	_bar_out_thr = _add_out_bar(vb, "Throttle", 0.0, 100.0)
	_bar_out_brk = _add_out_bar(vb, "Brake", 0.0, 100.0)


func _start_detect(which: String) -> void:
	if _radio == null:
		return
	var pads: Array[int] = _radio.get_connected_devices()
	if pads.is_empty():
		_lbl_status.text = "No USB joystick/radio detected yet. Plug in your adapter and try again."
		return
	var dev: int = _radio.device_id if (_radio.device_id in pads) else pads[0]
	for ax in range(8):
		_baseline_axes[ax] = Input.get_joy_axis(dev, ax)
	_detect_mode = which
	_lbl_status.text = "Move the %s fully now..." % ("STEERING WHEEL" if which == "steer" else "THROTTLE TRIGGER")


func _capture_endpoint(field: String) -> void:
	if _radio == null:
		return
	var pads: Array[int] = _radio.get_connected_devices()
	if pads.is_empty():
		return
	var dev: int = _radio.device_id if (_radio.device_id in pads) else pads[0]
	var axis: int = _radio.steer_axis if field.begins_with("steer") else _radio.throttle_axis
	_radio.set_endpoint(field, Input.get_joy_axis(dev, axis))
	_refresh_labels()


func _refresh_labels() -> void:
	if _radio == null:
		return
	_btn_reverse.text = "Press the button for reverse..." if _waiting_for_button else "Reverse button: %s  (change)" % RadioInput.get_button_name(_radio.reverse_button)
	_lbl_steer_info.text = "Steering: Axis %d  [Min %.2f | Ctr %.2f | Max %.2f | Inv: %s]" % [
		_radio.steer_axis, _radio.steer_min, _radio.steer_center, _radio.steer_max,
		"YES" if _radio.steer_invert else "NO"
	]
	_lbl_thr_info.text = "Throttle: Axis %d  [Brk %.2f | Ctr %.2f | Thr %.2f | Inv: %s]" % [
		_radio.throttle_axis, _radio.throttle_min, _radio.throttle_center, _radio.throttle_max,
		"YES" if _radio.throttle_invert else "NO"
	]


func _add_btn(parent: Control, txt: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.pressed.connect(cb)
	parent.add_child(b)


## Adds a percent slider bound to a RadioInput property (stored as a 0..1 fraction).
func _add_tuning_slider(parent: Control, label_text: String, mn: float, mx: float, step_v: float, property: String) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	parent.add_child(hb)
	var l := Label.new()
	l.text = label_text
	l.custom_minimum_size = Vector2(230, 22)
	hb.add_child(l)
	var sl := HSlider.new()
	sl.min_value = mn
	sl.max_value = mx
	sl.step = step_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sl)
	UiTheme.outline_row(hb, sl)
	var vl := Label.new()
	vl.custom_minimum_size = Vector2(64, 22)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(vl)
	sl.value_changed.connect(func(v: float):
		vl.text = "%.1f%%" % v
		if _radio != null:
			_radio.set(property, v * 0.01)
	)
	_tuning_sliders.append({"slider": sl, "label": vl, "property": property})


func _add_out_bar(parent: Control, lbl_text: String, mn: float, mx: float) -> ProgressBar:
	var hb := HBoxContainer.new()
	parent.add_child(hb)
	var l := Label.new()
	l.text = lbl_text
	l.custom_minimum_size = Vector2(70, 18)
	hb.add_child(l)
	var pb := ProgressBar.new()
	pb.min_value = mn
	pb.max_value = mx
	pb.value = 0.0
	pb.show_percentage = false
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb.custom_minimum_size = Vector2(200, 16)
	hb.add_child(pb)
	return pb
