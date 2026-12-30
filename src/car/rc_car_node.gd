class_name RCCarNode
extends Node3D

## Procedural 3D visual representation of the M-Chassis / 1:10 FWD RC car.
## Automatically rebuilds proportions when switching chassis, wheelbase (S/M/L),
## or tire diameter (60D vs 55D vs 63mm), and animates wheel spin, steering,
## camber, suspension travel, and body roll directly from VehicleState.

var _body_root: Node3D
var _wheel_pivots: Array[Node3D] = []
var _wheel_spinners: Array[Node3D] = []
var _brake_lights: Array[MeshInstance3D] = []
var _brake_mat: StandardMaterial3D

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
	_brake_lights.clear()

	_body_root = Node3D.new()
	_body_root.name = "CarVisualRoot"
	add_child(_body_root)

	# 1. Sculpted polycarbonate body shell (Mini Cooper, Swift Hatch, Roadster, Fastback, Touring TCR)
	var shell_info: Dictionary = BodyBuilder.build_body_shell(_body_root, cfg)
	_brake_mat = shell_info["brake_mat"] as StandardMaterial3D

	MeshBatcher.merge_children(_body_root)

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

		BodyBuilder.build_wheel_mesh(spinner, cfg, i < 2)
		MeshBatcher.merge_children(spinner)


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
	if _brake_mat != null:
		var braking: bool = state.esc_output < -0.05 or (abs(state.esc_output) < 0.05 and state.speed_mps > 2.0 and cfg.esc_drag_brake > 0.08)
		_brake_mat.emission_energy_multiplier = 3.2 if braking else 0.5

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
