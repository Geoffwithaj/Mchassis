class_name InputBars
extends Control

## What the radio is sending: steering from the middle, throttle and brake (or reverse) from the left.

const BAR_H := 10.0
const STEP := 24.0
const NAMES: Array[String] = ["Steer", "Throttle", "Brake"]
const LEFT := 62.0
const BRAKE := Color(0.95, 0.27, 0.24)

var _values := Vector3.ZERO


func _init() -> void:
	custom_minimum_size = Vector2(228, STEP * 3.0 - 6.0)
	mouse_filter = MOUSE_FILTER_IGNORE


func show_input(steer: float, throttle: float, brake: float) -> void:
	var now := Vector3(steer, throttle, brake).snappedf(0.01)
	if now != _values: # Redrawn only on change
		_values = now
		queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var long: float = size.x - LEFT
	for i in range(3):
		var y: float = i * STEP + 4.0
		draw_string(font, Vector2(0, y + BAR_H), NAMES[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, UiTheme.SOFT)
		draw_rect(Rect2(LEFT, y, long, BAR_H), Color(UiTheme.LINE, 0.55))
	var mid: float = LEFT + long * 0.5
	var turn: float = _values.x * long * 0.5
	draw_rect(Rect2(minf(mid, mid + turn), 4.0, absf(turn), BAR_H), UiTheme.WHITE)
	draw_rect(Rect2(mid - 1.0, 2.0, 2.0, BAR_H + 4.0), UiTheme.SOFT)
	draw_rect(Rect2(LEFT, STEP + 4.0, long * _values.y, BAR_H), UiTheme.ORANGE)
	draw_rect(Rect2(LEFT, STEP * 2.0 + 4.0, long * _values.z, BAR_H), BRAKE)
