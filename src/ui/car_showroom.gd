class_name CarShowroom
extends SubViewportContainer

## The chosen car on a slow turntable. Drag to turn it. Only drawn while the menu it sits in is open.

const TURN := 0.45 # rad/s
const LOOK_DOWN := 0.30

var _view: SubViewport
var _camera: Camera3D
var _car: RCCarNode
var _yaw: float = 0.7
var _rest: float = 0.0 # Seconds the turntable still waits after a drag


func _ready() -> void:
	stretch = true
	clip_contents = true
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	_view.handle_input_locally = false
	add_child(_view)

	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = UiTheme.RAISED
	_camera = Camera3D.new()
	_camera.environment = env
	_camera.fov = 24.0
	_camera.near = 0.1
	_camera.far = 10.0
	_view.add_child(_camera)

	var floor_mesh := VenueMesh.new()
	floor_mesh.cone(Vector3(0, -0.020, 0), 0.31, 0.31, 0.016, UiTheme.ORANGE * 0.8, 64)
	floor_mesh.cone(Vector3(0, -0.006, 0), 0.303, 0.303, 0.004, Color(0.20, 0.21, 0.23), 64)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/render/venue.gdshader")
	floor_mesh.commit(_view, mat)

	_car = RCCarNode.new()
	_view.add_child(_car)


func show_car(cfg: ChassisConfig) -> void:
	_car.rebuild_visuals(cfg)
	var state := VehicleState.new()
	state.reset(Vector3.ZERO, 0.0, cfg.get_cg_height_m())
	for i in range(4):
		state.wheel_hub_local_y[i] = cfg.get_tire_radius_m(i < 2) - cfg.get_cg_height_m()
	state.update_render_pose(0.0)
	_car.sync_from_state(state, cfg)


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_rest -= dt
	if _rest <= 0.0:
		_yaw += TURN * dt
	# Far enough back that a 45 cm long car fits at any angle, whatever the shape of the window
	var shape: float = size.x / maxf(size.y, 1.0)
	var away: float = 0.60 / tan(deg_to_rad(_camera.fov * 0.5)) * maxf(0.42, 0.50 / shape)
	var from := Vector3(sin(_yaw) * cos(LOOK_DOWN), sin(LOOK_DOWN), cos(_yaw) * cos(LOOK_DOWN)) * away
	_camera.look_at_from_position(from + Vector3(0, 0.045, 0), Vector3(0, 0.045, 0))


func _gui_input(event: InputEvent) -> void:
	var drag: float = 0.0
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		drag = event.relative.x
	elif event is InputEventScreenDrag:
		drag = event.relative.x
	if drag != 0.0:
		_yaw -= drag * 0.012
		_rest = 1.5
		accept_event()
