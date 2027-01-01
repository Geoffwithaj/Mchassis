class_name MenuPad
extends RefCounted

## Turns gamepad buttons into presses the game can use, and drives the menus with them.
## D-pad or left stick moves, A selects, B goes back, LB / RB jump between sections, left / right change a slider or option.
## Godot's own pad handling is switched off, so that each press counts once whatever window has the focus.

const STICK_ON := 0.6
const STICK_OFF := 0.35
const FIRST_REPEAT := 0.38      # s
const REPEAT := 0.10
const FAST_REPEAT := 0.045      # For long sliders, once held for a while
const FAST_AFTER := 1.2
const DPAD := {JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN, JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT}
const ACTIONS := {Vector2i.UP: "ui_up", Vector2i.DOWN: "ui_down", Vector2i.LEFT: "ui_left", Vector2i.RIGHT: "ui_right"}

var _held: Dictionary = {}      # Buttons down at the last look
var _direction := Vector2i.ZERO
var _held_for: float = 0.0
var _next_step: float = 0.0


func _init() -> void:
	for action in InputMap.get_actions():
		if str(action).begins_with("ui_"):
			for event in InputMap.action_get_events(action):
				if event is InputEventJoypadButton or event is InputEventJoypadMotion:
					InputMap.action_erase_event(action, event)


## Buttons that went down since the last call, on any pad.
func get_new_presses(radio: RadioInput) -> Array[int]:
	var down: Dictionary = radio.get_pressed_buttons()
	var fresh: Array[int] = []
	for button in down:
		if not _held.has(button):
			fresh.append(button)
	_held = down
	return fresh


## Moves through an open menu. True if B should close it.
func steer_menu(menu: Node, radio: RadioInput, presses: Array[int], dt: float) -> bool:
	var focus: Control = menu.get_viewport().gui_get_focus_owner()
	if focus != null and not menu.is_ancestor_of(focus):
		focus = null
	var popup: Window = _get_popup(focus)

	var way: Vector2i = _read_direction(radio)
	if way != _direction:
		_direction = way
		_held_for = 0.0
		_next_step = 0.0
	if way != Vector2i.ZERO:
		if _held_for >= _next_step:
			_next_step = _held_for + (FIRST_REPEAT if _held_for == 0.0 else (FAST_REPEAT if _held_for > FAST_AFTER and focus is Slider else REPEAT))
			_move(menu, focus, popup, way)
		_held_for += dt

	for button in presses:
		match button:
			JOY_BUTTON_A:
				if focus == null:
					menu.focus_first()
				else:
					_send("ui_accept")
			JOY_BUTTON_B:
				if popup == null:
					return true
				_send("ui_cancel")
			JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER:
				if popup == null:
					_jump_section(menu, focus, -1 if button == JOY_BUTTON_LEFT_SHOULDER else 1)
	return false


func _move(menu: Node, focus: Control, popup: Window, way: Vector2i) -> void:
	if focus == null:
		menu.focus_first()
	elif popup == null and way.x != 0 and focus is OptionButton:
		var idx: int = clampi(focus.selected + way.x, 0, focus.item_count - 1)
		if idx != focus.selected:
			focus.select(idx)
			focus.item_selected.emit(idx)
	elif popup == null and way.x != 0 and focus is ColorPickerButton:
		var c: Color = focus.color
		focus.color = Color.from_hsv(fposmod(c.h + way.x / 36.0, 1.0), max(c.s, 0.5), max(c.v, 0.3))
		focus.color_changed.emit(focus.color)
	else:
		_send(ACTIONS[way])


func _read_direction(radio: RadioInput) -> Vector2i:
	for button in DPAD:
		if _held.has(button):
			return DPAD[button]
	var stick: Vector2 = radio.get_menu_stick()
	var size: float = max(absf(stick.x), absf(stick.y))
	if size < (STICK_ON if _direction == Vector2i.ZERO else STICK_OFF):
		return Vector2i.ZERO
	return Vector2i(int(signf(stick.x)), 0) if absf(stick.x) > absf(stick.y) else Vector2i(0, int(signf(stick.y)))


## Controls that start a section carry a "section" mark.
func _jump_section(menu: Node, focus: Control, way: int) -> void:
	var starts: Array = menu.find_children("*", "Control", true, false).filter(func(c): return c.has_meta("section") and c.is_visible_in_tree())
	if starts.is_empty():
		return
	var here: float = focus.global_position.y if focus != null else -INF
	var target: Control = starts[0] if way < 0 else starts[-1]
	for i in range(starts.size()):
		var c: Control = starts[i if way > 0 else starts.size() - 1 - i]
		if (c.global_position.y - here) * way > 4.0:
			target = c
			break
	target.grab_focus()
	var scroll: Node = target.get_parent()
	while scroll != null and not scroll is ScrollContainer:
		scroll = scroll.get_parent()
	if scroll != null: # Bring the whole section into view, heading first
		var down: float = target.global_position.y - scroll.get_child(0).global_position.y
		await menu.get_tree().process_frame # The list's own scrolling to the focus comes first
		scroll.scroll_vertical = int(down - 44.0)


static func _get_popup(focus: Control) -> Window:
	if focus is OptionButton or focus is ColorPickerButton:
		var popup: Window = focus.get_popup()
		if popup != null and popup.visible:
			return popup
	return null


static func _send(action: String) -> void:
	for pressed in [true, false]:
		var event := InputEventAction.new()
		event.action = action
		event.pressed = pressed
		Input.parse_input_event(event)
