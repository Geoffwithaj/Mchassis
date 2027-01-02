extends Node3D

## Root orchestrator for the M-Chassis & FWD RC Simulator.
## Wires together the 500 Hz physics solver, procedural carpet/asphalt circuits,
## 3D M-chassis car visual node, driver's-stand camera, USB radio input,
## lap timer, live telemetry HUD, Tamiya-style pit setup sheet, and radio calibration wizard.

const MARSHAL_AUTO_FLIP_SECONDS := 1.4
const MENU_VIEW := 2 # Stand wide
const STUCK_HINT_SECONDS := 1.0
const MAX_TOUCH_PIXELS := 1.3e6 # 3D resolution limit on phones and tablets

var _cfg: ChassisConfig
var _state: VehicleState
var _solver: RCPhysicsSolver
var _track: TrackData
var _lap_timer: LapTimer
var _radio: RadioInput
var _menu_pad: MenuPad

var _track_builder: TrackBuilder
var _car_node: RCCarNode
var _dirt_spray: DirtSpray
var _camera: CameraRig
var _sound: CarSound
var _hud: MainHUD
var _setup_ui: SetupSheetUI
var _cal_ui: CalibrationUI
var _menu: MainMenu
var _demo: RaceCar                  # Goes round behind the main menu
var _race: Race                     # While racing. _state, _solver and _lap_timer are then the player's car in it
var _meeting: Meeting               # While a race day is on. Its races are run as _race, one after the other
var _others: Array[RaceCar] = []    # The cars in the race but the player's, and for each its looks and sound
var _rivals: Array[RCCarNode] = []
var _voices: Array[RivalSound] = []
var _marker: Label3D                # Over the player's car at the start, to find it on the grid
var _race_rolls: int = 0
var _race_knows: Dictionary = {}    # What the player has been told so far
var _results_in: float = 0.0        # Seconds until the results come up
var _view_in_game: int = -1          # The player's own view while the menu has its own
var _under_menu: bool = false       # The screen on show was opened from the main menu
var _sun: DirectionalLight3D
var _world_env: WorldEnvironment
var _touch_mode: bool = false
var _stuck_time: float = 0.0
var _back_to_setup: bool = false   # Radio Cal was opened from the setup sheet
var _setup_before_dirt: Dictionary = {}
var _page_paused: bool = false      # The web page is asking the player to turn their phone
var _page_pause_callback: JavaScriptObject # Must be kept, or the browser loses it


func _ready() -> void:
	_setup_lighting()

	# Initialize core models
	_cfg = ChassisConfig.new()
	_cfg.load_catalogs()

	_state = VehicleState.new()
	_solver = RCPhysicsSolver.new()
	_lap_timer = LapTimer.new()

	RadioInput.fix_web_triggers()
	_radio = RadioInput.new()
	_radio.load_calibration()
	_menu_pad = MenuPad.new()

	# Track & 3D Car
	_track_builder = TrackBuilder.new()
	add_child(_track_builder)

	_car_node = RCCarNode.new()
	add_child(_car_node)

	_sound = CarSound.new()
	add_child(_sound)

	_dirt_spray = DirtSpray.new()
	add_child(_dirt_spray)

	_camera = CameraRig.new()
	_camera.current = true
	add_child(_camera)

	# UI Layers
	_hud = MainHUD.new()
	add_child(_hud)
	_hud.setup_requested.connect(_toggle_setup_sheet)
	_hud.calibration_requested.connect(_open_calibration)
	_hud.camera_cycle_requested.connect(_cycle_camera)
	_hud.reset_car_requested.connect(_reset_car_to_grid)
	_hud.sound_toggle_requested.connect(_toggle_sound)

	_setup_ui = SetupSheetUI.new()
	add_child(_setup_ui)
	_setup_ui.sound = _sound
	_setup_ui.hud = _hud
	_setup_ui.radio = _radio
	_setup_ui.setup_changed.connect(_on_setup_changed)
	_setup_ui.calibration_requested.connect(_open_calibration)
	_setup_ui.camera_cycle_requested.connect(_cycle_camera)
	_setup_ui.sound_toggle_requested.connect(_toggle_sound)
	_setup_ui.reset_car_requested.connect(func():
		_reset_car_to_grid()
		_setup_ui.close_sheet()
	)

	_setup_ui.menu_requested.connect(func():
		_setup_ui.close_sheet()
		_open_menu()
	)
	_setup_ui.closed.connect(func():
		if _under_menu:
			_under_menu = false
			if _setup_ui.records_only and _demo != null:
				_come_back_to_menu()
			else:
				_start_practice()
	)

	_cal_ui = CalibrationUI.new()
	add_child(_cal_ui)
	_cal_ui.closed.connect(func():
		if _back_to_setup:
			_back_to_setup = false
			_toggle_setup_sheet()
		elif _under_menu:
			_under_menu = false
			_come_back_to_menu()
	)

	_menu = MainMenu.new()
	add_child(_menu)
	_menu.sound = _sound
	_menu.hud = _hud
	_menu.practice_requested.connect(_start_practice)
	_menu.race_requested.connect(_start_race)
	_menu.resume_requested.connect(func(): _menu.visible = false)
	_menu.leave_race_requested.connect(_open_menu)
	_menu.meeting_requested.connect(_start_meeting)
	_menu.heat_requested.connect(_start_heat)
	_menu.heat_done_requested.connect(_finish_heat)
	_menu.records_requested.connect(func():
		_leave_menu_for_now()
		_setup_ui.set_quick_labels(_camera.get_view_name(), _sound.enabled)
		_setup_ui.open_records(_cfg, _track.track_id, _wants_highlight())
	)
	_menu.controls_requested.connect(func():
		_leave_menu_for_now()
		_back_to_setup = false
		_cal_ui.open_wizard(_radio)
	)

	# Phones and tablets get on-screen controls at once, anything else on its first touch
	_touch_mode = OS.has_feature("android") or _is_touch_browser()
	_hud.touch.touched.connect(_on_touch)
	get_window().size_changed.connect(_update_layout)
	if OS.has_feature("web"):
		_page_pause_callback = JavaScriptBridge.create_callback(func(args: Array): _page_paused = bool(args[0]))
		JavaScriptBridge.get_interface("window").simPause = _page_pause_callback

	_camera.load_view()
	_hud.set_sound_label(_sound.enabled)

	# Load default CARCAR club circuit & M-07 225mm 60D baseline
	_load_track("carcar_a", true)
	_follow_track_class()
	_car_node.rebuild_visuals(_cfg)
	_reset_car_to_grid()
	_hud.update_badge(_cfg, _track)
	_update_layout()
	_open_menu()


func _open_menu() -> void:
	_clear_race()
	_hud.visible = false
	_demo = RaceCar.new(_track, _cfg, 0.85)
	_demo.place(0.0)
	_use_menu_view(true)
	_menu.open(_cfg, _track.track_id, _wants_highlight())


## The menu always watches from the stand.
func _use_menu_view(on: bool) -> void:
	if on and _view_in_game < 0:
		_view_in_game = _camera.view
		_camera.set_view(MENU_VIEW)
	elif not on and _view_in_game >= 0:
		_camera.set_view(_view_in_game)
		_view_in_game = -1
	_track_builder.set_camera_mode(_camera.mode)


func _come_back_to_menu() -> void:
	_use_menu_view(true)
	_menu.come_back(_wants_highlight())


func _leave_menu_for_now() -> void:
	_use_menu_view(false)
	_menu.visible = false
	_under_menu = true


## Takes everything the race page of the main menu holds.
func _start_race(wanted: Dictionary) -> void:
	_clear_race()
	_pick_race_car(wanted)
	var level: Array = MainMenu.LEVELS[wanted["level"]]
	var seed: int = randi()
	_go_to_grid(Race.new(_track, Race.make_grid(_cfg, wanted["cars"], level[1], level[2], seed), wanted["minutes"], seed))


## Gets the track and the player's car ready, as picked in the main menu.
func _pick_race_car(wanted: Dictionary) -> void:
	if wanted["track"] != _track.track_id:
		_load_track(wanted["track"], true)
		_follow_track_class()
	var kind: String = wanted["car"].get_slice(":", 0)
	var which: String = wanted["car"].trim_prefix(kind + ":")
	var saved: Dictionary = SavedCars.find(which) if kind == "saved" else {}
	if not saved.is_empty():
		var surface: String = _cfg.surface_id # The track's, not the one the car was saved on
		_cfg.from_setup_dict(saved["setup"])
		_cfg.apply_surface_preset(surface)
		SavedCars.current = which
	else:
		_cfg.change_class(wanted["class"])
		if kind == "kit":
			_cfg.apply_chassis_preset(which)
			SavedCars.current = ""


func _start_meeting(wanted: Dictionary) -> void:
	_pick_race_car(wanted)
	_show_car()
	_meeting = Meeting.new(_track, _cfg, randi())
	_meeting.setup = _cfg.to_setup_dict()
	_menu.meeting = _meeting
	_open_menu()
	_menu.open_meeting(_wants_highlight())


## The player may have been elsewhere since the last heat, or in another car. Changes to the setup count.
func _start_heat() -> void:
	_clear_race()
	if _cfg.class_id != _meeting.setup["class_id"]:
		_cfg.from_setup_dict(_meeting.setup)
		SavedCars.current = ""
	if _track.track_id != _meeting.track_id or _cfg.surface_id != _meeting.surface_id:
		_cfg.apply_surface_preset(_meeting.surface_id)
		_load_track(_meeting.track_id)
		_setup_before_dirt = {}
	_meeting.setup = _cfg.to_setup_dict()
	_menu.in_heat = true
	_go_to_grid(_meeting.make_race(_track))


## Also when the player has had enough of it: then the rest of them finish by themselves.
func _finish_heat() -> void:
	_meeting.finish(_race)
	_open_menu()
	_menu.open_meeting(_wants_highlight())


func _show_car() -> void:
	_car_node.rebuild_visuals(_cfg)
	_hud.update_badge(_cfg, _track)


func _go_to_grid(race: Race) -> void:
	_use_menu_view(false)
	_menu.visible = false
	_hud.visible = true
	_demo = null
	_show_car()
	_race = race
	_state = _race.player.state
	_solver = _race.player.solver
	_lap_timer = _race.player.timer
	_others = _race.field.cars.filter(func(c): return c != _race.player)
	for car in _others:
		var node := RCCarNode.new()
		add_child(node)
		node.track = _track
		node.rebuild_visuals(car.cfg)
		_rivals.append(node)
		var voice := RivalSound.new()
		node.add_child(voice)
		voice.setup(_sound, car.cfg)
		_voices.append(voice)
	_marker = Label3D.new()
	_marker.text = "YOU"
	_marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_marker.fixed_size = true
	_marker.pixel_size = 0.0004
	_marker.no_depth_test = true
	_marker.modulate = UiTheme.ORANGE
	_marker.outline_size = 10
	add_child(_marker)
	_race_rolls = 0
	_race_knows = {}
	_results_in = 0.0
	_stuck_time = 0.0
	_hud.set_racing(true)


func _clear_race() -> void:
	_race = null
	_menu.in_heat = false
	for node in _rivals:
		node.queue_free()
	_others.clear()
	_rivals.clear()
	_voices.clear()
	if _marker != null:
		_marker.queue_free()
		_marker = null
	_hud.set_racing(false)


## One frame of the race, and what the player should hear about it.
func _run_race(delta: float) -> void:
	var me: RaceCar = _race.player
	if me.driver == null:
		me.steer = _radio.steer
		me.drive = _radio.get_drive()
		me.brake = _radio.get_brake()
	_race.step(delta)
	_sound.bump = me.knock
	_marker.visible = _race.clock < 2.5
	_marker.position = me.state.render_position + Vector3(0.0, 0.17, 0.0)
	_hud.show_count(str(ceili(-_race.clock)) if _race.clock < 0.0 and _race.clock > -3.0 else ("GO!" if _race.clock >= 0.0 and _race.clock < 1.0 else ""))
	if _race.stage == Race.Stage.COUNTDOWN:
		return
	_dirt_spray.throw_dirt(_state, _cfg, me.simulated)
	if me.rolls > _race_rolls:
		_race_rolls = me.rolls
		_hud.show_alert("Corner Marshal: Car back on wheels!", Color(0.45, 0.95, 0.55), 1.4)

	var mine: Dictionary = _race.get_entry(me)
	if me.driver == null:
		_watch_for_stuck_car(delta)
		if me.lap.get("lap_completed", false):
			var t: float = me.lap["lap_time"]
			var record: bool = me.lap["clean"] and LapRecords.add(_track.track_id, _cfg, t)
			_hud.show_alert("LAP RECORD FOR THIS CAR!  %s" % LapTimer.format_time(t) if record else "LAP %d:  %s" % [mine["laps"], LapTimer.format_time(t)], UiTheme.ORANGE if record else UiTheme.WHITE, 2.0)
		if mine["done"]:
			_hud.show_alert("FINISHED!", UiTheme.ORANGE, 3.0)
			me.hand_over(0.5) # Out of the others' way until they have finished too
			_results_in = 2.5
		elif _race.clock >= _race.length and not _race_knows.has("time"):
			_race_knows["time"] = true
			_hud.show_alert("TIME! Finish this lap", UiTheme.ORANGE, 4.0)
	_results_in -= delta
	if mine["done"] and _results_in > 0.0:
		return
	var finished: int = _race.entries.filter(func(e): return e["done"]).size() + int(_race.stage == Race.Stage.OVER)
	if (mine["done"] or _race.stage == Race.Stage.OVER) and finished != _race_knows.get("finished", -1):
		var first: bool = not _menu.visible
		_race_knows["finished"] = finished
		_menu.open_results(_race, _wants_highlight() if first else get_viewport().gui_get_focus_owner() != null)


func _pause_race() -> void:
	if not _menu.visible:
		_menu.open_pause(_wants_highlight())


func _start_practice() -> void:
	_use_menu_view(false)
	_menu.visible = false
	_hud.visible = true
	_demo = null
	_reset_car_to_grid()
	if _radio.steer_dual_rate * _cfg.steering_throw < 0.6: # Turned down in Radio Cal before the cars had their own throw
		_hud.show_alert("This car's steering throw is %d%% and your Dual Rate %d%%.\nTurn Dual Rate up in Radio Cal." % [roundi(_cfg.steering_throw * 100.0), roundi(_radio.steer_dual_rate * 100.0)], UiTheme.ORANGE, 8.0)


## A phone user taps what they want. On a pad or keyboard something has to be picked out.
func _wants_highlight() -> bool:
	return _radio.pad_in_use or not _touch_mode


## True when the browser's main pointer is a finger. iPads pass for a Mac, so the platform name won't do.
func _is_touch_browser() -> bool:
	if not OS.has_feature("web"):
		return false
	var query: JavaScriptObject = JavaScriptBridge.get_interface("window").matchMedia("(pointer: coarse)")
	return query != null and bool(query.matches)


func _on_touch() -> void:
	_radio.leave_pad()
	if not _touch_mode:
		_touch_mode = true
		_update_layout()
	_update_touch_controls()


## The on-screen controls give way while a gamepad or USB radio is in use. Touching the screen brings them back.
func _update_touch_controls() -> void:
	_hud.touch.active = _touch_mode and not _setup_ui.visible and not _cal_ui.visible and not _menu.visible and not _radio.pad_in_use


## Scales the UI for the screen and picks the upright or sideways layout.
func _update_layout() -> void:
	var win := get_window()
	var portrait: bool = win.size.x < win.size.y
	if portrait:
		win.content_scale_size = Vector2i(540, 960)
	else:
		win.content_scale_size = Vector2i(960, 540) if _touch_mode else Vector2i(1280, 720)
	# Phone screens have far more pixels than the 3D view needs; the UI stays at full sharpness
	var pixels: float = float(win.size.x) * float(win.size.y)
	win.scaling_3d_scale = clamp(sqrt(MAX_TOUCH_PIXELS / max(pixels, 1.0)), 0.4, 1.0) if _touch_mode else 1.0
	_camera.set_portrait(portrait)
	_hud.apply_layout(portrait, _touch_mode)
	_hud.set_camera_label(_camera.get_short_name())
	_setup_ui.fit(win.get_visible_rect().size)
	_cal_ui.fit_width(win.get_visible_rect().size.x)
	_menu.fit(win.get_visible_rect().size)


func _setup_lighting() -> void:
	_sun = DirectionalLight3D.new()
	_sun.rotation_degrees = Vector3(-56.0, 28.0, 0.0)
	_sun.light_energy = 1.35
	_sun.shadow_enabled = false # Shadows are drawn as soft contact shadows, see VenueMesh
	add_child(_sun)

	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.13, 0.17)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.88, 0.95)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_world_env.environment = env
	add_child(_world_env)


func _load_track(track_id: String, apply_default_surface: bool = false) -> void:
	_track = TrackData.create_preset(track_id)
	if apply_default_surface or _track.has_relief != _cfg.surface_data.has("loose"): # Dirt stays on the dirt lots
		_cfg.apply_surface_preset(_track.default_surface_id)
	_track_builder.build_track(_track, _cfg.surface_data)
	_car_node.track = _track
	_dirt_spray.set_surface(_cfg.surface_data)
	_camera.configure_for_track(_track)

	# Adjust ambient mood slightly for outdoor asphalt vs indoor carpet gym
	var is_outdoor: bool = _cfg.surface_id == "outdoor_asphalt" or _track.has_relief
	if _world_env != null and _world_env.environment != null:
		_world_env.environment.background_color = Color(0.45, 0.66, 0.90) if is_outdoor else Color(0.11, 0.13, 0.17)
		_world_env.environment.ambient_light_energy = 0.55 if is_outdoor else 0.92
		_sun.light_energy = 1.65 if is_outdoor else 0.75
	_track_builder.set_camera_mode(_camera.mode)


func _reset_car_to_grid() -> void:
	if _race != null: # Put back on the line near where it is, from a standstill
		if _race.stage == Race.Stage.RUNNING and _race.player.driver == null:
			_race.player.marshal(_others)
		return
	_track.place_car(_state, _track.spawn_pos.x, _track.spawn_pos.z, _track.spawn_yaw_rad, _cfg.get_cg_height_m())
	_lap_timer.reset(_state.position)
	_car_node.sync_from_state(_state, _cfg)


func _marshal_flip_in_place() -> void:
	var basis := Basis(_state.orientation)
	var fwd_flat := Vector3(-basis.z.x, 0.0, -basis.z.z)
	var yaw: float = _track.spawn_yaw_rad
	if fwd_flat.length_squared() > 0.01:
		yaw = atan2(-fwd_flat.x, -fwd_flat.z)
	_track.place_car(_state, _state.position.x, _state.position.z, yaw, _cfg.get_cg_height_m())
	_lap_timer.clean = false
	_hud.show_alert("Corner Marshal: Car back on wheels!", Color(0.45, 0.95, 0.55), 1.4)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.keycode
		if _menu.visible:
			if k == KEY_ESCAPE:
				_menu.go_back()
			elif get_viewport().gui_get_focus_owner() == null: # After a touch: pick something out again
				_menu.focus_first()
			return
		if k == KEY_TAB or k == KEY_ESCAPE:
			if _cal_ui.visible:
				_cal_ui.close_wizard()
			else:
				_toggle_setup_sheet()
		elif k == KEY_C and not _setup_ui.visible and not _cal_ui.visible:
			_cycle_camera()
		elif k == KEY_R and not _setup_ui.visible and not _cal_ui.visible:
			_reset_car_to_grid()
		elif k == KEY_M and not _setup_ui.visible and not _cal_ui.visible:
			_toggle_sound()


func _handle_pad(dt: float) -> void:
	_radio.watch_pads()
	_setup_ui.pad_hint.visible = _radio.pad_in_use
	_cal_ui.pad_hint.visible = _radio.pad_in_use
	var presses: Array[int] = _menu_pad.get_new_presses(_radio)
	_menu.pad_hint.visible = _radio.pad_in_use
	if _menu.visible:
		if _menu_pad.steer_menu(_menu, _radio, presses, dt):
			_menu.go_back()
		return
	var menu: Node = _cal_ui if _cal_ui.visible else (_setup_ui if _setup_ui.visible else null)
	if menu == _cal_ui and menu != null and _cal_ui.take_button(presses):
		return
	if JOY_BUTTON_START in presses:
		if _cal_ui.visible:
			_back_to_setup = false
			_cal_ui.close_wizard()
		else:
			_toggle_setup_sheet()
	elif menu != null:
		if _menu_pad.steer_menu(menu, _radio, presses, dt):
			if menu == _cal_ui:
				_cal_ui.close_wizard()
			elif not _setup_ui.go_back():
				_setup_ui.close_sheet()
	else:
		for btn in presses:
			if btn == _radio.reverse_button:
				continue
			if btn == JOY_BUTTON_Y:
				_cycle_camera()
			elif btn == JOY_BUTTON_B:
				_reset_car_to_grid()


func _toggle_setup_sheet() -> void:
	if _race != null:
		if _cal_ui.visible:
			_cal_ui.close_wizard()
		_pause_race()
		return
	if _setup_ui.visible:
		_setup_ui.close_sheet()
	else:
		if _cal_ui.visible:
			_cal_ui.close_wizard()
		_setup_ui.set_quick_labels(_camera.get_view_name(), _sound.enabled)
		_setup_ui.open_sheet(_cfg, _track.track_id, _wants_highlight())


func _open_calibration() -> void:
	_back_to_setup = _setup_ui.visible
	if _setup_ui.visible:
		_setup_ui.close_sheet()
	_cal_ui.open_wizard(_radio)


func _cycle_camera() -> void:
	_camera.cycle_view()
	_track_builder.set_camera_mode(_camera.mode)
	_hud.set_camera_label(_camera.get_short_name())
	_setup_ui.set_quick_labels(_camera.get_view_name(), _sound.enabled)
	_hud.show_alert(_camera.get_view_name(), UiTheme.WHITE, 1.3)


func _toggle_sound() -> void:
	_sound.enabled = not _sound.enabled
	_sound.save_settings()
	_hud.set_sound_label(_sound.enabled)
	_setup_ui.set_quick_labels(_camera.get_view_name(), _sound.enabled)


func _on_setup_changed(rebuild_car: bool, rebuild_track: bool) -> void:
	_demo = null # It was driving the car as it used to be
	_lap_timer.clean = false # The rest of this lap is on another setup
	var new_track_id: String = _setup_ui.get_selected_track_id()
	var switched_track: bool = new_track_id != _track.track_id
	if switched_track or rebuild_track:
		_load_track(new_track_id, switched_track)
		if switched_track and _follow_track_class():
			rebuild_car = true
		if switched_track:
			_reset_car_to_grid()
	if rebuild_car:
		_car_node.rebuild_visuals(_cfg)
		_setup_ui.show_car()
		# Keep car settled cleanly at new ride height / wheelbase
		_state.position.y = max(_state.position.y, _cfg.get_cg_height_m())
		_state.update_render_pose(0.0)
	_hud.update_badge(_cfg, _track)


## Puts a rally car on a dirt lot, and gives the old car back on the way to another track. True if the car changed.
func _follow_track_class() -> bool:
	var wanted: String = _track.default_class_id
	if wanted != "" and _cfg.class_id != wanted and _cfg.class_catalog.has(wanted):
		_setup_before_dirt = _cfg.to_setup_dict()
		_cfg.apply_class(wanted)
		return true
	if wanted == "" and not _setup_before_dirt.is_empty():
		var before: Dictionary = _setup_before_dirt
		_setup_before_dirt = {}
		before["surface_id"] = _cfg.surface_id
		_cfg.from_setup_dict(before)
		return true
	return false


## Points out the reverse button once the car has been pushing against something for a moment.
func _watch_for_stuck_car(delta: float) -> void:
	var stuck: bool = _state.wall_contact and _state.speed_mps < 0.15 and _radio.get_drive() > 0.1
	_stuck_time = _stuck_time + delta if stuck else 0.0
	if _stuck_time > STUCK_HINT_SECONDS:
		_stuck_time = 0.0
		_hud.show_alert("Stuck? Hold %s to back up" % ("Reverse" if _hud.touch.active else (RadioInput.get_button_name(_radio.reverse_button) if _radio.pad_in_use else "X")), Color(0.65, 0.88, 1.0), 2.5)


func _process(delta: float) -> void:
	_handle_pad(delta)
	var ui_open: bool = _setup_ui.visible or _cal_ui.visible or _menu.visible
	_update_touch_controls()
	_hud.push_touch_to_radio(_radio)

	# Poll USB RC Transmitter / Keyboard / Touch
	_radio.poll(delta, ui_open)

	# Pause car physics while user is editing pit setup or calibrating radio
	var running: bool = not _page_paused and (not ui_open or (_race != null and _menu.is_showing_results()))
	_sound.bump = 0.0
	if running and _race != null:
		_run_race(delta)
	elif running:
		var simulated: float = _solver.step(_state, _cfg, _track, _radio.steer, _radio.get_drive(), _radio.get_brake(), delta)
		_watch_for_stuck_car(delta)
		_dirt_spray.throw_dirt(_state, _cfg, simulated)

		# Automatic track marshal flip if traction-rolled onto roof
		if _state.is_flipped and _state.flipped_timer >= MARSHAL_AUTO_FLIP_SECONDS:
			_marshal_flip_in_place()

		var lap_evt: Dictionary = _lap_timer.update(_state.position, _track, simulated)
		if bool(lap_evt["lap_completed"]):
			var t_str: String = LapTimer.format_time(float(lap_evt["lap_time"]))
			if bool(lap_evt["clean"]) and LapRecords.add(_track.track_id, _cfg, float(lap_evt["lap_time"])):
				_hud.show_alert("LAP RECORD FOR THIS CAR!  %s" % t_str, UiTheme.ORANGE, 3.0)
			elif bool(lap_evt["new_best"]):
				_hud.show_alert("NEW BEST LAP!  %s" % t_str, Color(0.35, 1.0, 0.55), 2.5)
			else:
				_hud.show_alert("LAP %d:  %s" % [_lap_timer.lap_count, t_str], Color(0.95, 0.95, 1.0), 1.8)

	var shown: VehicleState = _state
	if _demo != null:
		shown = _demo.state
		if _menu.visible and not _page_paused:
			_demo.step([], delta)
	_car_node.sync_from_state(shown, _cfg)
	for k in range(_others.size()):
		_rivals[k].sync_from_state(_others[k].state, _others[k].cfg)
	_camera.update_camera(shown, delta)
	for k in range(_others.size()):
		var car: RaceCar = _others[k]
		_voices[k].update(car.state, car.cfg, _camera, delta, running, car.knock if running and _sound.bump <= 0.0 else 0.0)
	if _demo != null and _menu.visible: # Look past the car, to have it beside or above the panel
		_camera.rotate_object_local(Vector3.RIGHT if _menu.upright else Vector3.UP, -0.34 if _menu.upright else 0.27)
	_track_builder.update_detail(_camera)
	_sound.update(shown, _cfg, _track, _camera, delta, running)
	if _race != null:
		_hud.visible = not _menu.visible
		_hud.board.show_race(_race, delta)
	_hud.update_live(_state, _cfg, _lap_timer, _radio, delta)
