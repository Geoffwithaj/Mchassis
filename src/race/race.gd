class_name Race
extends RefCounted

## A race by the clock: grid, countdown, positions and results. As at a club, when the time is up every car finishes the lap
## it is on. Most laps wins, then the shortest time.

enum Stage { COUNTDOWN, RUNNING, OVER }

const COUNTDOWN := 4.0          # s
const ROW := 0.6                # Between cars on the grid (m)
const ASIDE := 0.17             # Left and right of the line (m)
const LAST_LAPS := 2.5          # Waits this many of the leader's average laps for the rest to finish, at most
const CLEARLY := 0.12            # A place changes hands once the car behind is this far in front (m), so it doesn't flicker side by side
const NAMES := {"rally_red": "Red", "tamiya_blue": "Blue", "fluoro_yellow": "Yellow", "champ_white": "White", "racing_green": "Green", "tangerine": "Orange", "purple": "Purple"}

var field := RaceField.new()
var player: RaceCar
var stage: Stage = Stage.COUNTDOWN
var clock: float = -COUNTDOWN   # Since the start (s)
var length: float               # s
## One for each car, as on the grid: car, name, done, laps, best lap, time (at the end of its last lap) and distance (m, for the
## order). They stand still once the car has finished, though it drives on.
var entries: Array[Dictionary] = []
var order: Array[Dictionary] = [] # The same, from first to last

var _line: RaceLine
var _start_at: int              # Point of the line at the finish line


## "grid" has one entrant for each car, from the front: name, cfg, skill and number (see RaceCar). One of them is the player,
## with RaceCar.NO_DRIVER as the skill.
func _init(track: TrackData, grid: Array, minutes: float, seed: int = 0) -> void:
	length = minutes * 60.0
	_line = RaceLine.for_track(track.track_id)
	var gate: Dictionary = track.timing_gates[0]
	_start_at = _line.find((gate["a"] + gate["b"]) * 0.5, 0, true)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	for k in range(grid.size()):
		var e: Dictionary = grid[k]
		var car := RaceCar.new(track, e["cfg"], e["skill"], e["number"])
		if e["skill"] == RaceCar.NO_DRIVER:
			player = car
		else: # The countdown tells them when, as it does the player
			car.reaction = rng.randf_range(0.02, 0.09) + 0.07 * (1.0 - e["skill"])
		field.cars.append(car)
		entries.append({"car": car, "name": e["name"], "done": false, "laps": 0, "best": 0.0, "time": 0.0, "distance": 0.0})
		car.place(ROW * k, ASIDE if k % 2 == 0 else -ASIDE)
		_measure(entries[k])
	order = entries.duplicate()


## The grid of a single race. setup is the player's car. low and high are the skills of the slowest and the best of the others.
## The best start in front, and the player last.
static func make_grid(setup: ChassisConfig, count: int, low: float, high: float, seed: int = 0) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var grid: Array = []
	var colors: Array = pick_colors(setup, NAMES.keys())
	for k in range(count - 1):
		var skill: float = lerpf(high, low, float(k) / maxi(count - 2, 1) if count > 2 else 0.5)
		var cfg: ChassisConfig = make_rival(setup, k, colors[k % colors.size()], rng)
		grid.append({"name": NAMES[cfg.body_color_id], "cfg": cfg, "skill": skill, "number": rng.randi() % 10000})
	grid.append({"name": "You", "cfg": setup, "skill": RaceCar.NO_DRIVER, "number": 0})
	return grid


## The nth other car in a race against "setup": one of its class, going round the chassis there are, as it comes from the kit.
static func make_rival(setup: ChassisConfig, nth: int, color: String, rng: RandomNumberGenerator) -> ChassisConfig:
	var cars: Array = setup.get_class_rules()["chassis"]
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(setup.class_id)
	cfg.apply_chassis_preset(cars[(cars.find(setup.chassis_id) + nth + 1) % cars.size()])
	cfg.apply_surface_preset(setup.surface_id)
	var bodies: Array = cfg.get_legal_bodies()
	if not bodies.is_empty() and not cfg.is_formula:
		bodies = bodies.filter(func(b): return absf(BodySpecs.get_fit_mm(b) - cfg.wheelbase_mm) < 1.0) # The wheelbase changes how a car drives
		if not bodies.is_empty():
			cfg.apply_body(bodies[rng.randi() % bodies.size()])
	cfg.body_color_id = color
	cfg.body_trim_color = ""
	return cfg


## Moves everything on. The player's controls go into player.steer, drive and brake first.
func step(dt: float) -> void:
	dt = minf(dt, RCPhysicsSolver.MAX_FRAME_DT)
	clock += dt
	if stage == Stage.COUNTDOWN:
		if clock < 0.0:
			return
		stage = Stage.RUNNING
		dt = clock
	field.step(dt)
	if stage == Stage.OVER:
		return
	for e in entries:
		if e["done"]:
			continue
		if e["car"].lap["lap_completed"]:
			e["time"] = clock
			e["laps"] = e["car"].laps.size()
			e["best"] = e["car"].laps.min()
			if clock >= length:
				e["done"] = true
		_measure(e)
	_sort()
	if clock >= length and (entries.all(func(e): return e["done"]) or clock > length + LAST_LAPS * _get_usual_lap()):
		stage = Stage.OVER


func get_entry(car: RaceCar) -> Dictionary:
	return entries[field.cars.find(car)]


func get_place(car: RaceCar) -> int:
	return order.find(get_entry(car)) + 1


## How far behind the leader, in time at the leader's usual pace or in laps. Empty until there is a pace to go by.
func describe_gap(e: Dictionary) -> String:
	var gap: float = order[0]["distance"] - e["distance"]
	if order[0]["laps"] == 0:
		return ""
	if gap >= _line.length:
		var laps: int = int(gap / _line.length)
		return "+%d lap%s" % [laps, "" if laps == 1 else "s"]
	return "+%.1f" % maxf(gap / _line.length * _get_usual_lap(), 0.0)


func _sort() -> void:
	for i in range(1, order.size()):
		for k in range(i, 0, -1):
			if not _is_past(order[k], order[k - 1]):
				break
			var ahead: Dictionary = order[k - 1]
			order[k - 1] = order[k]
			order[k] = ahead


func _is_past(a: Dictionary, b: Dictionary) -> bool:
	if a["done"] and b["done"] and a["laps"] == b["laps"]:
		return a["time"] < b["time"]
	return a["distance"] > b["distance"] + (0.0 if a["done"] or b["done"] else CLEARLY)


## For the results: most laps, then the shortest time. Of those on the same lap, whoever finished it in time comes first.
static func is_better(a: Dictionary, b: Dictionary) -> bool:
	if a["laps"] != b["laps"]:
		return a["laps"] > b["laps"]
	if a["done"] != b["done"]:
		return a["done"]
	return a["time"] < b["time"]


func get_time_left() -> float:
	return clampf(length - maxf(clock, 0.0), 0.0, length)


func _get_usual_lap() -> float:
	return order[0]["time"] / order[0]["laps"] if order[0]["laps"] > 0 else 60.0


## How far a car has come: whole laps by its lap clock, and the rest by where it is. Near the finish line the two can be
## a moment apart, and a car on the grid hasn't started its first lap yet.
func _measure(e: Dictionary) -> void:
	var car: RaceCar = e["car"]
	var timer: LapTimer = car.timer
	if e["done"]: # Level with everyone else on the same lap, so that the time decides
		e["distance"] = e["laps"] * _line.length
		return
	var on: float = fposmod(_line.along[car.at] - _line.along[_start_at], _line.length)
	if not timer.timer_active:
		e["distance"] = (on if on < _line.length * 0.5 else on - _line.length) - 0.01
		return
	if timer._next_sector_idx == 1 and on > _line.length * 0.75:
		on -= _line.length
	elif timer._next_sector_idx > 1 and on < _line.length * 0.1:
		on += _line.length
	e["distance"] = e["laps"] * _line.length + on


## The paints for the others: all but the two most like the player's.
static func pick_colors(setup: ChassisConfig, from: Array) -> Array:
	var mine: Color = BodyBuilder.get_paint(setup.body_color_id, setup.body_trim_color)["main"]
	var near: Array = from.duplicate()
	near.sort_custom(func(a, b): return _apart(mine, a) < _apart(mine, b))
	return from.filter(func(c): return not c in near.slice(0, 2))


static func _apart(mine: Color, paint: String) -> float:
	var other: Color = BodyBuilder.get_paint(paint)["main"]
	return Vector3(mine.r - other.r, mine.g - other.g, mine.b - other.b).length()
