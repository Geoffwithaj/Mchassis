class_name RivalSound
extends Node3D

## What is heard of another car in a race: motor, gears and tires, and its knocks. Plainer than CarSound, which is the player's,
## and quieter, so their own motor still tells the player what the car is doing.

const LOOPS := {"motor": 0.15, "strain": 0.15, "gears": 0.08, "skid": 0.22}
const BUS := "Rivals"           # Not the player's: that one pans with the player's car

var sound: CarSound             # Recordings, and whether sound is on

var _players: Dictionary = {}
var _volume: Dictionary = {}
var _hit: AudioStreamPlayer3D
var _load: float = 0.0
var _quiet_for: float = 0.0
var _before := Vector3.ZERO
var _tune: float = randf_range(0.97, 1.03) # No two motors are quite alike


func setup(from: CarSound, cfg: ChassisConfig) -> void:
	sound = from
	var ground: String = "dirt" if cfg.surface_data.has("loose") else ("asphalt" if cfg.surface_id == "outdoor_asphalt" else "carpet")
	for key in LOOPS:
		_players[key] = _add_player(sound.get_stream("skid_" + ground if key == "skid" else key))
		_volume[key] = 0.0
	_hit = _add_player(null)


func _add_player(stream: AudioStream) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.stream = stream
	p.bus = BUS
	p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED # Worked out below, as for the player's car
	p.attenuation_filter_cutoff_hz = 20500.0
	p.panning_strength = 0.7
	add_child(p)
	return p


## Called once a frame. bump is how hard another car hit this one (m/s), or 0 if that is heard from somewhere else.
func update(state: VehicleState, cfg: ChassisConfig, camera: Camera3D, dt: float, running: bool, bump: float) -> void:
	global_position = state.render_position
	var to_car: Vector3 = state.render_position - camera.global_position
	var away: float = maxf(to_car.length(), 0.3)
	var near: float = pow(minf(CarSound.EAR / away, 1.0), 0.75)
	var bend: float = 1.0 - clampf(state.velocity.dot(to_car) / away, -30.0, 30.0) / 343.0
	var live: float = near if running and sound.enabled else 0.0
	var turns: float = absf(state.motor_rpm) / 60.0
	var share: float = turns / CarSound.MOTOR_TURNS
	_load = lerpf(_load, absf(state.esc_output), 1.0 - exp(-14.0 * dt))
	var pitch: float = share * float(cfg.motor_data.get("sound_pitch_base", 1.0)) * bend * _tune
	var going: float = smoothstep(0.03, 0.35, share)
	_set_loop("motor", live * going * (0.45 + 0.55 * _load), pitch, dt)
	_set_loop("strain", live * _load * smoothstep(0.02, 0.25, share) * (1.0 - 0.55 * smoothstep(1.0, 3.0, pitch)), pitch, dt)
	_set_loop("gears", live * going * (0.55 + 0.45 * _load), turns * cfg.pinion_teeth / CarSound.TEETH_RATE * 0.5 * bend, dt)
	var drag: float = 0.0
	for i in range(4):
		if state.wheel_grounded[i]:
			drag = maxf(drag, absf(sin(state.wheel_slip_angle[i])) * state.speed_mps * clampf(state.wheel_load_n[i] / 3.0, 0.0, 1.3))
	_set_loop("skid", live * smoothstep(0.35, 2.6, drag), (0.85 + 0.10 * minf(drag, 3.0)) * bend, dt)

	_quiet_for -= dt
	var jolt: float = Vector2(state.velocity.x - _before.x, state.velocity.z - _before.z).length()
	_before = state.velocity
	if live <= 0.0 or _quiet_for > 0.0:
		return
	if bump > CarSound.LEAST_BUMP:
		_strike(sound.pick_bump(), near * 0.8, bump / 4.0)
	elif state.wall_contact and jolt > 0.25:
		_strike(sound.pick_knock(), near * 0.55, jolt / 5.0)


func _strike(stream: AudioStream, near: float, hard: float) -> void:
	hard = clampf(hard, 0.0, 1.0)
	_hit.stream = stream
	_hit.volume_db = linear_to_db(maxf(near * (0.10 + 0.90 * hard) * 0.8, CarSound.SILENT))
	_hit.pitch_scale = lerpf(1.12, 0.92, hard) * randf_range(0.96, 1.04)
	_hit.play()
	_quiet_for = 0.12


func _set_loop(key: String, loud: float, pitch: float, dt: float) -> void:
	var p: AudioStreamPlayer3D = _players[key]
	loud *= LOOPS[key]
	var now: float = lerpf(_volume[key], loud, 1.0 - exp(-18.0 * dt))
	_volume[key] = now
	if now < CarSound.SILENT and loud < CarSound.SILENT:
		if p.playing:
			p.stop()
		return
	p.volume_db = linear_to_db(maxf(now, CarSound.SILENT))
	p.pitch_scale = clampf(pitch, 0.05, 6.0)
	if not p.playing:
		p.play(randf() * p.stream.get_length())
