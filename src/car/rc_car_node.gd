class_name RCCarNode
extends Node3D

const SHADOW_SHADER: Shader = preload("res://src/car/car_shadow.gdshader")
const ROOMS: Array[Texture2D] = [preload("res://src/car/baked/room_hall.png"), preload("res://src/car/baked/room_sky.png")]

## Procedural 3D visual representation of the M-Chassis / 1:10 FWD RC car.
## Automatically rebuilds proportions when switching chassis, wheelbase (S/M/L),
## or tire diameter (60D vs 55D vs 63mm), and animates wheel spin, steering,
## camber, suspension travel, and body roll directly from VehicleState.

var _body_root: Node3D
var _wheel_pivots: Array[Node3D] = []
var _wheel_spinners: Array[Node3D] = []
var _shell_mat: ShaderMaterial # Null for formula cars
var _part_mat: ShaderMaterial

var _shadow: MeshInstance3D
var _look: Array = [] # Body and paint on show, to tell a fresh car from a setup change
var _dirt: float = 0.0
var _dirt_at := Vector3.ZERO

## The track, for the ground height under the shadow. Without one the ground is taken as flat.
var track: TrackData = null

# Procedural electric motor whine synthesizer
var _audio_player: AudioStreamPlayer
var _audio_playback: AudioStreamGeneratorPlayback
var _audio_phase: float = 0.0
var _audio_phase2: float = 0.0
var sound_enabled: bool = true


func _ready() -> void:
	_setup_audio()


func _setup_audio() -> void:
	_audio_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.08
	_audio_player.stream = gen
	_audio_player.volume_db = -14.0
	add_child(_audio_player)
	_audio_player.play()
	_audio_playback = _audio_player.get_stream_playback() as AudioStreamGeneratorPlayback


func rebuild_visuals(cfg: ChassisConfig) -> void:
	if _body_root != null:
		_body_root.queue_free()
	_wheel_pivots.clear()
	_wheel_spinners.clear()

	_body_root = Node3D.new()
	_body_root.name = "CarVisualRoot"
	add_child(_body_root)

	# 1. Body shell. It keeps its own mesh, as its shader needs the second UV set
	var shell_info: Dictionary = BodyBuilder.build_body_shell(_body_root, cfg)
	_shell_mat = shell_info["material"]

	_part_mat = CarMesh.make_material()
	CarMesh.merge(_body_root, _part_mat, shell_info["shell"])

	# 2. Build the 4 Detailed 5-Spoke Wheels (accurately sized to 60D / 55D / 63mm!)
	var tw: float = cfg.get_track_width_m()
	var a_front: float = cfg.get_front_axle_dist_m()
	var b_rear: float = cfg.get_rear_axle_dist_m()
	var half_t: float = tw * 0.5
	var wheel_coords: Array[Vector3] = [
		Vector3(-half_t, 0.0, -a_front),
		Vector3(half_t, 0.0, -a_front),
		Vector3(-half_t, 0.0, b_rear),
		Vector3(half_t, 0.0, b_rear)
	]

	for i in range(4):
		var pivot := Node3D.new()
		pivot.position = wheel_coords[i]
		_body_root.add_child(pivot)
		_wheel_pivots.append(pivot)

		var spinner := Node3D.new()
		pivot.add_child(spinner)
		_wheel_spinners.append(spinner)

		BodyBuilder.build_wheel_mesh(spinner, cfg, i < 2, -1.0 if i % 2 == 0 else 1.0)
		CarMesh.merge(spinner, _part_mat)


	_build_shadow(cfg)
	var look: Array = [cfg.chassis_id, cfg.body_style, cfg.body_color_id]
	set_dirt(_dirt if look == _look else 0.0)
	_look = look
	var outdoor: bool = cfg.surface_id == "outdoor_asphalt" or cfg.surface_data.has("loose")
	_set_light("outdoor", 1.0 if outdoor else 0.0)
	_set_light("room", ROOMS[int(outdoor)])


## How dirty the car is, from 0 to 1.
func set_dirt(amount: float) -> void:
	_dirt = amount
	_set_light("dirt", amount)


func _set_light(param: String, value: Variant) -> void:
	_part_mat.set_shader_parameter(param, value)
	if _shell_mat != null:
		_shell_mat.set_shader_parameter(param, value)


func _build_shadow(cfg: ChassisConfig) -> void:
	if _shadow == null:
		_shadow = MeshInstance3D.new()
		_shadow.mesh = PlaneMesh.new()
		_shadow.mesh.size = Vector2(0.30, 0.56)
		var mat := ShaderMaterial.new()
		mat.shader = SHADOW_SHADER
		_shadow.material_override = mat
		_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_shadow.top_level = true
		add_child(_shadow)
	var front: float = -cfg.get_front_axle_dist_m()
	var rear: float = cfg.get_rear_axle_dist_m()
	var half_t: float = cfg.get_track_width_m() * 0.5
	var formula: bool = _shell_mat == null
	_shadow.material_override.set_shader_parameter("body", Vector4(half_t * 0.55 if formula else half_t + 0.012, (rear - front) * 0.5 + 0.075, (rear + front) * 0.5, 0.030))
	_shadow.material_override.set_shader_parameter("wheels", Vector4(half_t, front, rear, cfg.get_tire_width_m(false) * 0.5))


## Lays the shadow on the ground below the car. It fades and spreads as the car leaves the ground.
func _place_shadow(cfg: ChassisConfig) -> void:
	var at: Vector3 = global_position
	var n := Vector3.UP
	var ground: float = 0.0
	if track != null and track.has_relief:
		ground = track.get_drawn_height(Vector2(at.x, at.z))
		n = track.ground_normal
	var ahead: Vector3 = -global_basis.z - n * n.dot(-global_basis.z)
	if ahead.length_squared() < 0.01: # Standing on its nose
		ahead = global_basis.y - n * n.dot(global_basis.y)
	ahead = ahead.normalized()
	var gap: float = max(at.y - ground - cfg.get_cg_height_m() - 0.006, 0.0)
	var spread: float = 1.0 + min(gap * 1.5, 0.5)
	_shadow.global_transform = Transform3D(Basis(ahead.cross(n) * spread, n, -ahead * spread), Vector3(at.x, ground, at.z) + n * (0.0025 if n == Vector3.UP else 0.008))
	_shadow.material_override.set_shader_parameter("strength", 1.0 / (1.0 + gap * 9.0))


## Loose dirt sticks to a moving car. Three laps or so make it properly dirty.
func _gather_dirt(cfg: ChassisConfig) -> void:
	var moved: float = global_position.distance_to(_dirt_at)
	if not cfg.surface_data.has("loose"):
		if _dirt > 0.0:
			set_dirt(0.0)
	elif moved > 0.5:
		if moved < 2.0 and _dirt < 1.0: # Not when the car was picked up and put down elsewhere
			set_dirt(min(_dirt + moved / 350.0, 1.0))
		_dirt_at = global_position


func sync_from_state(state: VehicleState, cfg: ChassisConfig) -> void:
	global_position = state.render_position
	global_basis = Basis(state.render_orientation)

	if _wheel_pivots.size() == 4:
		var a_front: float = cfg.get_front_axle_dist_m()
		var b_rear: float = cfg.get_rear_axle_dist_m()
		var half_t: float = cfg.get_track_width_m() * 0.5
		var xs: Array[float] = [-half_t, half_t, -half_t, half_t]
		var zs: Array[float] = [-a_front, -a_front, b_rear, b_rear]

		for i in range(4):
			var is_front: bool = i < 2
			var is_left: bool = (i == 0 or i == 2)
			var cam_deg: float = cfg.camber_front_deg if is_front else cfg.camber_rear_deg
			var cam_rad: float = deg_to_rad(cam_deg) * (1.0 if is_left else -1.0) # Negative camber leans the wheel tops inward

			_wheel_pivots[i].position = Vector3(xs[i], state.wheel_hub_local_y[i], zs[i])
			# Positive steer_rad turns Right -> negative Godot Y rotation
			_wheel_pivots[i].rotation = Vector3(0.0, -state.wheel_steer_rad[i], cam_rad)
			# Forward wheel roll around local -X
			_wheel_spinners[i].rotation.x = -state.wheel_angle[i]

	# Brake light glow when braking or strong drag brake
	if _shell_mat != null:
		var braking: bool = state.esc_output < -0.05 or (abs(state.esc_output) < 0.05 and state.speed_mps > 2.0 and cfg.esc_drag_brake > 0.08)
		_shell_mat.set_shader_parameter("brake_glow", 3.2 if braking else 0.5)

	_place_shadow(cfg)
	_gather_dirt(cfg)
	_update_motor_audio(state, cfg)


func _update_motor_audio(state: VehicleState, cfg: ChassisConfig) -> void:
	if _audio_playback == null:
		return
	var frames: int = _audio_playback.get_frames_available()
	if frames <= 0:
		return

	if not sound_enabled:
		for _i in range(frames):
			_audio_playback.push_frame(Vector2.ZERO)
		return

	var base_pitch: float = float(cfg.motor_data.get("sound_pitch_base", 1.0))
	var rpm_norm: float = clamp(state.motor_rpm / 20000.0, 0.0, 1.3)
	var freq: float = (180.0 + rpm_norm * 1350.0) * base_pitch
	var load_amp: float = clamp(abs(state.esc_output) * 0.85 + rpm_norm * 0.35, 0.0, 1.0)
	var vol: float = 0.0 if (rpm_norm < 0.015 and abs(state.esc_output) < 0.02) else (0.04 + load_amp * 0.14)
	var sr: float = 22050.0
	var inc1: float = TAU * freq / sr
	var inc2: float = TAU * (freq * 2.03) / sr

	for _i in range(frames):
		_audio_phase = fmod(_audio_phase + inc1, TAU)
		_audio_phase2 = fmod(_audio_phase2 + inc2, TAU)
		var sample: float = (sin(_audio_phase) * 0.72 + sin(_audio_phase2) * 0.28) * vol
		_audio_playback.push_frame(Vector2(sample, sample))
