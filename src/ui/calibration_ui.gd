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
var _lbl_steer_info: Label
var _lbl_thr_info: Label
var _bar_out_steer: ProgressBar
var _bar_out_thr: ProgressBar
var _bar_out_brk: ProgressBar

var _detect_mode: String = "" # "" | "steer" | "throttle"
var _baseline_axes: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	layer = 25
	visible = false
	_build_ui()


func open_wizard(radio: RadioInput) -> void:
	_radio = radio
	_detect_mode = ""
	if _opt_mode != null and _radio != null:
		var m: String = _radio.controller_mode
		_opt_mode.selected = 0 if m == "auto" else (1 if m == "gamepad" else 2)
	visible = true
	_refresh_labels()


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
		return

	var dev: int = _radio.device_id if (_radio.device_id in pads) else pads[0]
	_radio.device_id = dev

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
	bg.color = Color(0.02, 0.03, 0.05, 0.72)
	add_child(bg)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.anchor_top = 0.06
	panel.anchor_bottom = 0.94
	panel.offset_left = -380
	panel.offset_right = 380
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.14, 0.98)
	sb.border_color = Color(0.95, 0.65, 0.18, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 8)
	scroll.add_child(vb)

	var hdr := HBoxContainer.new()
	vb.add_child(hdr)
	var title := Label.new()
	title.text = "CONTROLLER & USB RC RADIO CALIBRATION"
	title.add_theme_font_size_override("font_size", 19)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)
	var btn_done := Button.new()
	btn_done.text = "Save & Close"
	btn_done.pressed.connect(close_wizard)
	hdr.add_child(btn_done)

	_lbl_device = Label.new()
	_lbl_device.add_theme_color_override("font_color", Color(0.70, 0.90, 1.0))
	vb.add_child(_lbl_device)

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
	_lbl_status.text = "Xbox / PlayStation controllers work plug-and-play (Left Stick + RT/LT, Y=Cam, B=Reset, Start=Setup). For RC USB adapters, calibrate endpoints below."
	_lbl_status.autowrap_mode = TextServer.AUTOWRAP_WORD
	_lbl_status.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	vb.add_child(_lbl_status)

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

	# --- Transmitter Dual Rate / Expo / Trim / Deadzone ---
	_add_tuning_slider(vb, "Steering Dual Rate (D/R)", 40.0, 100.0, 1.0, 100.0, "%", func(v):
		if _radio != null: _radio.steer_dual_rate = v * 0.01
	)
	_add_tuning_slider(vb, "Steering Expo (+ = softer center)", -50.0, 50.0, 5.0, 15.0, "%", func(v):
		if _radio != null: _radio.steer_expo = v * 0.01
	)
	_add_tuning_slider(vb, "Steering Trim", -15.0, 15.0, 1.0, 0.0, "%", func(v):
		if _radio != null: _radio.steer_trim = v * 0.01
	)
	_add_tuning_slider(vb, "Throttle Expo", -40.0, 40.0, 5.0, 0.0, "%", func(v):
		if _radio != null: _radio.throttle_expo = v * 0.01
	)
	_add_tuning_slider(vb, "Deadzone", 0.0, 12.0, 0.5, 3.5, "%", func(v):
		if _radio != null: _radio.deadzone = v * 0.01
	)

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
	if field.begins_with("steer"):
		var raw: float = Input.get_joy_axis(dev, _radio.steer_axis)
		if field == "steer_center": _radio.steer_center = raw
		elif field == "steer_min": _radio.steer_min = raw
		elif field == "steer_max": _radio.steer_max = raw
		# Auto-determine inversion if Left > Right
		if _radio.steer_min > _radio.steer_max:
			var tmp: float = _radio.steer_min
			_radio.steer_min = _radio.steer_max
			_radio.steer_max = tmp
			_radio.steer_invert = true
	else:
		var raw: float = Input.get_joy_axis(dev, _radio.throttle_axis)
		if field == "throttle_center": _radio.throttle_center = raw
		elif field == "throttle_min": _radio.throttle_min = raw
		elif field == "throttle_max": _radio.throttle_max = raw
		if _radio.throttle_min > _radio.throttle_max:
			var tmp: float = _radio.throttle_min
			_radio.throttle_min = _radio.throttle_max
			_radio.throttle_max = tmp
			_radio.throttle_invert = true
	_refresh_labels()


func _refresh_labels() -> void:
	if _radio == null:
		return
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


func _add_tuning_slider(parent: Control, label_text: String, mn: float, mx: float, step_v: float, init_v: float, suffix: String, cb: Callable) -> void:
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
	sl.value = init_v
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sl)
	var vl := Label.new()
	vl.text = "%.1f%s" % [init_v, suffix]
	vl.custom_minimum_size = Vector2(64, 22)
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(vl)
	sl.value_changed.connect(func(v: float):
		vl.text = "%.1f%s" % [v, suffix]
		cb.call(v)
	)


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
