class_name RadioInput
extends RefCounted

## Handles Windows & Android USB RC Transmitter HID adapters (VRC-3NT, FlySky/RadioMaster USB,
## Arduino/ATmega32U4 PWM dongles, standard gamepads), plus keyboard & Android touch fallback.
## Persists radio calibration (endpoints, center, invert, trim, D/R, Expo) to user://radio_calibration.json.

const SAVE_PATH := "user://radio_calibration.json"

## Godot before 4.4 sends a browser gamepad's triggers as axes 6 and 7 but its own mapping expects buttons, so they do
## nothing. This is that mapping with the triggers corrected. The + means 0 to 1; without it they rest at half.
const WEB_PAD_MAPPING := "standard,Standard Gamepad Mapping,leftx:a0,lefty:a1,rightx:a2,righty:a3,lefttrigger:+a6,righttrigger:+a7,a:b0,b:b1,x:b2,y:b3,leftshoulder:b4,rightshoulder:b5,back:b8,start:b9,leftstick:b10,rightstick:b11,dpup:b12,dpdown:b13,dpleft:b14,dpright:b15,guide:b16,platform:Web"

# Active calibrated outputs
var steer: float = 0.0       # [-1 = Full Left, +1 = Full Right]
var throttle: float = 0.0    # [0..1]
var brake: float = 0.0       # [0..1]
var reverse: bool = false    # Reverse button held. Throttle and brake come first
var active_source: String = "Keyboard"

# USB Radio / Gamepad calibration settings
var use_radio: bool = true
var controller_mode: String = "auto" # "auto" | "gamepad" (Xbox LT/RT) | "rc_radio" (combined trigger)
var device_id: int = 0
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
var throttle_expo: float = 0.0

# Optional Android touch inputs set by MainHUD
var touch_active: bool = false
var touch_steer: float = 0.0
var touch_throttle: float = 0.0
var touch_brake: float = 0.0
var touch_reverse: bool = false

# Smoothed keyboard state so keyboard driving feels controllable too
var _kb_steer: float = 0.0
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
	throttle_expo = float(d.get("throttle_expo", throttle_expo))


func save_calibration() -> void:
	var d := {
		"use_radio": use_radio,
		"controller_mode": controller_mode,
		"device_id": device_id,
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
	return Input.is_joy_known(dev)


func get_device_label() -> String:
	var pads: Array[int] = Input.get_connected_joypads()
	if pads.is_empty():
		return "No Controller / USB Radio Detected (Keyboard / Touch)"
	var dev: int = device_id if (device_id in pads) else pads[0]
	var mode_tag: String = "Gamepad LT/RT" if is_using_gamepad_triggers(dev) else "RC Radio"
	return "%s [%s]" % [Input.get_joy_name(dev), mode_tag]


## Throttle for the solver: below 0 while reversing.
func get_drive() -> float:
	return -1.0 if reverse and throttle < 0.05 and brake < 0.05 else throttle


func poll(dt: float, ui_blocking_keyboard: bool) -> void:
	reverse = touch_reverse or (Input.is_key_pressed(KEY_X) and not ui_blocking_keyboard)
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
	var pads: Array[int] = Input.get_connected_joypads()
	if use_radio and not pads.is_empty() and not kb_used:
		var dev: int = device_id if (device_id in pads) else pads[0]

		if is_using_gamepad_triggers(dev):
			# Xbox / Gamepad Mode: Left Stick X = Steer, RT = Throttle (0..1), LT = Brake/Rev (0..1)
			var raw_stick: float = Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
			if steer_invert:
				raw_stick = -raw_stick
			var norm_s: float = _apply_deadzone(clamp(raw_stick, -1.0, 1.0), max(deadzone, 0.06))
			norm_s = clamp(norm_s + steer_trim, -1.0, 1.0)
			steer = _apply_expo(norm_s, steer_expo) * steer_dual_rate

			var rt: float = clamp(Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_RIGHT), 0.0, 1.0)
			var lt: float = clamp(Input.get_joy_axis(dev, JOY_AXIS_TRIGGER_LEFT), 0.0, 1.0)
			rt = _apply_deadzone(rt, 0.03)
			lt = _apply_deadzone(lt, 0.03)
			throttle = _apply_expo_unipolar(rt, throttle_expo)
			brake = lt
			reverse = reverse or Input.is_joy_button_pressed(dev, JOY_BUTTON_X)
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
