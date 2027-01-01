class_name RaceCar
extends RefCounted

## One car on the track: its setup, physics, lap clock and driver, plus the marshal who turns it over or puts it back.
## All cars share one track, which remembers where "the car" is, so that is saved and put back around each step.
## Without a driver it is the player's: set steer, drive and brake before each step.

const MARSHAL_AFTER := 1.4      # Seconds on its roof before someone turns the car over
const GIVE_UP_AFTER := 6.0      # Seconds without getting on before someone puts it back on the line
const GOT_ON := 1.0             # m
const NO_DRIVER := -2.0         # As the skill of the player's car
const CLEAR_SPACE := 0.5        # Nobody is put down closer than this to another car (m)

var cfg: ChassisConfig
var state := VehicleState.new()
var solver := RCPhysicsSolver.new()
var timer := LapTimer.new()
var driver: ComputerDriver
var steer: float = 0.0
var drive: float = 0.0          # Throttle, or below 0 for reverse
var brake: float = 0.0
var at: int = 0                 # Nearest point of the line
var side: float = 0.0           # How far right of it (m)

var lap: Dictionary = {}        # What the lap clock said in the last step
var simulated: float = 0.0      # Time covered by the last step (s)
var laps: Array[float] = []
var board_hits: int = 0
var rolls: int = 0
var marshals: int = 0           # Put back on the line after getting stuck
var knocks: int = 0             # From other cars
var knock: float = 0.0          # Hardest in the last step (m/s), for the sound
var since_touch: float = 1.0
var reaction: float = 0.0       # The driver sits still this much longer (s), at the start

var _track: TrackData
var _line: RaceLine
var _lane_at: int = 0
var _since_hit: float = 1.0
var _no_progress: float = 0.0
var _progress_from: int = 0


func _init(track: TrackData, setup: ChassisConfig, skill: float, number: int = 0) -> void:
	_track = track
	cfg = setup
	_line = RaceLine.for_track(track.track_id)
	if skill != NO_DRIVER:
		hand_over(skill, number)


## Gives the car to a computer driver.
func hand_over(skill: float, number: int = 0) -> void:
	driver = ComputerDriver.new(_line, cfg, skill, number)
	driver.look_for_car(state)


## Puts the car at a distance behind the track's starting spot, and to the right of the line.
func place(behind: float, right: float = 0.0) -> void:
	var i: int = _line.find(Vector2(_track.spawn_pos.x, _track.spawn_pos.z), 0, true)
	while behind > 0.0:
		i = posmod(i - 1, _line.points.size())
		behind -= _line.gaps[i]
	_put_on_line(i, clampf(right, -_line.room_left[i], _line.room_right[i]))
	timer.reset(state.position)
	laps.clear()


## One car by itself. RaceField does the same for several.
func step(others: Array, dt: float) -> void:
	think(others, dt)
	move(dt)
	finish([], dt)


## Chooses the controls. "others" are the other cars as seen() gives them.
func think(others: Array, dt: float) -> void:
	simulated = 0.0
	knock = 0.0
	since_touch += dt
	if driver != null and reaction > 0.0:
		reaction -= dt
		steer = 0.0
		drive = 0.0
		brake = 0.0
		return
	if driver != null:
		driver.drive(state, others, dt)
		at = driver.at
		side = driver.side
		steer = driver.steer
		drive = driver.get_drive()
		brake = driver.brake
		return
	var p := Vector2(state.position.x, state.position.z)
	at = _line.find(p, at)
	if p.distance_to(_line.points[at]) > 1.2:
		at = _line.find(p, at, true)
	side = _line.side_of(p, at)


func move(dt: float) -> void:
	_track._lane_at = _lane_at
	simulated += solver.step(state, cfg, _track, steer, drive, brake, dt)
	_lane_at = _track._lane_at


func touched(hit: float) -> void:
	if hit > 0.0:
		timer.clean = false
		if since_touch > 0.3:
			knocks += 1
	knock = maxf(knock, hit)
	since_touch = 0.0


## The lap clock and the marshal. "others" are the other RaceCars, so nobody is put down on top of one.
func finish(others: Array, dt: float) -> void:
	_track._lane_at = _lane_at
	lap = timer.update(state.position, _track, simulated)
	_lane_at = _track._lane_at
	if lap["lap_completed"]:
		laps.append(lap["lap_time"])

	_since_hit += dt
	if state.wall_contact:
		if _since_hit > 0.3:
			board_hits += 1
		_since_hit = 0.0
	if state.is_flipped and state.flipped_timer > MARSHAL_AFTER:
		rolls += 1
		marshal(others, clampf(side, -_line.room_left[at], _line.room_right[at]))
	if driver == null:
		return
	if _line.ahead_of(_progress_from, at) > GOT_ON:
		_progress_from = at
		_no_progress = 0.0
	else:
		_no_progress += dt * (0.5 if driver.waiting else 1.0)
		if _no_progress > GIVE_UP_AFTER:
			marshals += 1
			marshal(others)


## Puts the car on its wheels near where it is, or a little further back if another car is there.
func marshal(others: Array, right: float = 0.0) -> void:
	var i: int = at
	for _try in range(_line.points.size()):
		var spot: Vector2 = _line.points[i] + _line.rights[i] * right
		if others.all(func(c): return spot.distance_to(Vector2(c.state.position.x, c.state.position.z)) > CLEAR_SPACE):
			break
		i = posmod(i - 1, _line.points.size())
		right = clampf(right, -_line.room_left[i], _line.room_right[i])
	_put_on_line(i, right)


## This car as the other drivers see it.
func seen() -> Array:
	return [driver, state, at, side]


func _put_on_line(i: int, right: float) -> void:
	var p: Vector2 = _line.points[i] + _line.rights[i] * right
	var way: Vector2 = _line.points[(i + 1) % _line.points.size()] - _line.points[i]
	_track.place_car(state, p.x, p.y, atan2(-way.x, -way.y), cfg.get_cg_height_m())
	at = i
	side = right
	if driver != null:
		driver.look_for_car(state)
	timer.clean = false
	_progress_from = i
	_no_progress = 0.0
