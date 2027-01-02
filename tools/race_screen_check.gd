extends SceneTree
## Plays a short race through the real game: menu, start, pause, finish, results, again, leave. A computer driver holds the player's radio.
##   godot --headless --path . -s tools/race_screen_check.gd -- track=carcar_a
## Options: class=  chassis=  level=1  seconds=25  size=1280x720  shots=<folder> (saves pictures; needs a display or xvfb-run)

class BotRadio extends RadioInput:
	var main: Node
	var bot: ComputerDriver
	func poll(dt: float, ui_open: bool = false) -> void:
		steer = 0.0
		throttle = 0.0
		brake = 0.0
		reverse = false
		if main._race == null or ui_open or main._race.stage == Race.Stage.COUNTDOWN:
			return
		if bot == null:
			bot = ComputerDriver.new(main._race._line, main._cfg, 0.2, 5)
			bot.look_for_car(main._state)
		bot.drive(main._state, [], dt)
		steer = bot.steer
		throttle = bot.throttle
		brake = bot.brake
		reverse = bot.reverse
	func get_drive() -> float:
		return -1.0 if reverse else throttle
	func get_brake() -> float:
		return brake

var _o := {"track": "carcar_a", "class": "", "chassis": "", "level": "1", "seconds": "25", "size": "1280x720", "shots": ""}
var _m: Node
var _bad: int = 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	root.size = Vector2i(int(_o["size"].get_slice("x", 0)), int(_o["size"].get_slice("x", 1)))
	_m = load("res://scenes/main.tscn").instantiate()
	root.add_child(_m)
	_go()


func _go() -> void:
	for _i in 4:
		await process_frame
	_m.set_process(false) # From here on time is ours
	var radio := BotRadio.new()
	radio.main = _m
	_m._radio = radio
	var menu: MainMenu = _m._menu
	menu.race["track"] = _o["track"]
	menu._show_page("race", true)
	if _o["class"] != "":
		menu.race["class"] = _o["class"]
	if _o["chassis"] != "":
		menu.race["car"] = "kit:" + _o["chassis"]
	menu.race["level"] = int(_o["level"])
	menu._show_page("race", true)
	await _shot("1_menu")
	_press("start")
	await process_frame
	await process_frame
	var race: Race = _m._race
	_rule(race != null and race.entries.size() == 5 and _m._rivals.size() == 5 - 1, "no race with five cars")
	race.length = float(_o["seconds"])
	_play(1.6)
	_rule(_m._state.speed_mps < 0.05, "moved before the start")
	await _shot("2_grid")
	_play(5.5)
	await _shot("3_first_corner")
	_rule(_m._voices.size() == 4 and _m._voices.any(func(v): return v._players["motor"].playing), "the other cars are silent")
	_rule(race.field.cars.all(func(c): return c.state.velocity.length() > 0.0), "somebody didn't start")
	_m._toggle_setup_sheet()
	_rule(menu.visible and menu._page == "paused", "no pause page")
	var then: float = race.clock
	_play(1.0)
	_rule(race.clock == then, "the clock ran on while paused")
	await _shot("4_paused")
	menu.go_back()
	_play(1.0)
	_rule(race.clock > then, "the race didn't carry on")
	_m._reset_car_to_grid()
	_rule(_m._state.speed_mps == 0.0 and race.get_entry(race.player) != {}, "reset didn't stop the car")
	_play(8.0)
	await _shot("5_racing")
	var t: float = 0.0
	while not menu.is_showing_results() and t < 180.0:
		_play(0.5)
		t += 0.5
	_rule(menu.is_showing_results(), "no results")
	await _shot("6_results_early")
	while race.stage != Race.Stage.OVER and t < 400.0:
		_play(0.5)
		t += 0.5
	_rule(race.stage == Race.Stage.OVER, "the race never ended")
	await _shot("7_results")
	for e in race.order:
		print("   %-7s %-10s %d laps %s" % [e["name"], e["car"].cfg.chassis_id, e["laps"], LapTimer.format_time(e["time"]) if e["done"] else "-"])
	_press("again")
	await process_frame
	await process_frame
	_rule(_m._race != null and _m._race != race and not menu.visible and _m._rivals.size() == 4, "no second race")
	radio.bot = null
	_play(4.0)
	_m._toggle_setup_sheet()
	_press("leave")
	await process_frame
	await process_frame
	_rule(_m._race == null and _m._rivals.is_empty() and menu._page == "home" and _m._demo != null, "not back in the main menu")
	_play(0.5)
	_press("practice")
	await process_frame
	await process_frame
	_play(1.0)
	_rule(_m._hud.visible and not _m._hud.board.visible and _m._hud._btn_setup.text.begins_with("Pit"), "practice still looks like a race")
	_m._toggle_setup_sheet()
	_rule(_m._setup_ui.visible, "no pit setup in practice")
	_m._setup_ui.close_sheet()
	await _check_saved()
	print("race_screen_check %s: %s" % [_o["track"], "all rules kept" if _bad == 0 else "%d FAILED" % _bad])
	quit(mini(_bad, 1))


## Save a car, change it, save another, and race the first. Works on a list of its own, not the one on this computer.
func _check_saved() -> void:
	SavedCars._loaded = true
	SavedCars._cars = []
	SavedCars.current = ""
	var cfg: ChassisConfig = _m._cfg
	var sheet: SetupSheetUI = _m._setup_ui
	_m._toggle_setup_sheet()
	cfg.tire_sauce = 0.31
	cfg.body_color_id = "turquoise"
	sheet._save_car(false)
	var first: String = SavedCars.current
	cfg.tire_sauce = 0.62
	sheet._save_car(false)
	_rule(SavedCars.get_all().size() == 1 and is_equal_approx(SavedCars.find(first)["setup"]["tire_sauce"], 0.62), "saving again didn't bring the car up to date")
	cfg.tire_sauce = 0.11
	sheet._save_car(true)
	_rule(SavedCars.get_all().size() == 2 and SavedCars.current != first, "no second saved car")
	_rule(not SavedCars.rename(first, SavedCars.current) and SavedCars.rename(first, "Club car"), "renaming")
	sheet._open_garage()
	sheet._garage_row = "Club car"
	sheet._rebuild_controls()
	await _shot("8_saved_cars")
	_rule(sheet.go_back() and sheet.visible and not sheet._garage_open, "didn't go back to the setup")
	sheet.close_sheet()
	_m._open_menu()
	var menu: MainMenu = _m._menu
	menu._show_page("race", true)
	menu.race["car"] = "saved:Club car"
	menu.race["level"] = 1
	menu._show_page("race", true)
	await _shot("9_menu_saved")
	_rule(menu.race["car"] == "saved:Club car", "the saved car isn't on the Race page")
	var surface: String = cfg.surface_id
	_press("start")
	await process_frame
	await process_frame
	_rule(is_equal_approx(_m._race.player.cfg.tire_sauce, 0.62) and cfg.body_color_id == "turquoise" and cfg.surface_id == surface, "raced another car than the saved one")
	_m._open_menu()
	SavedCars.remove("Club car")
	menu.race["car"] = "saved:Club car"
	menu._show_page("race", true)
	_rule(menu.race["car"] == "now", "a deleted car can still be picked")


func _play(seconds: float) -> void:
	for _i in range(roundi(seconds * 60.0)):
		_m._process(1.0 / 60.0)


func _press(row: String) -> void:
	for b in _m._menu._page_vb.find_children("*", "Button", true, false):
		if b.get_meta("row", "") == row:
			b.pressed.emit()
			return
	_rule(false, "no button " + row)


func _rule(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("   FAIL: ", what)


func _shot(name: String) -> void:
	if _o["shots"] == "":
		return
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_o["shots"], _o["track"], name])
