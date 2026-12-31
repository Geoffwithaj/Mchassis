extends SceneTree
## Saves a picture of car bodies, front and rear views side by side. Needs a display (or xvfb-run):
##   godot --path . --resolution 480x290 -s tools/body_sheet.gd -- out=bodies.png [chassis=m05] [ids=honda_crx,ford_rs200] [paint=deep_blue]
## Without ids it shows every body the chassis can wear.

const VIEWS := [Vector3(0.42, 0.22, -0.52), Vector3(0.42, 0.24, 0.52)]
const PAINTS := ["rally_red", "tamiya_blue", "champ_white", "racing_green", "fluoro_yellow", "tangerine", "gulf_blue"]
const CARS_ACROSS := 2

var _main: Node
var _cam: Camera3D
var _ids: Array = []
var _opts := {"out": "bodies.png", "chassis": "m05"}
var _sheet: Image
var _frame: int = 0
var _shot: int = 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_opts[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 3:
		return false
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 25.0
		root.add_child(_cam)
		_main._hud.visible = false
		_main._cfg.apply_class("open")
		_main._cfg.apply_chassis_preset(_opts["chassis"])
		_ids = Array(_opts["ids"].split(",")) if _opts.has("ids") else _main._cfg.get_legal_bodies()
	if _frame % 3 == 0:
		_main._cfg.apply_body(_ids[_shot / 2])
		_main._cfg.body_color_id = _opts.get("paint", PAINTS[(_shot / 2) % PAINTS.size()])
		_main._on_setup_changed(true, false)
		var target: Vector3 = _main._state.position + Vector3(0.0, 0.012, 0.0)
		_cam.global_position = target + Basis(_main._state.orientation) * VIEWS[_shot % 2]
		_cam.look_at(target)
		_cam.current = true
	elif _frame % 3 == 2:
		var img: Image = root.get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var size: Vector2i = img.get_size()
		if _sheet == null:
			_sheet = Image.create(size.x * 2 * CARS_ACROSS, size.y * ceili(float(_ids.size()) / CARS_ACROSS), false, Image.FORMAT_RGB8)
		var car: int = _shot / 2
		_sheet.blit_rect(img, Rect2i(Vector2i.ZERO, size), Vector2i((car % CARS_ACROSS * 2 + _shot % 2) * size.x, car / CARS_ACROSS * size.y))
		_shot += 1
		if _shot == _ids.size() * 2:
			_sheet.save_png(_opts["out"])
			print("Left to right, top to bottom: ", ", ".join(_ids))
			quit()
	return false
