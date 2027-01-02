class_name MainMenu
extends CanvasLayer

## The first screen: practice, race, lap records and settings. The track shows behind it.
## Home, Race, Race Meeting, Settings and a race's pause and results are pages of the same panel; lap records and controls have screens of their own.

signal practice_requested()
signal race_requested(race: Dictionary)
signal records_requested()
signal controls_requested()
signal resume_requested()
signal leave_race_requested()
signal meeting_requested(race: Dictionary)
signal heat_requested()
signal heat_done_requested()

const LOGO: Texture2D = preload("res://icon.svg")
const MAX_CARS := 5
const PLACES: Array[String] = ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th", "8th", "9th", "10th", "11th", "12th"]
const MINUTES: Array[int] = [2, 3, 5, 8, 10]
## How good the other drivers are, as [label, skill of the slowest, skill of the best]
const LEVELS: Array = [["New to it", -1.0, -0.7], ["Beginners", -0.7, -0.35], ["Club racers", -0.35, 0.2], ["Front runners", 0.6, 1.0], ["A mix of everyone", -1.0, 1.0]]

var pad_hint: Label
var sound: CarSound
var hud: MainHUD
## The race being set up: track, class, car ("now" = as it is, "saved:<name>" or "kit:<chassis>"), cars (with the player's), minutes and level (an index into LEVELS)
var race: Dictionary = {"track": "", "class": "", "car": "now", "cars": MAX_CARS, "minutes": 5, "level": 1}

## The race day under way, or the last one, until a new one is started
var meeting: Meeting
var in_heat: bool = false        # The race being driven is one of its heats

var _cfg: ChassisConfig
var _shown_race: Race           # For the results
var _tracks: Array[Dictionary] = TrackData.list_tracks()
var _panel: PanelContainer
var _page_vb: VBoxContainer
var _page: String = "home"
var _came_from: String = ""     # The button that opened this page
var _logo: TextureRect
var _notice: Label
var _screen := Vector2(1280, 720)
var upright: bool = false


func _ready() -> void:
	layer = 18
	visible = false
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", UiTheme.menu_box())
	_panel.theme = UiTheme.make()
	add_child(_panel)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_panel.add_child(scroll)
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	scroll.add_child(vb)
	_logo = TextureRect.new()
	_logo.texture = LOGO
	_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vb.add_child(_logo)
	_page_vb = VBoxContainer.new()
	_page_vb.add_theme_constant_override("separation", 10)
	vb.add_child(_page_vb)
	pad_hint = UiTheme.make_pad_hint()
	pad_hint.text = "A select   |   B back   |   Left / right change"
	pad_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(pad_hint)


## Touch users get no highlight until a pad or keyboard asks for one.
func open(cfg: ChassisConfig, track_id: String, highlight: bool) -> void:
	_cfg = cfg
	race["track"] = track_id
	race["class"] = cfg.class_id
	race["car"] = "now"
	visible = true
	_show_page("home", highlight)


func open_pause(highlight: bool) -> void:
	visible = true
	_show_page("paused", highlight)


## Also brings the results up to date, as cars finish.
func open_results(done: Race, highlight: bool) -> void:
	_shown_race = done
	visible = true
	_show_page("results", highlight)


func open_meeting(highlight: bool) -> void:
	visible = true
	_show_page("meeting", highlight)


func is_showing_results() -> bool:
	return visible and _page == "results"


## Shows the menu again after one of the other screens, on the button that led there.
func come_back(highlight: bool) -> void:
	visible = true
	if highlight:
		focus_first()


func fit(screen: Vector2) -> void:
	_screen = screen
	upright = screen.x < screen.y
	var wide: float = minf(520.0, screen.x - 24.0) if upright else clampf(screen.x * 0.36, 380.0, 470.0)
	_panel.position = Vector2((screen.x - wide) * 0.5 if upright else screen.x * 0.04, screen.y * (0.36 if upright else 0.05))
	_panel.size = Vector2(wide, screen.y * (0.61 if upright else 0.90))
	_size_logo()


func focus_first() -> void:
	var first: Control = null
	for c in _page_vb.find_children("*", "Control", true, false):
		if c.has_meta("row"):
			if c.get_meta("row") == _came_from:
				c.grab_focus()
				return
			if first == null:
				first = c
	if first != null:
		first.grab_focus()


## Back to the first page, or out of a race's pages. False on the first page.
func go_back() -> bool:
	if _page == "home":
		return false
	if _page == "paused":
		resume_requested.emit()
		return true
	if _page == "results":
		if in_heat:
			heat_done_requested.emit()
		else:
			leave_race_requested.emit()
		return true
	if _page == "new_meeting" and meeting != null:
		_show_page("meeting", _is_highlighted(), "new")
		return true
	_show_page("home", _is_highlighted(), "meeting" if _page == "new_meeting" else _page)
	return true


func show_notice(text: String) -> void:
	_notice.text = text


func _show_page(page: String, highlight: bool, came_from: String = "") -> void:
	_page = page
	_came_from = came_from
	if page == "meeting" and came_from == "":
		_came_from = "new" if meeting.over else "heat"
	for c in _page_vb.get_children():
		_page_vb.remove_child(c)
		c.queue_free()
	match page:
		"home": _build_home()
		"race": _build_race()
		"new_meeting": _build_new_meeting()
		"meeting": _build_meeting()
		"settings": _build_settings()
		"paused": _build_pause()
		"results": _build_results()
	_notice = _add_text("", UiTheme.ORANGE)
	_size_logo()
	if highlight:
		focus_first()


func _size_logo() -> void:
	_logo.visible = _page == "home"
	_logo.custom_minimum_size = Vector2(0.0, _screen.y * (0.20 if upright else 0.28))


func _build_home() -> void:
	UiTheme.make_primary(_add_button("Practice", "practice", func(): practice_requested.emit()))
	_add_button("Race", "race", func(): _show_page("race", _is_highlighted()))
	_add_button("Race Meeting", "meeting", func(): _show_page("new_meeting" if meeting == null else "meeting", _is_highlighted()))
	_add_button("Lap Records", "records", func():
		_came_from = "records"
		records_requested.emit()
	)
	_add_button("Settings", "settings", func(): _show_page("settings", _is_highlighted()))
	var version: Label = _add_text("Version %s" % LapRecords.get_version(), UiTheme.SOFT)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _build_race() -> void:
	_add_heading("Race")
	_add_car_choices()
	_add_choice("Cars", range(2, MAX_CARS + 1).map(func(n): return "You and %d other%s" % [n - 1, "" if n == 2 else "s"]), int(race["cars"]) - 2, func(i: int): race["cars"] = i + 2)
	_add_choice("Length", MINUTES.map(func(m): return "%d minutes" % m), MINUTES.find(race["minutes"]), func(i: int): race["minutes"] = MINUTES[i])
	_add_choice("Other drivers", LEVELS.map(func(l): return l[0]), race["level"], func(i: int): race["level"] = i)
	UiTheme.make_primary(_add_button("Start Race", "start", func(): race_requested.emit(race)))
	_put_back_beside()


func _add_car_choices() -> void:
	var rules: Dictionary = _fit_race_to_track()
	_add_choice("Track", _tracks.map(func(t): return t["label"]), _find_track(), func(i: int):
		race["track"] = _tracks[i]["id"]
		_rebuild("Track")
	)
	var classes: Array = rules["classes"]
	_add_choice("Class", classes.map(func(c): return _cfg.class_catalog[c]["title"]), classes.find(race["class"]), func(i: int):
		race["class"] = classes[i]
		_rebuild("Class")
	)
	var cars: Array = rules["cars"]
	_add_choice("Your car", cars.map(func(c): return c[1]), cars.map(func(c): return c[0]).find(race["car"]), func(i: int): race["car"] = cars[i][0])


func _build_new_meeting() -> void:
	_add_heading("Race Meeting")
	_add_car_choices()
	_add_text("A club race day with 12 drivers. Three rounds of %d minutes, in two heats of 6. Your best round counts: most laps, then the shortest time. The top 6 go to the A main and the rest to the B main, %d minutes each." % [Meeting.HEAT_MINUTES, Meeting.MAIN_MINUTES], UiTheme.SOFT)
	UiTheme.make_primary(_add_button("Start Meeting", "start", func(): meeting_requested.emit(race)))
	_put_back_beside()


## The standings, and the way to the next heat.
func _build_meeting() -> void:
	var m: Meeting = meeting
	var ranking: Array = m.get_ranking()
	var place: int = ranking.find(m.you) + 1
	if m.over:
		_add_heading("Meeting over: you are %s of %d" % [PLACES[place - 1], ranking.size()])
	elif not m.is_qualifying():
		_add_heading("Qualified %s: you are in the %s main" % [PLACES[place - 1], m.get_main(m.you)])
	elif m.rounds_done > 0:
		_add_heading("After round %d of %d: you are %s" % [m.rounds_done, Meeting.ROUNDS, PLACES[place - 1]])
	else:
		_add_heading("Race Meeting: the heats")
	var grid: GridContainer = _add_grid(6, 1)
	for title in ["", "", "", "Main" if not m.is_qualifying() else "Heat", "Result" if m.over else "Last round", "Best lap" if m.over else "Best round"]:
		_add_cell(grid, title, UiTheme.SOFT)
	for i in range(ranking.size()):
		var d: Dictionary = ranking[i]
		var color: Color = UiTheme.ORANGE if d == m.you else UiTheme.WHITE
		_add_cell(grid, str(i + 1) if m.rounds_done > 0 else "", color)
		_add_swatch(grid, d["cfg"])
		_add_cell(grid, d["name"], color).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add_cell(grid, m.get_main(d) if not m.is_qualifying() else str(d["heat"] + 1), color)
		_add_cell(grid, _describe_result(d["last"]), color)
		_add_cell(grid, LapTimer.format_time(d["last"]["best"]) if m.over else _describe_result(d["round"]), color)
	if m.over:
		UiTheme.make_primary(_add_button("New Meeting", "new", func(): _show_page("new_meeting", _is_highlighted())))
		_put_back_beside()
		return
	UiTheme.make_primary(_add_button("Start %s" % m.describe_next(), "heat", func(): heat_requested.emit()))
	_put_back_beside()
	_add_button("Start a New Meeting", "new", func(): _show_page("new_meeting", _is_highlighted()))
	if m.rounds_done == 0:
		_add_text("You can practice or change your setup between heats, from the main menu.", UiTheme.SOFT)


static func _describe_result(r: Dictionary) -> String:
	return "%d / %s" % [r["laps"], LapTimer.format_time(r["time"])] if r["laps"] > 0 else "-"


func _build_pause() -> void:
	_add_heading("Race paused")
	UiTheme.make_primary(_add_button("Carry On", "resume", func(): resume_requested.emit()))
	if in_heat:
		_add_button("Retire from This Race", "retire", func(): heat_done_requested.emit())
		return
	_add_button("Start Again", "again", func(): race_requested.emit(race))
	_add_button("Leave Race", "leave", func(): leave_race_requested.emit())


func _build_results() -> void:
	var mine: Dictionary = _shown_race.get_entry(_shown_race.player)
	var place: int = _shown_race.get_place(_shown_race.player)
	_add_heading("You finished %s" % PLACES[place - 1] if mine["done"] else "You didn't finish")
	if in_heat:
		_add_text(meeting.describe_next(), UiTheme.SOFT)
	var grid: GridContainer = _add_grid(6, 6)
	for title in ["", "", "", "Laps", "Time", "Best lap"]:
		_add_cell(grid, title, UiTheme.SOFT)
	for i in range(_shown_race.order.size()):
		var e: Dictionary = _shown_race.order[i]
		var color: Color = UiTheme.ORANGE if e == mine else UiTheme.WHITE
		_add_cell(grid, str(i + 1), color)
		_add_swatch(grid, e["car"].cfg)
		_add_cell(grid, e["name"], color).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add_cell(grid, str(e["laps"]), color)
		var over: bool = _shown_race.stage == Race.Stage.OVER
		_add_cell(grid, LapTimer.format_time(e["time"]) if e["done"] else ("Not finished" if over else "Last lap"), color)
		_add_cell(grid, LapTimer.format_time(e["best"]), color)
	if in_heat:
		UiTheme.make_primary(_add_button("Continue", "continue", func(): heat_done_requested.emit()))
		return
	UiTheme.make_primary(_add_button("Race Again", "again", func(): race_requested.emit(race)))
	_add_button("Main Menu", "leave", func(): leave_race_requested.emit())


func _add_grid(columns: int, gap: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", gap)
	_page_vb.add_child(grid)
	return grid


func _add_swatch(grid: GridContainer, cfg: ChassisConfig) -> void:
	var dot: Control = RaceBoard.make_swatch()
	RaceBoard.paint_swatch(dot, cfg)
	grid.add_child(dot)


func _add_cell(grid: GridContainer, text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 15)
	grid.add_child(l)
	return l


## Dirt tracks have their own class, and the others don't allow it. Returns what there is to choose from.
func _fit_race_to_track() -> Dictionary:
	var own: String = _tracks[_find_track()].get("class", "")
	var dirt: Array = _tracks.map(func(t): return t.get("class", "")).filter(func(c): return c != "")
	var classes: Array = [own] if own != "" else _cfg.class_catalog.keys().filter(func(c): return not c in dirt)
	if not race["class"] in classes:
		race["class"] = classes[0]
	var chassis: Array = _cfg.class_catalog[race["class"]]["chassis"]
	var cars: Array = [] # As [what goes into race["car"], label]
	if _cfg.chassis_id in chassis:
		cars.append(["now", "%s, as it is now" % _cfg.chassis_name.get_slice(" (", 0)])
	for c in SavedCars.get_all(race["class"]):
		cars.append(["saved:" + c["name"], "Saved: " + c["name"]])
	for id in chassis:
		cars.append(["kit:" + id, "New: " + str(_cfg.chassis_catalog[id]["name"])])
	if not cars.any(func(c): return c[0] == race["car"]):
		race["car"] = cars[0][0]
	return {"classes": classes, "cars": cars}


func _find_track() -> int:
	for i in range(_tracks.size()):
		if _tracks[i]["id"] == race["track"]:
			return i
	return 0


func _build_settings() -> void:
	_add_heading("Settings")
	_add_button("Controls (Radio Cal)", "controls", func():
		_came_from = "controls"
		controls_requested.emit()
	)
	_add_slider("Car sound", sound.car_volume, func(v: float): sound.set_volumes(v, sound.place_volume))
	_add_slider("Surroundings", sound.place_volume, func(v: float): sound.set_volumes(sound.car_volume, v))
	var check := CheckBox.new()
	check.text = "Show live telemetry while driving"
	check.button_pressed = hud.telemetry_on
	check.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	check.custom_minimum_size = Vector2(0, 44)
	check.set_meta("row", "telemetry")
	check.toggled.connect(hud.set_telemetry)
	_page_vb.add_child(check)
	_add_button("Back", "back", go_back)


## Puts a Back button next to the last one, to save room.
func _put_back_beside() -> void:
	var last: Button = _page_vb.get_child(-1)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_page_vb.add_child(hb)
	var back: Button = _add_button("Back", "back", go_back)
	for b in [back, last]:
		b.reparent(hb)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.size_flags_stretch_ratio = 2.0


func _rebuild(row: String) -> void:
	_show_page(_page, _is_highlighted(), row)


func _is_highlighted() -> bool:
	return get_viewport().gui_get_focus_owner() != null


func _add_button(text: String, row: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 52)
	b.add_theme_font_size_override("font_size", 20)
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.set_meta("row", row)
	b.pressed.connect(cb, CONNECT_DEFERRED) # The button may be gone by the time its page has changed
	_page_vb.add_child(b)
	return b


func _add_heading(text: String) -> void:
	_add_text(text, UiTheme.ORANGE).add_theme_font_size_override("font_size", 22)


func _add_text(text: String, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", 14)
	_page_vb.add_child(l)
	return l


func _add_row(text: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_page_vb.add_child(hb)
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(116, 40)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(l)
	return hb


func _add_choice(text: String, labels: Array, selected: int, cb: Callable) -> void:
	var ob := OptionButton.new()
	for label in labels:
		ob.add_item(label)
	ob.selected = maxi(selected, 0)
	ob.fit_to_longest_item = false
	ob.clip_text = true
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.set_meta("row", text)
	ob.item_selected.connect(cb, CONNECT_DEFERRED)
	_add_row(text).add_child(ob)


func _add_slider(text: String, value: float, cb: Callable) -> void:
	var hb: HBoxContainer = _add_row(text)
	var sl := HSlider.new()
	sl.max_value = 100.0
	sl.step = 5.0
	sl.value = value * 100.0
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sl.set_meta("row", text)
	hb.add_child(sl)
	UiTheme.outline_row(hb, sl)
	var shown := Label.new()
	shown.text = "%d%%" % sl.value
	shown.custom_minimum_size = Vector2(50, 0)
	shown.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(shown)
	sl.value_changed.connect(func(v: float):
		shown.text = "%d%%" % v
		cb.call(v / 100.0)
		sound.save_settings()
	)
