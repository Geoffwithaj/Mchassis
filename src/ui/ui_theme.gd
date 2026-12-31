class_name UiTheme
extends RefCounted

## The look of every screen: navy, orange and white, as in the MRC logo. Whatever a gamepad or keyboard has picked gets a
## clear orange outline.

const ORANGE := Color(1.0, 0.478, 0.102)
const WHITE := Color(0.96, 0.97, 0.99)
const SOFT := Color(0.70, 0.77, 0.87)        # Secondary text
const NAVY := Color(0.043, 0.086, 0.157)     # Panels
const RAISED := Color(0.098, 0.176, 0.298)   # Buttons
const LIFTED := Color(0.140, 0.245, 0.405)
const LINE := Color(0.200, 0.318, 0.494)
const GLASS := 0.78                          # Panels over the game


static func box(color: Color, radius: int = 6, margin := Vector2(12, 6)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin.x
	sb.content_margin_right = margin.x
	sb.content_margin_top = margin.y
	sb.content_margin_bottom = margin.y
	return sb


static func focus_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ORANGE, 0.16)
	sb.border_color = ORANGE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.set_expand_margin_all(2)
	return sb


## Panel over the game, with the logo's orange stripe down its side.
static func hud_box(stripe: bool = true) -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(Color(NAVY, GLASS), 6, Vector2(14, 9))
	if stripe:
		sb.border_color = ORANGE
		sb.border_width_left = 4
	return sb


## Body of a full-screen menu.
static func menu_box() -> StyleBoxFlat:
	var sb: StyleBoxFlat = box(Color(NAVY, 0.98), 10, Vector2(20, 14))
	sb.border_color = ORANGE
	sb.border_width_top = 4
	return sb


## What the pad's buttons do in a menu. Shown while a pad is in use.
static func make_pad_hint() -> Label:
	var l := Label.new()
	l.text = "A select   |   B back   |   LB / RB section   |   Left / right change"
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", ORANGE)
	l.visible = false
	return l


## The one button that matters most on a screen.
static func make_primary(b: Button) -> void:
	for state in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(state, box(ORANGE if state == "normal" else (ORANGE.lightened(0.15) if state == "hover" else ORANGE.darkened(0.2)), 6, Vector2(18, 6)))
	for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(state, Color(0.05, 0.08, 0.14))


static func make() -> Theme:
	var t := Theme.new()
	for kind in ["Button", "OptionButton", "CheckBox", "ColorPickerButton"]:
		t.set_stylebox("focus", kind, focus_box())
	for kind in ["Button", "OptionButton", "ColorPickerButton"]:
		t.set_stylebox("normal", kind, box(RAISED))
		t.set_stylebox("hover", kind, box(LIFTED))
		t.set_stylebox("pressed", kind, box(LIFTED.lightened(0.08)))
		t.set_stylebox("disabled", kind, box(Color(RAISED, 0.45)))
	for kind in ["Button", "OptionButton", "CheckBox", "Label"]:
		t.set_color("font_color", kind, WHITE)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", ORANGE)
	t.set_icon("unchecked", "CheckBox", _tick_box(false))
	t.set_icon("checked", "CheckBox", _tick_box(true))
	t.set_stylebox("panel", "PopupMenu", box(Color(RAISED, 1.0), 6, Vector2(8, 8)))
	t.set_stylebox("hover", "PopupMenu", box(LINE, 4))
	t.set_constant("v_separation", "PopupMenu", 10)
	t.set_stylebox("slider", "HSlider", box(RAISED, 4, Vector2(4, 4)))
	t.set_stylebox("grabber_area", "HSlider", box(ORANGE, 4, Vector2(4, 4)))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ORANGE.lightened(0.15), 4, Vector2(4, 4)))
	t.set_stylebox("background", "ProgressBar", box(RAISED, 4, Vector2.ZERO))
	t.set_stylebox("fill", "ProgressBar", box(ORANGE, 4, Vector2.ZERO))
	t.set_stylebox("scroll", "VScrollBar", box(Color(RAISED, 0.5), 4, Vector2(4, 4)))
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		t.set_stylebox(state, "VScrollBar", box(LINE if state == "grabber" else ORANGE, 4, Vector2(4, 4)))
	var line := StyleBoxLine.new()
	line.color = Color(LINE, 0.6)
	t.set_stylebox("separator", "HSeparator", line)
	return t


static func _tick_box(on: bool) -> ImageTexture:
	var img := Image.create(20, 20, false, Image.FORMAT_RGBA8)
	img.fill(ORANGE if on else SOFT)
	img.fill_rect(Rect2i(2, 2, 16, 16), NAVY)
	if on:
		img.fill_rect(Rect2i(5, 5, 10, 10), ORANGE)
	return ImageTexture.create_from_image(img)


## For controls that have no outline of their own, such as sliders: the whole row gets one.
static func outline_row(row: Control, control: Control) -> void:
	var outline: StyleBoxFlat = focus_box()
	row.draw.connect(func():
		if control.has_focus():
			row.draw_style_box(outline, Rect2(Vector2.ZERO, row.size))
	)
	control.focus_entered.connect(row.queue_redraw)
	control.focus_exited.connect(row.queue_redraw)
