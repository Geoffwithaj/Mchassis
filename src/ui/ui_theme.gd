class_name UiTheme
extends RefCounted

## Shared look of the menus: a clear outline round whatever a gamepad or keyboard has picked.

const ORANGE := Color(1.0, 0.478, 0.102)


static func focus_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ORANGE, 0.16)
	sb.border_color = ORANGE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_expand_margin_all(2)
	return sb


## What the pad's buttons do in a menu. Shown while a pad is in use.
static func make_pad_hint() -> Label:
	var l := Label.new()
	l.text = "A select   |   B back   |   LB / RB section   |   Left / right change"
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", ORANGE)
	l.visible = false
	return l


static func make() -> Theme:
	var t := Theme.new()
	for kind in ["Button", "OptionButton", "CheckBox", "ColorPickerButton"]:
		t.set_stylebox("focus", kind, focus_box())
	return t


## For controls that have no outline of their own, such as sliders: the whole row gets one.
static func outline_row(row: Control, control: Control) -> void:
	var box: StyleBoxFlat = focus_box()
	row.draw.connect(func():
		if control.has_focus():
			row.draw_style_box(box, Rect2(Vector2.ZERO, row.size))
	)
	control.focus_entered.connect(row.queue_redraw)
	control.focus_exited.connect(row.queue_redraw)
