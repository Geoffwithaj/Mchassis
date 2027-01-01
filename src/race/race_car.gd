class_name RaceCar
extends RefCounted

## One car on the track with everything it needs to go round: setup, physics, lap clock and a driver.
## Several share one TrackData and take turns, so what the track remembers about the car nearby is kept here in between.

const MARSHAL_AFTER := 1.4      # Seconds on its roof before someone turns the car over
const GIVE_UP_AFTER := 6.0      # Seconds without getting on before someone puts it back on the line
const GOT_ON := 1.0             # m

var cfg: ChassisConfig
var state := VehicleState.new()
var solver := RCPhysicsSolver.new()
var timer := LapTimer.new()
var driver: ComputerDriver

# What happened, for the results and the tests
var laps: Array[float] = []
var board_hits: int = 0
var rolls: int = 0
var marshals: int = 0           # Put back on the line after getting stuck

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
	driver = ComputerDriver.new(_line, cfg, skill, number)


## Puts the car at a distance behind the track's starting spot, and to the right of the line.
func place(behind: float, right: float = 0.0) -> void:
	var i: int = _line.find(Vector2(_track.spawn_pos.x, _track.spawn_pos.z), 0, true)
	while behind > 0.0:
		i = posmod(i - 1, _line.points.size())
		behind -= _line.gaps[i]
	_put_on_line(i, right)
	timer.reset(state.position)
	laps.clear()


func step(others: Array, dt: float) -> void:
	_track._lane_at = _lane_at
	driver.drive(state, others, dt)
	var simulated: float = solver.step(state, cfg, _track, driver.steer, driver.get_drive(), driver.brake, dt)
	var event: Dictionary = timer.update(state.position, _track, simulated)
	_lane_at = _track._lane_at
	if event["lap_completed"]:
		laps.append(event["lap_time"])

	_since_hit += dt
	if state.wall_contact:
		if _since_hit > 0.3:
			board_hits += 1
		_since_hit = 0.0
	if state.is_flipped and state.flipped_timer > MARSHAL_AFTER:
		rolls += 1
		_put_on_line(driver.at, clampf(driver.side, -_line.room_left[driver.at], _line.room_right[driver.at]))
	if _line.ahead_of(_progress_from, driver.at) > GOT_ON:
		_progress_from = driver.at
		_no_progress = 0.0
	elif not driver.waiting:
		_no_progress += dt
		if _no_progress > GIVE_UP_AFTER:
			marshals += 1
			_put_on_line(driver.at, 0.0)


## This car as the other drivers see it.
func seen() -> Array:
	return [driver, state, driver.at, driver.side]


func _put_on_line(i: int, right: float) -> void:
	var p: Vector2 = _line.points[i] + _line.rights[i] * right
	var way: Vector2 = _line.points[(i + 1) % _line.points.size()] - _line.points[i]
	_track.place_car(state, p.x, p.y, atan2(-way.x, -way.y), cfg.get_cg_height_m())
	driver.look_for_car(state)
	timer.clean = false
	_progress_from = i
	_no_progress = 0.0
