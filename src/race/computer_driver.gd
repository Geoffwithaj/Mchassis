class_name ComputerDriver
extends RefCounted

## Drives a car round a track with the controls a player has: steering, throttle, brake and the reverse button.
##
## "skill" runs from 1, smooth and quick, to 0, rough and slow. A rough driver isn't slowed down. They look at the car less often,
## so they steer in jerks, misjudge where to brake and turn in, and snatch at the wheel. The time they lose comes from that.
## Below 0, down to -2, are beginners: as rough as 0 or nearly, and they also drive well inside what the car can do, not at the
## same pace through every corner, and now and then they get one badly wrong.

const SHORTEST_LOOK := 0.30     # How far down the line to steer for (m), plus a share of the speed
const LOOK_TIME := 0.085        # s
const SLIDE_LIMIT := 0.14       # Tail slide (rad) at which the driver starts to lift
const SEE_AHEAD := 3.0          # Other cars further on than this don't matter yet (m)
const CAR_LENGTH := 0.46
const PASS_WIDTH := 0.30        # Between the middles of two cars side by side (m)
const LOOK_AWAY := 0.07         # The roughest driver: seconds between looks at the car,
const SNATCH := 0.35            # and how much too far they turn the wheel
const STUCK_AFTER := 0.5        # s without getting anywhere
const BEGINNER_PACE := 0.72     # Share of the speed the car could do that skill -1 uses. Below -1 it goes on falling
const BEGINNER_MOOD := 0.05     # How much skill -1 varies its pace, a few corners at a time
const BEGINNER_SLIPS := 0.06    # Chance that skill -1 gets a corner badly wrong, which starts at SLIPS_FROM
const SLIPS_FROM := 0.4
const BEGINNER_ROUGH := 0.75    # Their roughness. Slower driving needs fewer corrections

# Controls, to be fed to the solver as RadioInput's are
var steer: float = 0.0
var throttle: float = 0.0
var brake: float = 0.0
var reverse: bool = false

var skill: float
var _rough: float               # 0 to 1. Nobody is perfectly smooth
var _usual_pace: float          # Share of the planned speeds a beginner dares to use. 1 from skill 0 up
var _pace: float                # The same for this corner
var _mood: float = 0.0
var _slips: float               # Chance of getting a corner badly wrong
var _gone: float = 0.0          # Seconds left of not looking, with the controls left as they were
var boldness: float             # Style: -1 careful .. +1 takes chances on the brakes
var at: int = 0                 # Nearest point of the line
var side: float = 0.0           # How far right of the line the car is (m)
var plan := PackedFloat32Array() # Speed to be doing at each point of the line (m/s)
var waiting: bool = false       # Held up by a car in front

var _line: RaceLine
var _cfg: ChassisConfig
var _dirt: bool = false
var _rng := RandomNumberGenerator.new()
var _brake_power: float
var _grip: float                # Sideways, in g at standstill
var _press: float               # Downforce in g, per (m/s)^2
var _until_look: float = 0.0    # Time to the next look at the car
var _offset: float = 0.0        # Where the driver wants to be, right of the line (m)
var _miss_brake: float = 0.0    # This corner's misjudgements: seconds late on the brakes,
var _miss_line: float = 0.0     # metres off the line
var _trust: float = 1.0          # Share of the planned speeds used. Falls after a spin or a roll and comes back corner by corner
var _lost_it: bool = false
var _slowing: bool = false
var _stuck_for: float = 0.0
var _backing: float = 0.0       # Time left in reverse
var _tries: int = 0
var _back_way: float = 0.0


func _init(line: RaceLine, cfg: ChassisConfig, how_skilled: float, number: int = 0) -> void:
	_line = line
	_cfg = cfg
	_dirt = cfg.surface_data.has("loose")
	skill = clampf(how_skilled, -2.0, 1.0)
	_rough = lerpf(1.0, 0.14, skill) if skill >= 0.0 else lerpf(1.0, BEGINNER_ROUGH, minf(-skill, 1.0))
	_usual_pace = lerpf(1.0, BEGINNER_PACE, maxf(-skill, 0.0))
	_slips = BEGINNER_SLIPS * maxf(-skill - SLIPS_FROM, 0.0) / (1.0 - SLIPS_FROM)
	_rng.seed = 7919 * (number + 1)
	boldness = _rng.randf_range(-1.0, 1.0)
	_brake_power = maxf(float(cfg.motor_data["brake_torque_nm"]) * cfg.esc_brake_strength * cfg.get_fdr() * Drivetrain.DRIVE_EFFICIENCY / cfg.get_tire_radius_m(cfg.drivetrain == "FWD") / cfg.mass_kg, 1.0)
	_plan_speeds()
	_judge_corner()


## Call after the car has been put somewhere by hand.
func look_for_car(car: VehicleState) -> void:
	at = _line.find(Vector2(car.position.x, car.position.z), at, true)
	_stuck_for = 0.0
	_backing = 0.0
	_tries = 0
	_until_look = 0.0


## Chooses the controls for the next dt. "others" are the other cars' drivers and states, as [ComputerDriver or null, VehicleState, point, side].
func drive(car: VehicleState, others: Array, dt: float) -> void:
	var p := Vector2(car.position.x, car.position.z)
	at = _line.find(p, at)
	side = _line.side_of(p, at)
	if p.distance_to(_line.points[at]) > 1.2: # Thrown off: take the nearest part of the track
		at = _line.find(p, at, true)
	_until_look -= dt
	if _watch_stuck(car, p, dt):
		return
	if _gone > 0.0:
		_gone -= dt
		throttle = maxf(throttle, 0.35)
		brake = 0.0
		return
	if _until_look > 0.0: # Rough drivers leave the controls as they were for a moment
		return
	_until_look += LOOK_AWAY * _rough

	var v: float = car.speed_mps
	var most: float = _watch_others(car, others)
	var turn: Basis = Basis(car.orientation).inverse()
	var local_v: Vector3 = turn * car.velocity
	var nose := Vector2(-Basis(car.orientation).z.x, -Basis(car.orientation).z.z)

	# Steering
	var i: int = _on(at, SHORTEST_LOOK + (LOOK_TIME + 0.5 * LOOK_AWAY * _rough) * v)
	var aim: Vector2 = _line.points[i] + _line.rights[i] * clampf(_offset + _miss_line, -_line.room_left[i], _line.room_right[i])
	var to: Vector3 = turn * Vector3(aim.x - p.x, 0.0, aim.y - p.y)
	var bend: float = 2.0 * to.x / maxf(to.length_squared(), 0.01)
	var tail: float = atan2(local_v.x + _cfg.get_rear_axle_dist_m() * car.angular_velocity.y, maxf(-local_v.z, 1.0))
	var angle: float = atan(bend * _cfg.get_wheelbase_m()) + 0.05 * (bend * v + car.angular_velocity.y)
	angle = angle * 1.15 + tail * (0.6 if _dirt else 0.25)
	steer = clampf(angle / deg_to_rad(_cfg.get_steer_lock_deg()) * (1.0 + SNATCH * _rough), -1.0, 1.0)

	# Speed
	var soon: int = _on(at, v * (0.06 - _miss_brake) + 0.08) if _miss_brake < 0.06 else _back(at, v * (_miss_brake - 0.06))
	var next: int = (soon + 1) % plan.size()
	var spun: bool = absf(tail) > 0.9 or car.is_flipped
	if spun and not _lost_it:
		_trust = maxf(_trust - 0.06, 0.7)
	_lost_it = spun
	var planned: float = plan[soon] * _trust * _pace
	var goal: float = minf(planned, most)
	if absf(side - _offset) > 0.5: # Well off the line: the plan doesn't fit
		goal = minf(goal, maxf(plan[at] * 0.7, 1.2))
	var facing: float = nose.dot(_way(at))
	if facing < 0.3:
		goal = minf(goal, 1.0)
	var want: float = 8.0 * (goal - v)
	if goal == planned:
		want += _pace * _pace * (plan[next] * plan[next] - plan[soon] * plan[soon]) / (2.0 * _line.gaps[soon])
	var slide: float = absf(tail)
	var ease_off: float = clampf(1.0 - (2.0 * (slide - 0.35) if _dirt else 4.0 * (slide - SLIDE_LIMIT)), 0.0, 1.0)
	throttle = clampf((want + 0.4) / maxf(_power(v), 0.5), 0.0, 1.0) * ease_off
	brake = clampf((-want - 1.0) / _brake_power, 0.0, 1.0) * ease_off
	if _cfg.drivetrain == "RWD": # Any more than the rear tires have left spins the car
		var hold: float = _grip * RCPhysicsSolver.GRAVITY * (1.0 + _press * v * v)
		var left: float = hold * 0.85 * (1.0 - _cfg.front_weight_bias) * sqrt(maxf(0.02, 1.0 - pow(v * car.angular_velocity.y / hold, 2.0)))
		left *= lerpf(1.0, 1.6, maxf(skill, 0.0)) # The good ones know when they can ask for more
		throttle = minf(throttle, left / maxf(_power(v), 0.5))
		brake = minf(brake, left / _brake_power)
	reverse = false

	var slowing: bool = plan[next] < plan[soon] - 0.005
	if _slowing and not slowing: # Past the corner's slowest point: on to the next one
		_judge_corner()
	_slowing = slowing


## What the solver takes for throttle, as RadioInput.get_drive() gives it.
func get_drive() -> float:
	return -1.0 if reverse else throttle


## How well the next corner will be judged.
func _judge_corner() -> void:
	_miss_brake = _rough * (0.07 + 0.03 * boldness + 0.08 * _rng.randfn())
	_trust = minf(_trust + 0.0015, 1.0)
	_miss_line = clampf(_rough * 0.26 * _rng.randfn(), -0.45, 0.45)
	_pace = _usual_pace
	if skill < 0.0:
		_mood = 0.8 * _mood + 0.6 * _rng.randfn()
		_pace *= clampf(1.0 - skill * BEGINNER_MOOD * _mood, 0.8, 1.2)
		if _rng.randf() < _slips:
			_gone = _rng.randf_range(0.5, 1.3)


func _watch_stuck(car: VehicleState, p: Vector2, dt: float) -> bool:
	if _backing > 0.0:
		_backing -= dt
		steer = _back_way
		throttle = 0.0
		brake = 0.0
		reverse = true
		if _backing <= 0.0:
			reverse = false
			_until_look = 0.0
		return true
	if car.speed_mps > 0.35:
		_stuck_for = maxf(_stuck_for - dt, 0.0)
		if car.speed_mps > 1.5:
			_tries = 0
		return false
	_stuck_for += dt * (0.3 if waiting else 1.0) # Give a car in front time to get going, but two can't wait for each other for ever
	if _stuck_for < STUCK_AFTER:
		return false
	# Back out with the tail swinging away from where the nose should go, longer each time
	_stuck_for = 0.0
	_gone = 0.0
	_tries += 1
	var nose := Vector2(-Basis(car.orientation).z.x, -Basis(car.orientation).z.z)
	var i: int = _on(at, 0.8)
	var turn: float = nose.angle_to(_line.points[i] - p)
	_back_way = -signf(turn) if absf(turn) > 0.15 else 0.0
	if _tries % 3 == 0:
		_back_way *= -1.0
	_backing = 0.45 + 0.2 * mini(_tries, 4)
	return false


## Looks for cars in the way: goes round slower ones where there is room, and otherwise follows. Returns the top speed for now.
func _watch_others(car: VehicleState, others: Array) -> float:
	var most: float = INF
	var wish: float = 0.0
	var v: float = car.speed_mps
	waiting = false
	for other in others:
		var ahead: float = _line.ahead_of(at, other[2])
		if ahead < -CAR_LENGTH or ahead > SEE_AHEAD:
			continue
		var them: VehicleState = other[1]
		var closing: float = v - them.velocity.dot(Vector3(_way(other[2]).x, 0.0, _way(other[2]).y))
		var apart: float = side - other[3]
		if ahead < CAR_LENGTH and absf(ahead) < CAR_LENGTH and absf(apart) > 0.1: # Side by side: keep to this side
			wish = _clear_of(other[3], signf(apart))
			if absf(wish - other[3]) < PASS_WIDTH * 0.8 and ahead > 0.0: # No room after all: drop back
				most = minf(most, v - 0.6)
			continue
		if ahead <= 0.0:
			continue
		if ahead > 0.9 + closing * 0.9 or (closing < 0.05 and ahead > 1.1 and plan[at] < them.speed_mps + 0.3):
			continue
		# The side with more room, or the one the car is on already
		var left: float = _clear_of(other[3], -1.0)
		var right: float = _clear_of(other[3], 1.0)
		var by_left: float = other[3] - left - absf(side - left) * 0.3
		var by_right: float = right - other[3] - absf(side - right) * 0.3
		wish = right if by_right > by_left else left
		if absf(wish - other[3]) < PASS_WIDTH * 0.8 or absf(apart) < PASS_WIDTH * 0.7 * clampf(1.0 - (ahead - CAR_LENGTH) / maxf(closing, 0.3), 0.0, 1.0):
			waiting = true
			most = minf(most, maxf(them.speed_mps + (ahead - CAR_LENGTH - 0.15) * 2.0, 0.0))
	_offset = move_toward(_offset, wish, 0.02 + 0.1 * _until_look_step())
	return most


func _until_look_step() -> float:
	return 0.017 + LOOK_AWAY * _rough


## Where to be to clear a car that is at "them" right of the line, as far as the track lets one go over the next metre and a half.
func _clear_of(them: float, way: float) -> float:
	var low: float = -INF
	var high: float = INF
	for k in range(0, 13, 4):
		var i: int = (at + k) % plan.size()
		low = maxf(low, -_line.room_left[i])
		high = minf(high, _line.room_right[i])
	return clampf(them + way * PASS_WIDTH, low, maxf(high, low))


func _way(i: int) -> Vector2:
	return _line.rights[i].orthogonal()


func _on(from: int, distance: float) -> int:
	var i: int = from
	while distance > 0.0:
		distance -= _line.gaps[i]
		i = (i + 1) % plan.size()
	return i


func _back(from: int, distance: float) -> int:
	return posmod(from - int(distance / _line.gaps[from]), plan.size())


## Full-throttle acceleration (m/s^2) at a speed, before the tires are considered.
func _power(v: float) -> float:
	var r: float = _cfg.get_tire_radius_m(_cfg.drivetrain == "FWD")
	var rev: float = v / r * _cfg.get_fdr() / (float(_cfg.motor_data["no_load_rpm"]) * TAU / 60.0)
	var torque: float = minf(float(_cfg.motor_data["stall_torque_nm"]) * (1.0 - rev), float(_cfg.motor_data["max_torque_nm"]) * _cfg.esc_punch)
	return maxf(torque, 0.0) * _cfg.get_fdr() * Drivetrain.DRIVE_EFFICIENCY / r / _cfg.mass_kg


## The speed at each point that uses the car's grip in the bends, and what is left of it for speeding up and slowing down.
func _plan_speeds() -> void:
	const G := RCPhysicsSolver.GRAVITY
	_grip = get_corner_g(_cfg) * (1.0 if _dirt else 0.9)
	_press = 0.5 * RCPhysicsSolver.AIR_DENSITY * float(_cfg.get_aero()[1]) / (_cfg.mass_kg * G)
	var driven: float = {"AWD": 1.0, "FWD": _cfg.front_weight_bias, "RWD": 1.0 - _cfg.front_weight_bias}[_cfg.drivetrain]
	var n: int = _line.points.size()
	plan.resize(n)
	for i in range(n):
		var need: float = absf(_line.bends[i]) / (_grip * G) # Grip is enough while v^2 * need < 1 + v^2 * press
		plan[i] = minf(sqrt(1.0 / maxf(need - _press, 0.0005)), 30.0)
	for _pass in range(2):
		for i in range(n):
			var v: float = plan[i]
			var hold: float = _grip * G * (1.0 + _press * v * v)
			var spare: float = sqrt(maxf(0.0, 1.0 - pow(v * v * _line.bends[i] / hold, 2.0)))
			var gain: float = minf(_power(v), hold * 0.85 * driven * maxf(spare, 0.15))
			plan[(i + 1) % n] = minf(plan[(i + 1) % n], sqrt(v * v + 2.0 * gain * _line.gaps[i]))
		for i in range(n - 1, -1, -1):
			var w: float = plan[(i + 1) % n]
			var hold: float = _grip * G * (1.0 + _press * w * w)
			var spare: float = sqrt(maxf(0.0, 1.0 - pow(w * w * _line.bends[(i + 1) % n] / hold, 2.0)))
			plan[i] = minf(plan[i], sqrt(w * w + 2.0 * minf(hold * 0.85 * driven * maxf(spare, 0.15), _brake_power) * _line.gaps[i]))


## The most sideways grip (g) the car has without downforce: whichever end lets go first, with the weight on the outside wheels,
## and no more than it takes to lift the inside ones.
static func get_corner_g(cfg: ChassisConfig) -> float:
	var out: float = INF
	for is_front in [true, false]:
		var tire := TireModel.new()
		tire.configure(cfg.front_tire_data if is_front else cfg.rear_tire_data, cfg.surface_data, cfg.get_tire_radius_m(is_front), is_front, cfg.front_glue,
			cfg.get_sauce_grip(), cfg.sauce_front_width if is_front else cfg.sauce_rear_width, (cfg.front_insert if is_front else cfg.rear_insert) if cfg.has_inserts(is_front) else 1.0)
		var load: float = 0.5 * cfg.mass_kg * RCPhysicsSolver.GRAVITY * (cfg.front_weight_bias if is_front else 1.0 - cfg.front_weight_bias)
		var most: float = 0.0
		for deg in range(3, 26 if not cfg.surface_data.has("loose") else 16):
			var total: float = 0.0
			for outside in [true, false]: # Turning right: the left wheel is outside, and the force is to the right
				tire.compute_forces(load * (1.6 if outside else 0.4), 3.0, -3.0 * tan(deg_to_rad(deg)), 3.0 / cfg.get_tire_radius_m(is_front), -1.5, 1.0, outside)
				total += absf(tire.fy)
			most = maxf(most, total / (2.0 * load))
		out = minf(out, most)
	return minf(out, cfg.get_track_width_m() * 0.5 / cfg.get_cg_height_m())
