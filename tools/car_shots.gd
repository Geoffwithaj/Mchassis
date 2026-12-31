extends SceneTree
## Pictures of cars as the player sees them, one row per car: from the driver's stand, from the chase camera, front corner, rear corner.
## Also prints triangles, draw calls and the time of a frame filled by the car. Needs a display (or xvfb-run):
##   godot --path . --resolution 640x400 -s tools/car_shots.gd -- out=cars.png cars=xv02:rally_wrx:deep_blue,m05:honda_crx [track=dirt_lot_a] [dirt=0.6] [fov=11]
## fov is the zoom of the first picture: 22 as on the stand, 11 with the car twice as wide.

var _main: Node
var _cam: Camera3D
var _opts := {"out": "cars.png", "cars": "m05::"}
var _cars: PackedStringArray
var _sheet: Image
var _frame: int = 0
var _shot: int = 0
var _with := Vector2.ZERO


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_cars = _opts["cars"].split(",")
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 3:
		return false
	if _cam == null:
		_cam = Camera3D.new()
		root.add_child(_cam)
		_main._hud.visible = false
		_main._cfg.apply_class("open")
		_main.set_process(false)
		_main.set_physics_process(false)
		if _opts.has("track"):
			_main._load_track(_opts["track"], true)
	var car: Node3D = _main._car_node
	var step: int = _frame % 5
	if step == 3:
		if _shot % 4 == 0:
			var id: PackedStringArray = (_cars[_shot / 4] + "::").split(":")
			_main._cfg.apply_chassis_preset(id[0])
			if id[1] != "":
				_main._cfg.apply_body(id[1])
			if id[2] != "":
				_main._cfg.body_color_id = id[2]
			car.rebuild_visuals(_main._cfg)
			for i in range(4):
				_main._state.wheel_angle[i] = 0.4 * i
			if car.has_method("set_dirt"):
				car.set_dirt(float(_opts.get("dirt", "0")))
			_main._reset_car_to_grid()
			for i in range(4): # Standing on its wheels
				_main._state.wheel_hub_local_y[i] = _main._cfg.get_tire_radius_m(i < 2) - _main._cfg.get_cg_height_m()
			car.set("track", _main._track)
			car.sync_from_state(_main._state, _main._cfg)
			_main._track_builder.place_car_shadow(_main._track, _main._state)
		_place()
	elif step == 0:
		_with = _count()
		car.visible = false
	elif step == 1:
		if _shot % 4 == 2:
			var without: Vector2 = _count()
			print("%s: %d triangles, %d draw calls" % [_cars[_shot / 4], _with.x - without.x, _with.y - without.y])
		car.visible = true
	elif step == 2 and _frame > 5:
		_save()
	return false


func _count() -> Vector2:
	return Vector2(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _place() -> void:
	var at: Vector3 = _main._state.position
	var turn := Basis(_main._state.orientation)
	match _shot % 4:
		0: # The stand's own place and zoom at 6 m, the car turned three quarters
			_cam.fov = float(_opts.get("fov", "22"))
			_cam.global_position = at + turn * Vector3(3.6, 2.6, -4.2)
		1:
			_cam.fov = 45.0
			_cam.global_position = at + turn * Vector3(0.0, 0.28, 0.75)
		_:
			_cam.fov = 25.0
			_cam.global_position = at + turn * Vector3(0.55, 0.26, -0.68 if _shot % 4 == 2 else 0.68)
	_cam.look_at(at + Vector3(0.0, 0.015, 0.0))
	_cam.current = true


func _save() -> void:
	var img: Image = root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var size: Vector2i = img.get_size()
	if _sheet == null:
		_sheet = Image.create(size.x * 4, size.y * _cars.size(), false, Image.FORMAT_RGB8)
	_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i(_shot % 4 * size.x, _shot / 4 * size.y))
	_shot += 1
	if _shot == _cars.size() * 4:
		_sheet.save_png(_opts["out"])
		quit()
