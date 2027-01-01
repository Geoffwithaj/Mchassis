class_name Meeting
extends RefCounted

## A club race day for twelve: three rounds of qualifying in two heats, then a B main and an A main, and the day's results.
## Everyone is ranked by their best round, most laps and then the shortest time. The top six go to the A main, without moving up.
##
## Only the player's own races are driven. The other one of each round is worked out lap by lap from how quick each car should
## be here, and how the computer drivers in the player's race did compared with that.

const ROUNDS := 3
const NOTHING := {"laps": 0, "time": 0.0, "best": 0.0, "done": false}
const IN_HEAT := 6
const HEAT_MINUTES := 3.0
const MAIN_MINUTES := 5.0
## The others, best first: name, skill. Made up. Two are close to each other at the top, then a group, and it thins out further down.
const DRIVERS: Array = [["Slick", 1.0], ["Camber", 0.92], ["Turbo", 0.25], ["Pinion", 0.15], ["Servo", 0.05], ["Droop", -0.15],
	["Sparks", -0.75], ["Diesel", -0.85], ["Lexan", -0.95], ["Biscuit", -1.1], ["Bumper", -1.4]]
const COLORS: Array[String] = ["rally_red", "tamiya_blue", "fluoro_yellow", "champ_white", "racing_green", "tangerine", "purple",
	"#22c6e0", "#ff6fb5", "#1d1f24", "#7ed321", "#7a4a21", "#9aa1ab"]
## Lap time of each skill as a share of the planned lap, and how much of it changes from lap to lap. Measured, see docs/threads/driver-ai.md.
const PACE: Array = [[-1.55, 1.84, 0.09], [-1.3, 1.72, 0.09], [-1.05, 1.53, 0.07], [-0.9, 1.44, 0.065], [-0.75, 1.32, 0.055], [-0.5, 1.26, 0.055],
	[-0.2, 1.20, 0.04], [0.0, 1.18, 0.035], [0.25, 1.13, 0.03], [0.9, 1.07, 0.02], [1.0, 1.06, 0.003]]

var track_id: String
var surface_id: String
var setup: Dictionary           # The player's car as last raced here
## Everyone: name, cfg, skill and number as on a Race's grid, heat (0 or 1), lap (what they should do here, in s), and results as
## {laps, time, best, done}: last, the last race's, and round, their best one of qualifying.
var drivers: Array[Dictionary] = []
var you: Dictionary             # The player, one of them
var rounds_done: int = 0        # Of qualifying
var mains: Array = []           # Once qualifying is over: who is in the A main and in the B main, from the front of the grid
var over: bool = false

var _rng := RandomNumberGenerator.new()


## cfg is the player's car, on the surface of the day.
func _init(track: TrackData, cfg: ChassisConfig, seed: int = 0) -> void:
	track_id = track.track_id
	surface_id = cfg.surface_id
	_rng.seed = seed
	var line: RaceLine = RaceLine.for_track(track_id)
	var colors: Array = Race.pick_colors(cfg, COLORS)
	_shuffle(colors)
	for k in range(DRIVERS.size()):
		var theirs: ChassisConfig = Race.make_rival(cfg, k, colors[k], _rng)
		_add(DRIVERS[k][0], theirs, DRIVERS[k][1])
		drivers[k]["lap"] = _plan_lap(line, theirs, DRIVERS[k][1])
	_add("You", cfg, RaceCar.NO_DRIVER)
	you = drivers[-1]
	drivers.insert(_rng.randi() % drivers.size(), drivers.pop_back()) # How quick the player is, nobody knows
	for k in range(0, drivers.size(), 2): # One of each pair to each heat, so that both have quick and slow drivers
		var first: int = _rng.randi() % 2
		drivers[k]["heat"] = first
		drivers[k + 1]["heat"] = 1 - first
	_shuffle(drivers)


func _add(name: String, cfg: ChassisConfig, skill: float) -> void:
	drivers.append({"name": name, "cfg": cfg, "skill": skill, "number": 0, "heat": 0, "lap": 0.0, "last": NOTHING, "round": NOTHING})


func is_qualifying() -> bool:
	return rounds_done < ROUNDS


## What the player does next, e.g. "Round 2, Heat 1" or "B Main".
func describe_next() -> String:
	return "Round %d, Heat %d" % [rounds_done + 1, you["heat"] + 1] if is_qualifying() else "%s Main" % get_main(you)


## "A" or "B", or nothing before qualifying is over.
func get_main(driver: Dictionary) -> String:
	return "" if mains.is_empty() else ("A" if driver in mains[0] else "B")


## Both races of the coming round, each from the front of the grid: as drawn at first, then by the ranking so far.
func get_grids() -> Array:
	if not is_qualifying():
		return mains
	return [0, 1].map(func(h): return get_ranking().filter(func(d): return d["heat"] == h))


## The player's next race.
func make_race(track: TrackData) -> Race:
	for d in drivers:
		d["number"] = _rng.randi() % 10000
	return Race.new(track, _find_grid(true), HEAT_MINUTES if is_qualifying() else MAIN_MINUTES, _rng.randi())


## Everyone so far: in the order of the day's results at the end, by qualifying before that, and as drawn before there is any.
func get_ranking() -> Array:
	if not mains.is_empty():
		return mains[0] + mains[1]
	return _rank(drivers, "round")


static func _rank(list: Array, by: String) -> Array:
	var ranked: Array = list.duplicate()
	ranked.sort_custom(func(a, b):
		if Race.is_better(a[by], b[by]):
			return true
		return not Race.is_better(b[by], a[by]) and list.find(a) < list.find(b)
	)
	return ranked


## Takes the results of the player's race and works out the other. The race may have been left early: whoever is still driving
## gets the rest worked out too, but the player, who has retired.
func finish(race: Race) -> void:
	var usual: Array[float] = [] # How the laps driven compare with what they should have been
	for e in race.entries:
		var d: Dictionary = _find(e["name"])
		if d != you:
			for t in e["car"].laps.slice(1, e["laps"]):
				usual.append(t / d["lap"])
	usual.sort()
	var ease: float = clampf(usual[usual.size() / 2], 0.9, 1.3) if usual.size() >= 5 else 1.0
	for e in race.entries:
		var d: Dictionary = _find(e["name"])
		d["last"] = {"laps": e["laps"], "time": e["time"], "best": e["best"], "done": e["done"]}
		if d != you and not e["done"] and race.stage != Race.Stage.OVER:
			_drive_on(d, race.length, ease)
	var others: Array = _find_grid(false)
	for k in range(others.size()):
		others[k]["last"] = NOTHING.duplicate()
		_drive_on(others[k], race.length, ease, 0.8 + 0.25 * k) # Getting away from the grid
	if is_qualifying():
		for d in drivers:
			if Race.is_better(d["last"], d["round"]):
				d["round"] = d["last"]
		rounds_done += 1
		if rounds_done == ROUNDS:
			var ranked: Array = get_ranking()
			mains = [ranked.slice(0, IN_HEAT), ranked.slice(IN_HEAT)]
	else:
		mains = mains.map(func(m): return _rank(m, "last"))
		over = true


## Adds laps to a driver's result until the time is up and the last one is done.
func _drive_on(d: Dictionary, length: float, ease: float, lost: float = 0.0) -> void:
	var r: Dictionary = d["last"]
	while not r["done"]:
		var t: float = d["lap"] * ease * (1.0 + _look_up(d["skill"], 2) * clampf(_rng.randfn(), -1.2, 3.0)) + lost
		lost = 0.0
		r["laps"] += 1
		r["time"] += t
		r["best"] = minf(r["best"], t) if r["best"] > 0.0 else t
		r["done"] = r["time"] >= length


func _find_grid(with_player: bool) -> Array:
	return get_grids().filter(func(g): return (you in g) == with_player)[0]


func _find(name: String) -> Dictionary:
	return drivers.filter(func(d): return d["name"] == name)[0]


static func _plan_lap(line: RaceLine, cfg: ChassisConfig, skill: float) -> float:
	var plan: PackedFloat32Array = ComputerDriver.new(line, cfg, 1.0).plan
	var lap: float = 0.0
	for i in range(plan.size()):
		lap += line.gaps[i] / plan[i]
	return lap * _look_up(skill, 1)


static func _look_up(skill: float, column: int) -> float:
	for k in range(1, PACE.size()):
		if skill <= PACE[k][0]:
			return lerpf(PACE[k - 1][column], PACE[k][column], clampf(inverse_lerp(PACE[k - 1][0], PACE[k][0], skill), 0.0, 1.0))
	return PACE[-1][column]


func _shuffle(list: Array) -> void:
	for i in range(list.size() - 1, 0, -1):
		var k: int = _rng.randi_range(0, i)
		var kept = list[i]
		list[i] = list[k]
		list[k] = kept
