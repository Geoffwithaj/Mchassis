class_name RaceBoard
extends PanelContainer

## Position, time left and running order, shown while racing. Each car goes by the color of its paint.

const REFRESH_SECONDS := 0.15

var _lbl_place: Label
var _lbl_clock: Label
var _rows: GridContainer
var _wait: float = 0.0


func _init() -> void:
	add_theme_stylebox_override("panel", UiTheme.hud_box())
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vb := VBoxContainer.new()
	add_child(vb)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	vb.add_child(top)
	_lbl_place = _add_label(top, 26, UiTheme.ORANGE)
	_lbl_clock = _add_label(top, 26, UiTheme.WHITE)
	_rows = GridContainer.new()
	_rows.columns = 4
	_rows.add_theme_constant_override("h_separation", 10)
	_rows.add_theme_constant_override("v_separation", 0)
	vb.add_child(_rows)


func show_race(race: Race, dt: float) -> void:
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = REFRESH_SECONDS
	_lbl_place.text = "P%d / %d" % [race.get_place(race.player), race.entries.size()]
	var left: int = ceili(race.get_time_left())
	_lbl_clock.text = "%d:%02d" % [left / 60, left % 60] if left > 0 else "Last lap"
	if _rows.get_child_count() != race.entries.size() * 4:
		for c in _rows.get_children():
			_rows.remove_child(c)
			c.queue_free()
		for _e in race.entries:
			_add_label(_rows, 14, UiTheme.SOFT)
			_rows.add_child(make_swatch())
			_add_label(_rows, 14, UiTheme.WHITE).custom_minimum_size.x = 64
			_add_label(_rows, 14, UiTheme.SOFT)
	for i in range(race.order.size()):
		var e: Dictionary = race.order[i]
		_rows.get_child(i * 4).text = str(i + 1)
		paint_swatch(_rows.get_child(i * 4 + 1), e)
		var name: Label = _rows.get_child(i * 4 + 2)
		name.text = e["name"]
		name.add_theme_color_override("font_color", UiTheme.ORANGE if e["car"] == race.player else UiTheme.WHITE)
		_rows.get_child(i * 4 + 3).text = "Finished" if e["done"] else ("%d lap%s" % [e["laps"], "" if e["laps"] == 1 else "s"] if i == 0 else race.describe_gap(e))


static func make_swatch() -> Control:
	var hold := CenterContainer.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := Panel.new()
	var look: StyleBoxFlat = UiTheme.box(Color.WHITE, 3, Vector2.ZERO)
	look.border_color = UiTheme.SOFT # Dark paint would be lost on the panel
	look.set_border_width_all(1)
	dot.add_theme_stylebox_override("panel", look)
	dot.custom_minimum_size = Vector2(13, 13)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.add_child(dot)
	return hold


static func paint_swatch(swatch: Control, e: Dictionary) -> void:
	swatch.get_child(0).get_theme_stylebox("panel").bg_color = get_color(e)


static func get_color(e: Dictionary) -> Color:
	var cfg: ChassisConfig = e["car"].cfg
	return BodyBuilder.get_paint(cfg.body_color_id, cfg.body_trim_color)["main"]


func _add_label(parent: Control, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	parent.add_child(l)
	return l
