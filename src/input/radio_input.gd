class_name RadioInput
extends RefCounted

## Handles Windows & Android USB RC Transmitter HID adapters (VRC-3NT, FlySky/RadioMaster USB,
## Arduino/ATmega32U4 PWM dongles, standard gamepads), plus keyboard & Android touch fallback.
## Persists radio calibration (endpoints, center, invert, trim, D/R, Expo) to user://radio_calibration.json.

const SAVE_PATH := "user://radio_calibration.json"

## Godot before 4.4 sends a browser gamepad's triggers as axes 6 and 7 but its own mapping expects buttons, so they do
## nothing. This is that mapping with the triggers corrected. The + means 0 to 1; without it they rest at half.
const WEB_PAD_MAPPING := "standard,Standard Gamepad Mapping,leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:+a6,righttrigger:+a7,a:b0,b:b1,x:b2,y:b3,leftshoulder:b4,rightshoulder:b5,back:b8,start:b9,leftstick:b10,rightstick:b11,dpup:b12,dpdown:b13,dpleft:b14,dpright:b15,guide:b16,platform:Web"

## Android pads. Godot's own mapping for them reads a released trigger as half pressed, and counts every pad as unknown.
## The d-pad comes as a hat or as buttons.
const ANDROID_PAD_MAPPING := "%s,%s,leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:+a4,righttrigger:+a5,a:b0,b:b1,x:b2,y:b3,back:b4,start:b6,leftstick:b7,rightstick:b8,leftshoulder:b9,rightshoulder:b10,dpup:h0.1,dpright:h0.2,dpdown:h0.4,dpleft:h0.8,dpup:b11,dpdown:b12,dpleft:b13,dpright:b14,platform:Android"
const PAD_NAMES: Array[String] = ["xbox", "x-box", "controller", "gamepad", "game pad", "dualshock", "dualsense", "joy-con", "8bitdo", "gamesir", "kishi", "backbone"]
const PAD_ONLY_BUTTONS: Array[int] = [JOY_BUTTON_START, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER] # RC adapters don't have these
const BUTTON_NAMES: Array[String] = ["A", "B", "X", "Y", "View", "Guide", "Menu", "Left Stick", "Right Stick", "LB", "RB", "D-pad Up", "D-pad Down", "D-pad Left", "D-pad Right"]
const BUTTONS_WATCHED := 32
const THROTTLE_PRESSED := 0.25 # Throttle counts as pressed above this, and as let go below the next. It may not quite rest at zero
const THROTTLE_LET_GO := 0.12

# Active calibrated outputs
var steer: float = 0.0       # [-1 = Full Left, +1 = Full Right]
var throttle: float = 0.0    # [0..1]
var brake: float = 0.0       # [0..1]
var reverse: bool = false    # Reverse button held
var active_source: String = "Keyboard"
var pad_in_use: bool = false # A pad or radio was the last thing touched, not the screen
var last_button: int = -1    # Last pad button pressed, for the calibration screen

# USB Radio / Gamepad calibration settings
var use_radio: bool = true
var controller_mode: String = "auto" # "auto" | "gamepad" (Xbox LT/RT) | "rc_radio" (combined trigger)
var device_id: int = 0
var reverse_button: int = JOY_BUTTON_X:
	set(value):
		reverse_button = value
		_reverse_ready = false
var triggers_swapped: bool = false
var steer_axis: int = 0
var steer_min: float = -1.0
var steer_center: float = 0.0
var steer_max: float = 1.0
var steer_invert: bool = false

var throttle_axis: int = 1
var throttle_min: float = -1.0   # Full brake endpoint (or full throttle if inverted)
var throttle_center: float = 0.0
var throttle_max: float = 1.0    # Full throttle endpoint
var throttle_invert: bool = true # Most USB RC dongles / joysticks pull negative Y for forward

# Transmitter-style tuning (works on BOTH RC Radio and Xbox/Gamepad!)
var deadzone: float = 0.045
var steer_trim: float = 0.0      # -0.15 .. +0.15
var steer_dual_rate: float = 1.0 # 0.40 .. 1.00
var steer_expo: float = 0.20     # -0.50 .. +0.50 (positive = softer around center)
var pad_steer_expo: float = 0.40 # The same for a gamepad: a thumbstick moves far less than a steering wheel
var throttle_expo: float = 0.0

# Optional Android touch inputs set by MainHUD
var touch_active: bool = false
var touch_steer: float = 0.0
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_reverse: bool = false

# Smoothed keyboard state so keyboard driving feels controllable too
var _kb_steer: float = 0.0
var _pads_seen: Dictionary = {}  # Device -> name
var _acts_as_pad: Dictionary = {} # Unknown devices that turned out to be gamepads
var _axes_at_rest: Dictionary = {}
var _old_triggers: Dictionary = {} # Readings from before a pad got its right mapping, wrong until the trigger moves
var _reverse_ready: bool = false # False until the button is let go, so the press that picks it doesn't drive the car
var _throttle_down: bool = false
var _throttle_last: bool = false # Throttle was pressed after the reverse button, so it wins
var _kb_throttle: float = 0.0
var _kb_brake: float = 0.0


func load_calibration() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parsed
	use_radio = bool(d.get("use_radio", use_radio))
	controller_mode = str(d.get("controller_mode", controller_mode))
	device_id = int(d.get("device_id", device_id))
	reverse_button = int(d.get("reverse_button", reverse_button))
	triggers_swapped = bool(d.get("triggers_swapped", triggers_swapped))
	steer_axis = int(d.get("steer_axis", steer_axis))
	steer_min = float(d.get("steer_min", steer_min))
	steer_center = float(d.get("steer_center", steer_center))
	steer_max = float(d.get("steer_max", steer_max))
	steer_invert = bool(d.get("steer_invert", steer_invert))
	throttle_axis = int(d.get("throttle_axis", throttle_axis))
	throttle_min = float(d.get("throttle_min", throttle_min))
	throttle_center = float(d.get("throttle_center", throttle_center))
	throttle_max = float(d.get("throttle_max", throttle_max))
	throttle_invert = bool(d.get("throttle_invert", throttle_invert))
	deadzone = float(d.get("deadzone", deadzone))
	steer_trim = float(d.get("steer_trim", steer_trim))
	steer_dual_rate = float(d.get("steer_dual_rate", steer_dual_rate))
	steer_expo = float(d.get("steer_expo", steer_expo))
	pad_steer_expo = float(d.get("pad_steer_expo", steer_expo)) # Once there was one value for both
	throttle_expo = float(d.get("throttle_expo", throttle_expo))


func save_calibration() -> void:
	var d := {
		"use_radio": use_radio,
		"controller_mode": controller_mode,
		"device_id": device_id,
		"reverse_button": reverse_button,
		"triggers_swapped": triggers_swapped,
		"steer_axis": steer_axis,
		"steer_min": steer_min,
		"steer_center": steer_center,
		"steer_max": steer_max,
		"steer_invert": steer_invert,
		"throttle_axis": throttle_axis,
		"throttle_min": throttle_min,
		"throttle_center": throttle_center,
		"throttle_max": throttle_max,
		"throttle_invert": throttle_invert,
		"deadzone": deadzone,
		"steer_trim": steer_trim,
		"steer_dual_rate": steer_dual_rate,
		"steer_expo": steer_expo,
		"pad_steer_expo": pad_steer_expo,
		"throttle_expo": throttle_expo
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d, "\t"))
		f.close()


static func fix_web_triggers() -> void:
	if OS.has_feature("web") and Engine.get_version_info()["hex"] < 0x040400:
		Input.add_joy_mapping(WEB_PAD_MAPPING, true)


## Stores a captured endpoint exactly as the axis read it. Any invert flag is first folded into the
## endpoint order, so what the driver captured as "full throttle" is always full throttle.
func set_endpoint(field: String, raw: float) -> void:
	if field.begins_with("steer"):
		if steer_invert:
			var old_min: float = steer_min
			steer_min = steer_max
			steer_max = old_min
			steer_invert = false
	elif throttle_invert:
		var old_min: float = throttle_min
		throttle_min = throttle_max
		throttle_max = old_min
		throttle_invert = false
	set(field, raw)


func get_connected_devices() -> Array[int]:
	var pads: Array[int] = Input.get_connected_joypads()
	return pads


func is_using_gamepad_triggers(dev: int) -> bool:
	if controller_mode == "gamepad":
		return true
	if controller_mode == "rc_radio":
		return false
	# Auto mode: standard Xbox/PlayStation/8BitDo pads are known to SDL2; RC USB HID dongles are generic
	return Input.is_joy_known(dev) or _acts_as_pad.has(dev)


## Looks for new pads, and at which device the player is using. Call once a frame.
func watch_pads() -> void:
	var pads: Array[int] = Input.get_connected_joypads()
	for dev in _pads_seen.keys():
		if not dev in pads:
			_pads_seen.erase(dev)
			_acts_as_pad.erase(dev)
			_axes_at_rest.erase(dev)
	for dev in pads:
		if not _pads_seen.has(dev):
			_pads_seen[dev] = Input.get_joy_name(dev)
			_axes_at_rest[dev] = _read_axes(dev)
		if not _acts_as_pad.has(dev) and not Input.is_joy_known(dev) and _looks_like_pad(dev):
			_adopt_pad(dev)
		var axes: Array[float] = _read_axes(dev)
		if not pad_in_use or dev != device_id:
			for ax in range(axes.size()):
				if absf(axes[ax] - _axes_at_rest[dev][ax]) > (0.7 if pad_in_use else 0.35):
					_use_pad(dev)
	if pads.is_empty():
		pad_in_use = false


func _looks_like_pad(dev: int) -> bool:
	if controller_mode == "gamepad":
		return true
	var name: String = Input.get_joy_name(dev).to_lower()
	return PAD_NAMES.any(func(n): return name.contains(n)) or PAD_ONLY_BUTTONS.any(func(b): return Input.is_joy_button_pressed(dev, b))


func _adopt_pad(dev: int) -> void:
	_acts_as_pad[dev] = true
	if OS.has_feature("android"):
		Input.add_joy_mapping(ANDROID_PAD_MAPPING % [Input.get_joy_guid(dev), Input.get_joy_name(dev).replace(",", " ")], true)
		_old_triggers[dev] = [Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT), Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT)]
		_axes_at_rest[dev] = _read_axes(dev)


func _use_pad(dev: int) -> void:
	pad_in_use = true
	device_id = dev


## The player went back to the touch screen.
func leave_pad() -> void:
	if pad_in_use:
		pad_in_use = false
		for dev in _axes_at_rest:
			_axes_at_rest[dev] = _read_axes(dev)


static func _read_axes(dev: int) -> Array[float]:
	var out: Array[float] = []
	for ax in range(6):
		out.append(Input.get_joy_axis(dev, ax))
	return out


## Buttons held on any pad, as a set.
func get_pressed_buttons() -> Dictionary:
	var out: Dictionary = {}
	for dev in Input.get_connected_joypads():
		for b in range(BUTTONS_WATCHED):
			if Input.is_joy_button_pressed(dev, b):
				out[b] = true
				last_button = b
				if not pad_in_use: # A pad that is listed twice may have its sticks on the other one
					_use_pad(dev)
	return out


## Left stick of the gamepads, for menus. A radio's wheel and trigger stay out of it.
func get_menu_stick() -> Vector2:
	var out := Vector2.ZERO
	for dev in Input.get_connected_joypads():
		if is_using_gamepad_triggers(dev):
			var v := Vector2(Input.get_joy_axis(dev, JOY_AXIS_LEFT_X), Input.get_joy_axis(dev, JOY_AXIS_LEFT_Y))
			if v.length_squared() > out.length_squared():
				out = v
	return out


## Throttle and brake trigger, 0 to 1 each.
func get_triggers(dev: int) -> Vector2:
	var right: float = _read_trigger(dev, JOY_AXIS_TRIGGER_RIGHT)
	var left: float = _read_trigger(dev, JOY_AXIS_TRIGGER_LEFT)
	return Vector2(left, right) if triggers_swapped else Vector2(right, left)


func _read_trigger(dev: int, axis: JoyAxis) -> float:
	var v: float = Input.get_joy_axis(dev, axis)
	if _old_triggers.has(dev):
		var side: int = axis - JOY_AXIS_TRIGGER_LEFT
		if _old_triggers[dev][side] == v:
			return 0.0
		_old_triggers[dev][side] = NAN
	return clamp(v, 0.0, 1.0)


static func get_button_name(button: int) -> String:
	return BUTTON_NAMES[button] if button >= 0 and button < BUTTON_NAMES.size() else "Button %d" % button


func get_device_label() -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return "No Controller / USB Radio Detected (Keyboard / Touch)"
	var dev: int = device_id if (device_id in pads) else pads[0]
	var mode_tag: String = "Gamepad LT/RT" if is_using_gamepad_triggers(dev) else "RC Radio"
	return "%s [%s]" % [Input.get_joy_name(dev), mode_tag]


## True while the reverse button is held, unless the throttle was pressed after it.
func is_backing_up() -> bool:
	return reverse and not _throttle_last


## Brake for the solver. It must not hold the car while it backs up.
func get_brake() -> float:
	return 0.0 if is_backing_up() else brake


## Throttle for the solver: below 0 while reversing.
func get_drive() -> float:
	return -1.0 if is_backing_up() else throttle


func poll(dt: float, ui_blocking_keyboard: bool) -> void:
	var was_reverse: bool = reverse
	_read_controls(dt, ui_blocking_keyboard)
	var was_down: bool = _throttle_down
	_throttle_down = throttle > (THROTTLE_LET_GO if was_down else THROTTLE_PRESSED)
	if not _throttle_down or not was_reverse:
		_throttle_last = false
	elif not was_down:
		_throttle_last = true


func _read_controls(dt: float, ui_blocking_keyboard: bool) -> void:
	reverse = touch_reverse or (Input.is_key_pressed(KEY_X) and not ui_blocking_keyboard)
	var pads: Array[int] = Input.get_connected_joypads()
	var dev: int = device_id if (device_id in pads) else (pads[0] if not pads.is_empty() else -1)
	var pad_reverse: bool = use_radio and pads.any(func(d): return Input.is_joy_button_pressed(d, reverse_button))
	_reverse_ready = _reverse_ready or not pad_reverse
	reverse = reverse or (pad_reverse and _reverse_ready)
	# 1. Keyboard input (always available as fallback when not typing in UI)
	var kb_s_target: float = 0.0
	var kb_t_target: float = 0.0
	var kb_b_target: float = 0.0
	var kb_used: bool = false

	if not ui_blocking_keyboard:
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kb_s_target -= 1.0
			kb_used = true
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kb_s_target += 1.0
			kb_used = true
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			kb_t_target = 1.0
			kb_used = true
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_SPACE):
			kb_b_target = 1.0
			kb_used = true

	var s_rate: float = 8.0 if kb_s_target != 0.0 else 12.0
	_kb_steer = move_toward(_kb_steer, kb_s_target, s_rate * dt)
	_kb_throttle = move_toward(_kb_throttle, kb_t_target, 9.0 * dt)
	_kb_brake = move_toward(_kb_brake, kb_b_target, 11.0 * dt)

	# 2. Android Touch overlay
	if touch_active:
		steer = _apply_expo(clamp(touch_steer + steer_trim, -1.0, 1.0), steer_expo) * steer_dual_rate
		throttle = _apply_expo_unipolar(clamp(touch_throttle, 0.0, 1.0), throttle_expo)
		brake = clamp(touch_brake, 0.0, 1.0)
		active_source = "Touch"
		return

	# 3. USB RC Transmitter OR Xbox / PlayStation / Android Gamepad
	if use_radio and dev >= 0 and not kb_used:
		if is_using_gamepad_triggers(dev):
			# Xbox / Gamepad Mode: Left Stick X = Steer, RT = Throttle (0..1), LT = Brake/Rev (0..1)
			var raw_stick: float = Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
			if steer_invert:
				raw_stick = -raw_stick
			var norm_s: float = _apply_deadzone(clamp(raw_stick, -1.0, 1.0), max(deadzone, 0.06))
			norm_s = clamp(norm_s + steer_trim, -1.0, 1.0)
			steer = _apply_expo(norm_s, pad_steer_expo) * steer_dual_rate

			var pulls: Vector2 = get_triggers(dev)
			throttle = _apply_expo_unipolar(_apply_deadzone(pulls.x, 0.03), throttle_expo)
			brake = _apply_deadzone(pulls.y, 0.03)
			active_source = "Gamepad (LT/RT)"
			return

		# RC Transmitter HID Mode: single combined steering & throttle/brake trigger axes
		var raw_s: float = Input.get_joy_axis(dev, steer_axis)
		var raw_t: float = Input.get_joy_axis(dev, throttle_axis)

		var norm_s: float = _normalize_calibrated(raw_s, steer_min, steer_center, steer_max)
		if steer_invert:
			norm_s = -norm_s
		norm_s = _apply_deadzone(norm_s, deadzone)
		norm_s = clamp(norm_s + steer_trim, -1.0, 1.0)
		steer = _apply_expo(norm_s, steer_expo) * steer_dual_rate

		var norm_t: float = _normalize_calibrated(raw_t, throttle_min, throttle_center, throttle_max)
		if throttle_invert:
			norm_t = -norm_t
		norm_t = _apply_deadzone(norm_t, deadzone)

		if norm_t >= 0.0:
			throttle = _apply_expo_unipolar(norm_t, throttle_expo)
			brake = 0.0
		else:
			throttle = 0.0
			brake = clamp(-norm_t, 0.0, 1.0)

		active_source = "USB Radio"
		return

	# 4. Fallback to keyboard
	steer = _apply_expo(clamp(_kb_steer + steer_trim, -1.0, 1.0), steer_expo) * steer_dual_rate
	throttle = _kb_throttle
	brake = _kb_brake
	active_source = "Keyboard"


## Maps a raw axis to [-1, 1] from its captured endpoints. The endpoints may be in either order:
## v_max is wherever the axis physically sits at full right / full throttle.
static func _normalize_calibrated(raw: float, v_min: float, v_center: float, v_max: float) -> float:
	var offset: float = raw - v_center
	if offset * (v_max - v_center) >= 0.0:
		return min(abs(offset) / max(abs(v_max - v_center), 0.05), 1.0)
	return -min(abs(offset) / max(abs(v_center - v_min), 0.05), 1.0)


static func _apply_deadzone(v: float, dz: float) -> float:
	if abs(v) <= dz:
		return 0.0
	return sign(v) * ((abs(v) - dz) / max(1.0 - dz, 0.05))


static func _apply_expo(v: float, expo: float) -> float:
	# Standard RC transmitter exponential curve: blends linear and cubic
	var e: float = clamp(expo, -0.6, 0.6)
	return (1.0 - e) * v + e * v * v * v


static func _apply_expo_unipolar(v: float, expo: float) -> float:
	var c: float = clamp(v, 0.0, 1.0)
	var e: float = clamp(expo, -0.6, 0.6)
	return (1.0 - e) * c + e * c * c * c
