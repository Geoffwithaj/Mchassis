class_name CarSound
extends Node

## Everything to be heard: the car's motor, gears and tires, knocks and landings, and the life of the place.
## All of it is short recordings played faster or slower, so a frame only costs a few numbers.

const FOLDER := "res://assets/sound/"
const SAVE_PATH := "user://sound.json"
const LOOPS: Array[String] = ["motor", "strain", "gears", "roll_carpet", "roll_asphalt", "roll_dirt", "skid_carpet", "skid_asphalt", "skid_dirt"]
const PLACES: Array[String] = ["hall", "outdoors"]
const LEVELS := {"motor": 0.24, "strain": 0.26, "gears": 0.15, "roll": 0.34, "skid": 0.40, "hall": 0.16, "outdoors": 0.20}
const MOTOR_TURNS := 200.0  # Turns a second at which the motor and gear recordings play at their own speed
const TEETH_RATE := 1600.0
const SILENT := 0.0015
const LEAST_BUMP := 0.3     # Softer touches between cars (m/s) aren't heard
const EAR := 4.0            # Full loudness up to this far away (m)

var enabled: bool = true
var bump: float = 0.0          # How hard another car hit this one since the last frame (m/s)
var car_volume: float = 0.8
var place_volume: float = 0.6

var _players: Dictionary = {}
var _volume: Dictionary = {}    # Eased, so nothing clicks
var _hits: Array[AudioStreamPlayer] = []
var _knocks: Array[AudioStream] = []     # With the hall's echo
var _dry_knocks: Array[AudioStream] = [] # Outdoors
var _bumps: Array[AudioStream] = []      # Car against car
var _landing: AudioStream
var _outdoors: bool = false
var _next_hit: int = 0
var _quiet_for: float = 0.0     # Seconds until the next knock may sound
var _before := Vector3.ZERO     # Velocity in the last frame
var _load: float = 0.0
var _panner: AudioEffectPanner


func _ready() -> void:
	for bus in ["Car", "Place", RivalSound.BUS]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var car_bus: int = AudioServer.get_bus_index("Car")
	if AudioServer.get_bus_effect_count(car_bus) == 0:
		AudioServer.add_bus_effect(car_bus, AudioEffectPanner.new())
	_panner = AudioServer.get_bus_effect(car_bus, 0)
	for key in LOOPS + PLACES:
		var stream: AudioStream = load(FOLDER + key + (".ogg" if key in PLACES else ".wav"))
		if stream is AudioStreamWAV:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_begin = 0
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
		else:
			stream.loop = true
		_players[key] = _add_player(stream, "Place" if key in PLACES else "Car")
		_volume[key] = 0.0
	for i in range(3):
		_knocks.append(load(FOLDER + "knock_%d.wav" % (i + 1)))
		_dry_knocks.append(load(FOLDER + "knock_dry_%d.wav" % (i + 1)))
		_bumps.append(load(FOLDER + "bump_%d.wav" % (i + 1)))
		_hits.append(_add_player(null, "Car"))
	_landing = load(FOLDER + "landing.wav")
	_load_settings()


func _add_player(stream: AudioStream, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.bus = bus
	add_child(p)
	return p


func get_stream(key: String) -> AudioStream:
	return _players[key].stream


func pick_bump() -> AudioStream:
	return _bumps[randi() % _bumps.size()]


func pick_knock() -> AudioStream:
	return (_dry_knocks if _outdoors else _knocks)[randi() % 3]


## Called once a frame. running is false while a menu is open.
func update(state: VehicleState, cfg: ChassisConfig, track: TrackData, camera: CameraRig, dt: float, running: bool) -> void:
	_outdoors = track.has_relief or track.has_grass
	_set_loop("hall", LEVELS["hall"] if not _outdoors else 0.0, 1.0, dt)
	_set_loop("outdoors", LEVELS["outdoors"] if _outdoors else 0.0, 1.0, dt)

	# How the car reaches the ear: fainter with distance, from its side of the screen, and a touch higher as it comes nearer
	var to_car: Vector3 = state.render_position - camera.global_position
	var away: float = maxf(to_car.length(), 0.3)
	var near: float = 1.25 if camera.mode == CameraRig.Mode.CHASE else pow(minf(EAR / away, 1.0), 0.75)
	var bend: float = 1.0
	if camera.mode == CameraRig.Mode.ROSTRUM:
		bend = 1.0 - clampf(state.velocity.dot(to_car) / away, -30.0, 30.0) / 343.0
	_panner.pan = clampf(camera.global_basis.x.dot(to_car) / away * 0.9, -0.6, 0.6)

	var speed: float = state.speed_mps
	var turns: float = absf(state.motor_rpm) / 60.0
	_load = lerpf(_load, absf(state.esc_output), 1.0 - exp(-14.0 * dt))
	var live: float = near if running else 0.0
	var pitch: float = turns / MOTOR_TURNS * float(cfg.motor_data.get("sound_pitch_base", 1.0)) * bend
	var going: float = smoothstep(0.03, 0.35, turns / MOTOR_TURNS)
	_set_loop("motor", LEVELS["motor"] * live * going * (0.45 + 0.55 * _load), pitch, dt)
	_set_loop("strain", LEVELS["strain"] * live * _load * smoothstep(0.02, 0.25, turns / MOTOR_TURNS) * (1.0 - 0.55 * smoothstep(1.0, 3.0, pitch)), pitch, dt)
	_set_loop("gears", LEVELS["gears"] * live * going * (0.55 + 0.45 * _load), turns * cfg.pinion_teeth / TEETH_RATE * 0.5 * bend, dt)

	# Tires: rolling grows with speed, sliding with how fast the rubber is dragged over the ground
	var ground: String = "dirt" if cfg.surface_data.has("loose") else ("asphalt" if cfg.surface_id == "outdoor_asphalt" else "carpet")
	var touching: float = 0.0
	var drag: float = 0.0
	for i in range(4):
		if state.wheel_grounded[i]:
			touching += 0.25
			var side: float = absf(sin(state.wheel_slip_angle[i])) * speed
			var along: float = absf(state.wheel_slip_ratio[i]) * maxf(speed, 0.5)
			drag = maxf(drag, sqrt(side * side + along * along) * clampf(state.wheel_load_n[i] / 3.0, 0.0, 1.3))
	var slide: float = smoothstep(0.35, 2.6, drag)
	for kind in ["carpet", "asphalt", "dirt"]:
		var here: float = live if kind == ground else 0.0
		_set_loop("roll_" + kind, LEVELS["roll"] * here * touching * smoothstep(0.1, 7.0, speed), (0.65 + 0.075 * minf(speed, 12.0)) * bend, dt)
		_set_loop("skid_" + kind, LEVELS["skid"] * here * slide, (0.85 + 0.10 * minf(drag, 3.0)) * bend, dt)

	# Knocks and landings show as a jump in the car's velocity
	_quiet_for -= dt
	if running:
		var jolt: Vector3 = state.velocity - _before
		var hit: float = Vector2(jolt.x, jolt.z).length()
		if bump > LEAST_BUMP and _quiet_for <= 0.0:
			var hard: float = clampf(bump / 4.0, 0.0, 1.0)
			_strike(pick_bump(), near * (0.15 + 0.85 * hard), lerpf(1.12, 0.92, hard) * randf_range(0.96, 1.04))
			_quiet_for = 0.09
		elif state.wall_contact and hit > 0.25 and _quiet_for <= 0.0:
			var hard: float = clampf(hit / 5.0, 0.0, 1.0)
			_strike(pick_knock(), near * (0.10 + 0.90 * hard), lerpf(1.12, 0.92, hard) * randf_range(0.96, 1.04))
			_quiet_for = 0.09
		elif jolt.y > 0.7 and _before.y < -0.6 and touching > 0.0 and _quiet_for <= 0.0:
			var hard: float = clampf(jolt.y / 3.5, 0.0, 1.0)
			_strike(_landing, near * (0.15 + 0.85 * hard), lerpf(1.15, 0.9, hard))
			_quiet_for = 0.15
	_before = state.velocity


func _strike(stream: AudioStream, loud: float, pitch: float) -> void:
	if not enabled:
		return
	var p: AudioStreamPlayer = _hits[_next_hit]
	_next_hit = (_next_hit + 1) % _hits.size()
	p.stream = stream
	p.volume_db = linear_to_db(maxf(loud * 0.8, SILENT))
	p.pitch_scale = pitch
	p.play()


func _set_loop(key: String, loud: float, pitch: float, dt: float) -> void:
	var p: AudioStreamPlayer = _players[key]
	if not enabled:
		loud = 0.0
	var now: float = lerpf(_volume[key], loud, 1.0 - exp(-(2.0 if key in PLACES else 18.0) * dt))
	_volume[key] = now
	if now < SILENT and loud < SILENT:
		if p.playing: # Silent sounds are not mixed at all
			p.stop()
		return
	p.volume_db = linear_to_db(maxf(now, SILENT))
	p.pitch_scale = clampf(pitch, 0.05, 6.0)
	if not p.playing:
		p.play(randf() * p.stream.get_length())


func set_volumes(car: float, place: float) -> void:
	car_volume = clampf(car, 0.0, 1.0)
	place_volume = clampf(place, 0.0, 1.0)
	for bus in ["Car", RivalSound.BUS]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus), linear_to_db(maxf(car_volume * car_volume * 2.2, 0.0001)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Place"), linear_to_db(maxf(place_volume * place_volume * 2.5, 0.0001)))


func save_settings() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"on": enabled, "car": car_volume, "place": place_volume}))


func _load_settings() -> void:
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH)) if FileAccess.file_exists(SAVE_PATH) else null
	if saved is Dictionary:
		enabled = bool(saved.get("on", true))
		set_volumes(float(saved.get("car", car_volume)), float(saved.get("place", place_volume)))
	else:
		set_volumes(car_volume, place_volume)
