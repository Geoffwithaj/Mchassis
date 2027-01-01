class_name CameraRig
extends Camera3D

## The views, in the order the camera button steps through them:
##   Stand, Stand close: from the driver's stand, zoomed so the car keeps the same size wherever it is
##   Stand wide: the same place without any zoom, only the driver's head turning
##   Chase: behind the car, following where it is going rather than where its nose points
##   Overhead: the whole track from above

enum Mode {
	ROSTRUM = 0,
	CHASE = 1,
	OVERHEAD = 2
}

## frame: height of the view at the car, in metres. fov: fixed view, in degrees. short: for the button.
const VIEWS: Array[Dictionary] = [
	{"name": "Stand", "short": "Stand", "mode": Mode.ROSTRUM, "frame": 2.35},
	{"name": "Stand close", "short": "Close", "mode": Mode.ROSTRUM, "frame": 1.65},
	{"name": "Stand wide", "short": "Wide", "mode": Mode.ROSTRUM, "fov": 55.0},
	{"name": "Chase", "short": "Chase", "mode": Mode.CHASE},
	{"name": "Overhead", "short": "Top", "mode": Mode.OVERHEAD},
]
const SAVE_PATH := "user://view.json"

# Stand
const LEAD_SECONDS := 0.34     # How far ahead of the car the view aims
const LEAD_LIMIT := 0.46       # Most the car may sit off centre, as a share of half the screen
const LEAD_EASE := 0.22        # Seconds the aim takes to swing over when the car turns
const STAND_EDGE := 0.84       # The car never gets closer to the edge of the screen than this share of the way
const SPEED_ZOOM := 0.22       # How much wider the view gets at speed
const FULL_SPEED := 8.0        # m/s
const PORTRAIT_FRAME := 1.5

# Stand wide. The further the car is from the middle, the more the head turns after it
const HEAD_PULL := 0.7         # 1/s
const HEAD_CHASE := 3.0        # Added to that as the car nears the edge of the screen, 1/s
const HEAD_REST := Vector2(0.1, 0.6) # How far off the middle the car may be before the head gets going, as a share of the way to the edge
const HEAD_LAG := 0.2          # Seconds it takes to start and stop turning
const HEAD_EDGE := Vector2(0.86, 0.80) # The car never gets closer to the edge than this
const HEAD_NOD := 0.15         # How far the head tips with the car, from looking at the middle of the track. The eyes do the rest
const HEAD_NOD_PULL := 4.0     # 1/s
const HEAD_NOD_ROOM := 0.68    # Past this share of the way to the top or bottom edge, the head tips with the car after all
const HEAD_STEP := 0.01        # Seconds

# Chase
const TURN_RATE := 6.5         # Pull of the follow, 1/s
const TURN_LIMIT := 2.6        # Fastest the view may swing round, rad/s
const NOSE_SPEED := 1.0        # Below this it follows the nose, above TRAVEL_SPEED the direction of travel
const TRAVEL_SPEED := 2.5

var view: int = 0
var mode: int = Mode.ROSTRUM

var _rostrum_pos: Vector3 = Vector3(0.0, 3.0, 10.6)
var _overhead_height: float = 16.5
var _initialized: bool = false
var _hills: TrackData = null # The track, if it has any: the chase camera then lets the car rise and drop
var _last_car: Vector3 = Vector3.ZERO
var _height: float = 0.0       # Smoothed height of the car
var _lead: Vector2 = Vector2.ZERO
var _lead_speed: Vector2 = Vector2.ZERO
var _frame: float = 2.35
var _head := Vector2.ZERO      # Which way the driver looks: to the side and up, rad
var _head_speed := Vector2.ZERO
var _heading: float = 0.0
var _turning: float = 0.0
var _slow_speed: float = 0.0   # Lags behind the car's speed, so the gap between them is its acceleration


func _init() -> void:
	near = 0.04


func configure_for_track(track: TrackData) -> void:
	_rostrum_pos = track.rostrum_pos
	_hills = track if track.has_relief else null
	_overhead_height = 1.12 * max(track.half_width / 0.867, track.half_depth / 0.488)
	_initialized = false


## On upright screens the zoom follows the width, and the overhead view turns to run the carpet up the screen.
func set_portrait(on: bool) -> void:
	keep_aspect = Camera3D.KEEP_WIDTH if on else Camera3D.KEEP_HEIGHT


func set_view(index: int) -> void:
	var before: Dictionary = VIEWS[view]
	view = posmod(index, VIEWS.size())
	mode = VIEWS[view]["mode"]
	if mode != before["mode"] or VIEWS[view].has("fov") != before.has("fov"): # Stand and Stand close glide into each other
		_initialized = false


func cycle_view() -> void:
	set_view(view + 1)
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"view": VIEWS[view]["name"]}))


## Takes up the view used last time.
func load_view() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	for i in range(VIEWS.size()):
		if saved is Dictionary and saved.get("view", "") == VIEWS[i]["name"]:
			set_view(i)


func get_view_name() -> String:
	return VIEWS[view]["name"]


func get_short_name() -> String:
	return VIEWS[view]["short"]


func update_camera(state: VehicleState, dt: float) -> void:
	var car: Vector3 = state.render_position
	var fresh: bool = not _initialized or car.distance_to(_last_car) > 1.5 # Also after the car is put somewhere else
	_initialized = true
	_last_car = car
	_height = car.y if fresh else lerpf(_height, car.y, 1.0 - exp(-(3.5 if mode == Mode.CHASE else 8.0) * dt))
	match mode:
		Mode.ROSTRUM:
			if VIEWS[view].has("fov"):
				_turn_head(car, dt, fresh)
			else:
				_watch_from_stand(state, car, dt, fresh)
		Mode.CHASE:
			_follow(state, car, dt, fresh)
		Mode.OVERHEAD:
			# Fits the whole carpet at 16:9 and this field of view
			var upright: bool = keep_aspect == Camera3D.KEEP_WIDTH
			look_at_from_position(Vector3(0.0, _overhead_height, 0.0 if upright else 1.5), Vector3.ZERO, Vector3.RIGHT if upright else Vector3.UP)
			fov = 52.0


func _watch_from_stand(state: VehicleState, car: Vector3, dt: float, fresh: bool) -> void:
	var upright: bool = keep_aspect == Camera3D.KEEP_WIDTH
	var going := Vector2(state.velocity.x, state.velocity.z)
	var wanted: float = VIEWS[view]["frame"] * (1.0 + SPEED_ZOOM * smoothstep(1.0, FULL_SPEED, going.length()))
	if upright: # Here it is the width of the view that is held
		wanted *= PORTRAIT_FRAME
	_frame = wanted if fresh else lerpf(_frame, wanted, 1.0 - exp(-3.0 * dt))

	# Aim ahead of the car, but never so far that it nears the edge of the screen
	var screen: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var aspect: float = screen.x / maxf(screen.y, 1.0)
	var half := Vector2(_frame, _frame / aspect) * 0.5 if upright else Vector2(_frame * aspect, _frame) * 0.5
	var to_car: Vector3 = car - _rostrum_pos
	var deep: Vector2 = Vector2(to_car.x, to_car.z).normalized()
	var across := Vector2(-deep.y, deep.x)
	var dip: float = clampf(-to_car.y / to_car.length(), 0.12, 1.0) # Ground seen at a slant looks shorter
	var ahead: Vector2 = going * LEAD_SECONDS
	var limit := Vector2(half.x, half.y / dip) * LEAD_LIMIT
	var shift := Vector2(ahead.dot(across) / limit.x, ahead.dot(deep) / limit.y)
	ahead /= maxf(1.0, shift.length())
	if fresh:
		_lead = ahead
		_lead_speed = Vector2.ZERO
	else:
		var eased: Array = _ease(_lead - ahead, _lead_speed, 1.0 / LEAD_EASE, dt)
		_lead = ahead + eased[0]
		_lead_speed = eased[1]
	fov = clampf(rad_to_deg(2.0 * atan(_frame * 0.5 / to_car.length())), 1.5, 75.0)
	var side: float = tan(deg_to_rad(fov) * 0.5)
	var edge: Vector2 = (Vector2(side, side / aspect) if upright else Vector2(side * aspect, side)) * STAND_EDGE
	var share: float = 1.0
	if not _aim_ahead(car, 1.0, edge): # Passing close under the stand the aim can run away from the car: hold it back just enough
		var most: float = 1.0
		share = 0.0
		for _i in range(9):
			var middle: float = (share + most) * 0.5
			if _aim_ahead(car, middle, edge):
				share = middle
			else:
				most = middle
	_aim_ahead(car, share, edge)


## Points the view at this share of the way ahead of the car. True if that keeps the car within the edge.
func _aim_ahead(car: Vector3, share: float, edge: Vector2) -> bool:
	look_at_from_position(_rostrum_pos, Vector3(car.x + _lead.x * share, _height, car.z + _lead.y * share), Vector3.UP)
	var at: Vector3 = transform.basis.inverse() * (car - _rostrum_pos)
	return at.z < 0.0 and absf(at.x) <= edge.x * -at.z and absf(at.y) <= edge.y * -at.z


## A person on the stand: the view only turns, and leaves the car some room before it does.
func _turn_head(car: Vector3, dt: float, fresh: bool) -> void:
	var upright: bool = keep_aspect == Camera3D.KEEP_WIDTH
	fov = VIEWS[view]["fov"]
	var screen: Vector2 = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var aspect: float = screen.x / maxf(screen.y, 1.0)
	var side: float = tan(deg_to_rad(fov) * 0.5)
	var half := Vector2(atan(side), atan(side / aspect)) if upright else Vector2(atan(side * aspect), atan(side))
	var at := _angles(Vector3(car.x, _height, car.z) - _rostrum_pos)
	# The head stays near one tilt: a car near the stand runs down the screen instead of pulling the whole view down
	var rest: float = _angles(-_rostrum_pos).y
	var room: float = half.y * HEAD_NOD_ROOM
	var down: float = at.y if fresh else _seen_tilt(at)
	var low: float = (down - rest) * (1.0 - HEAD_NOD)
	var wanted := Vector2(at.x, down - low / pow(1.0 + pow(absf(low) / room, 4.0), 0.25))
	if fresh:
		_head = wanted
		_head_speed = Vector2.ZERO
	else:
		var steps: int = maxi(1, ceili(dt / HEAD_STEP))
		var h: float = dt / steps
		var ease_in: float = 1.0 - exp(-h / HEAD_LAG)
		for _i in range(steps):
			var off := Vector2(wrapf(wanted.x - _head.x, -PI, PI), wanted.y - _head.y)
			for k in range(2):
				var share: float = absf(off[k]) / half[k]
				var pull: float = HEAD_PULL * share / (share + HEAD_REST[k]) + HEAD_CHASE * smoothstep(0.4, HEAD_EDGE[k], share)
				if k == 1:
					pull = HEAD_NOD_PULL
				_head_speed[k] = lerpf(_head_speed[k], off[k] * pull, ease_in)
				_head[k] += _head_speed[k] * h
	_head.x = at.x - clampf(wrapf(at.x - _head.x, -PI, PI), -half.x * HEAD_EDGE.x, half.x * HEAD_EDGE.x)
	down = _seen_tilt(at)
	_head.y = down - clampf(down - _head.y, -half.y * HEAD_EDGE.y, half.y * HEAD_EDGE.y)
	var look := Vector3(sin(_head.x) * cos(_head.y), sin(_head.y), -cos(_head.x) * cos(_head.y))
	look_at_from_position(_rostrum_pos, _rostrum_pos + look, Vector3.UP)


## How far up or down the car is for a head turned as it is now: off to one side, something below the eyes sits lower on the screen.
func _seen_tilt(at: Vector2) -> float:
	return atan2(tan(at.y), maxf(cos(at.x - _head.x), 0.05))


static func _angles(to: Vector3) -> Vector2:
	return Vector2(atan2(to.x, -to.z), atan2(to.y, Vector2(to.x, to.z).length()))


func _follow(state: VehicleState, car: Vector3, dt: float, fresh: bool) -> void:
	var nose3: Vector3 = -Basis(state.render_orientation).z
	var nose := Vector2(nose3.x, nose3.z)
	var going := Vector2(state.velocity.x, state.velocity.z)
	var speed: float = going.length()
	var wanted: float = _heading
	if nose.length() > 0.2: # Not while standing on end
		var forward: bool = going.dot(nose) >= 0.0
		if forward or speed < TRAVEL_SPEED:
			wanted = nose.angle()
			if forward and speed > NOSE_SPEED:
				wanted = lerp_angle(wanted, going.angle(), 0.85 * smoothstep(NOSE_SPEED, TRAVEL_SPEED, speed))
		# Travelling backwards fast, in a spin: hold still until it is over
	var gain: float = speed * signf(going.dot(nose))
	if fresh:
		_heading = nose.angle()
		_turning = 0.0
		_slow_speed = gain
	else:
		var off: float = wrapf(_heading - wanted, -PI, PI)
		var eased: Array = _ease(off, _turning, TURN_RATE, dt)
		var most: float = TURN_LIMIT * dt
		var step: float = clampf(eased[0] - off, -most, most)
		_heading = wrapf(_heading + step, -PI, PI)
		_turning = clampf(eased[1], -TURN_LIMIT, TURN_LIMIT)
		_slow_speed = lerpf(_slow_speed, gain, 1.0 - exp(-1.8 * dt))
	var back := Vector3(-cos(_heading), 0.0, -sin(_heading))
	var far: float = (0.72 if _hills == null else 0.94) + clampf((gain - _slow_speed) * 0.045, -0.06, 0.16)
	var at: Vector3 = Vector3(car.x, 0.0, car.z) + back * far
	var aim := Vector3(car.x, car.y + 0.055, car.z)
	if _hills == null:
		at.y = _height + 0.30
	else: # Follow the ground's height lazily, so crests and drops show against the view
		at.y = maxf(_height + 0.32, _hills.get_drawn_height(Vector2(at.x, at.z)) + 0.17)
		aim.y = lerpf(_height, car.y, 0.35) + 0.055
	look_at_from_position(at, aim, Vector3.UP)
	fov = 48.0


## One step of a pull towards zero that arrives as fast as it can without swinging past. The same at any frame rate.
static func _ease(off: Variant, rate: Variant, pull: float, dt: float) -> Array:
	var push: Variant = rate + off * pull
	var fade: float = exp(-pull * dt)
	return [(off + push * dt) * fade, (rate - push * pull * dt) * fade]
