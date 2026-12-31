class_name TouchControls
extends Control

## On-screen steering and throttle for phones and tablets. Each side is a self-centring stick that starts
## wherever the thumb lands, so both can be held at once and there is nothing to aim for.
##   left side: slide left / right to steer     right side: slide up for throttle, down for brake
##   Reverse: a button beside the throttle, held to back up

signal touched()

const TRAVEL := 95.0        # Thumb travel for full lock / full brake, in UI units
const TRAVEL_THROTTLE := 140.0 # Longer, so there is room to hold part throttle
const ZONE_TOP := 0.36      # Touches above this fraction of the screen are left to the buttons
const NO_FINGER := -1
const REVERSE_RADIUS := 38.0

const BASE := Color(0.85, 0.92, 1.0, 0.13)
const EDGE := Color(0.85, 0.92, 1.0, 0.45)
const KNOB := Color(0.92, 0.96, 1.0, 0.80)
const KNOB_THROTTLE := Color(1.0, 0.478, 0.102, 0.90)
const KNOB_BRAKE := Color(1.0, 0.35, 0.30, 0.85)

var active: bool = false : set = set_active
var steer: float = 0.0
var drive: float = 0.0      # +1 full throttle .. -1 full brake

var reverse: bool:
	get: return _finger_reverse != NO_FINGER

var _fade: Tween
var _finger_reverse: int = NO_FINGER
var _finger_steer: int = NO_FINGER
var _finger_drive: int = NO_FINGER
var _origin_steer := Vector2.ZERO
var _origin_drive := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = active
	resized.connect(release)


func set_active(on: bool) -> void:
	if active == on:
		return
	active = on
	if _fade != null:
		_fade.kill()
	if on:
		visible = true
		modulate.a = 1.0
	elif visible:
		_fade = create_tween()
		_fade.tween_property(self, "modulate:a", 0.0, 0.35)
		_fade.tween_callback(hide)
	release()


func is_held() -> bool:
	return _finger_steer != NO_FINGER or _finger_drive != NO_FINGER or reverse


func release() -> void:
	_finger_steer = NO_FINGER
	_finger_drive = NO_FINGER
	_finger_reverse = NO_FINGER
	steer = 0.0
	drive = 0.0
	queue_redraw()


func _notification(what: int) -> void:
	# The browser or phone never reports the finger lifting once the app loses focus
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		release()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touched.emit()
			if active and event.position.y > size.y * ZONE_TOP:
				if event.position.distance_to(_reverse_centre()) < REVERSE_RADIUS + 6.0:
					_finger_reverse = event.index
				elif event.position.x < size.x * 0.5:
					if _finger_steer == NO_FINGER:
						_finger_steer = event.index
						_origin_steer = event.position
				elif _finger_drive == NO_FINGER:
					_finger_drive = event.index
					_origin_drive = event.position
		elif event.index == _finger_reverse:
			_finger_reverse = NO_FINGER
		elif event.index == _finger_steer:
			_finger_steer = NO_FINGER
			steer = 0.0
		elif event.index == _finger_drive:
			_finger_drive = NO_FINGER
			drive = 0.0
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == _finger_steer:
			steer = clamp((event.position.x - _origin_steer.x) / TRAVEL, -1.0, 1.0)
			queue_redraw()
		elif event.index == _finger_drive:
			var up: float = _origin_drive.y - event.position.y
			drive = clamp(up / (TRAVEL_THROTTLE if up > 0.0 else TRAVEL), -1.0, 1.0)
			queue_redraw()


func _reverse_centre() -> Vector2:
	return Vector2(size.x - 200.0, size.y - 110.0)


func _draw() -> void:
	var rest_y: float = size.y - 135.0
	var s: Vector2 = _origin_steer if _finger_steer != NO_FINGER else Vector2(145.0, rest_y)
	var d: Vector2 = _origin_drive if _finger_drive != NO_FINGER else Vector2(size.x - 100.0, rest_y)
	_draw_slot(s - Vector2(TRAVEL, 0.0), s + Vector2(TRAVEL, 0.0))
	_draw_slot(d - Vector2(0.0, TRAVEL_THROTTLE), d + Vector2(0.0, TRAVEL))
	draw_circle(s + Vector2(steer * TRAVEL, 0.0), 32.0, KNOB)
	draw_circle(d - Vector2(0.0, drive * (TRAVEL_THROTTLE if drive > 0.0 else TRAVEL)), 32.0, KNOB if abs(drive) < 0.02 else (KNOB_THROTTLE if drive > 0.0 else KNOB_BRAKE))
	var font := get_theme_default_font()
	draw_circle(_reverse_centre(), REVERSE_RADIUS, KNOB_BRAKE if reverse else Color(0.043, 0.086, 0.157, 0.50))
	draw_arc(_reverse_centre(), REVERSE_RADIUS, 0.0, TAU, 40, EDGE, 2.0, true)
	draw_string(font, _reverse_centre() + Vector2(-REVERSE_RADIUS, 5.0), "Reverse", HORIZONTAL_ALIGNMENT_CENTER, REVERSE_RADIUS * 2.0, 15, Color(0.92, 0.96, 1.0, 0.9))
	if not is_held():
		draw_string(font, s + Vector2(-60.0, -52.0), "Steer", HORIZONTAL_ALIGNMENT_CENTER, 120.0, 15, EDGE)
		draw_string(font, d + Vector2(-190.0, -TRAVEL_THROTTLE + 6.0), "Throttle", HORIZONTAL_ALIGNMENT_RIGHT, 140.0, 15, EDGE)
		draw_string(font, d + Vector2(-190.0, TRAVEL + 6.0), "Brake", HORIZONTAL_ALIGNMENT_RIGHT, 140.0, 15, EDGE)


func _draw_slot(from: Vector2, to: Vector2) -> void:
	for part in [[43.0, EDGE], [41.0, Color(0.043, 0.086, 0.157, 0.50)], [41.0, BASE]]:
		var r: float = part[0]
		var box := StyleBoxFlat.new()
		box.bg_color = part[1] if part[1] != EDGE else Color.TRANSPARENT
		box.border_color = EDGE
		box.set_border_width_all(2 if part[1] == EDGE else 0)
		box.set_corner_radius_all(int(r))
		draw_style_box(box, Rect2(from - Vector2(r, r), to - from + Vector2(r, r) * 2.0))
