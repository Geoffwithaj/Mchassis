extends SceneTree
## Puts numbers on how a car feels, on flat, open carpet, so cars can be compared with what owners say about them.
##   godot --headless --path . -s tools/character_test.gd -- class=touring_stock cars=x4,a800r
##   ... -- class=touring_stock cars=x4 set=swaybar_front:0.5,roll_center_rear_mm:4
## Options: sauce=0.5  speed=5  set=<ChassisConfig property>:<value>,... (what-if for this run only)  window=0 (skip the last two columns)
##
## held g      most cornering held, steering wound on slowly
## push        front minus rear tire slip angle at 85% of that, in degrees. More = more push
## turn-in     time from flicking the steering to 90% of the final turning rate
## loose in    how far the tail swings out on turn-in beyond where it settles, in degrees
## lift-off    how much tighter the car's line gets in the 0.5 s after shutting the throttle. Below zero = it runs wide
## power       the same for opening the throttle to 60%, so below zero = pushes wide on exit
## S-bend      share of its steady turning rate the car reaches in a quick left-right (2.5 a second), and how late it is
## roll        body roll at 85% of held g
## window      average change in held g and in lift-off rotation when one setting moves one step:
##             1 mm ride height, one spring, 0.5 mm droop or 100 cSt shock oil. Less = less fussy

const STEP := 0.004
const SETTLE := 2.0

var _speed: float = 5.0


func _initialize() -> void:
	var o := {"class": "touring_stock", "cars": "", "sauce": "0.5", "speed": "5", "set": "", "window": "1"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_speed = float(o["speed"])
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(o["class"])
	print("%-8s %6s %5s %8s %9s %9s %6s %12s %5s %14s" % ["car", "held g", "push", "turn-in", "loose in", "lift-off", "power", "S-bend", "roll", "window"])
	for id in (Array(o["cars"].split(",")) if o["cars"] != "" else cfg.get_class_rules()["chassis"]):
		cfg.apply_chassis_preset(id)
		cfg.tire_sauce = float(o["sauce"])
		for change in o["set"].split(",", false):
			var key: String = change.get_slice(":", 0)
			cfg.set(key, change.get_slice(":", 1) if cfg.get(key) is String else float(change.get_slice(":", 1)))
		var m: Dictionary = _measure(cfg)
		var window: String = ""
		if o["window"] == "1":
			var w: Vector2 = _window(cfg, m)
			window = "%4.1f%% %5.1f%%" % [w.x, w.y]
		print("%-8s %6.2f %5.1f %5.0f ms %9.1f %8.1f%% %5.1f%% %4.0f%% %4.0f ms %5.2f %14s" % [id, m["held"], m["push"], m["turn_in"], m["loose_in"], m["lift_off"], m["power"], m["bend"], m["bend_lag"], m["roll"], window])
	quit()


## Drives the car with steer.call(t), holding speed until `act` seconds, then with a fixed throttle if one is given.
## Returns one sample per step from SETTLE on, or fewer if it spins or rolls.
func _drive(cfg: ChassisConfig, steer: Callable, seconds: float, act: float = INF, throttle: float = 0.0) -> Array[Dictionary]:
	var car := VehicleState.new()
	car.reset(Vector3.ZERO, 0.0, cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var out: Array[Dictionary] = []
	var heading: float = 0.0
	var gone: float = 0.0
	for i in range(int(seconds / STEP)):
		var t: float = i * STEP
		var hold: float = clamp((_speed - car.speed_mps) * 1.5 + 0.1, 0.0, 1.0)
		solver.step(car, cfg, null, steer.call(t), throttle if t >= act else hold, 0.0, STEP)
		heading -= rad_to_deg(car.angular_velocity.y) * STEP
		gone += car.speed_mps * STEP
		if t < SETTLE:
			continue
		var v: Vector3 = Basis(car.orientation).inverse() * car.velocity
		var slip: Array[float] = car.wheel_slip_angle
		out.append({"g": abs(car.lateral_g), "yaw": -car.angular_velocity.y, "heading": heading, "gone": gone, "roll": abs(car.roll_deg), "speed": car.speed_mps,
			"slide": rad_to_deg(-atan2(v.x, -v.z)),
			"push": rad_to_deg((abs(slip[0]) + abs(slip[1]) - abs(slip[2]) - abs(slip[3])) * 0.5)})
		if car.is_flipped or abs(out[-1]["slide"]) > 30.0:
			break
	return out


func _mean(samples: Array[Dictionary], key: String, last: int) -> float:
	var sum: float = 0.0
	for s in samples.slice(-last):
		sum += s[key]
	return sum / min(last, samples.size())


## Most g held for half a second, and the steering that gives 85% of it.
func _limit(cfg: ChassisConfig) -> Vector2:
	var wind := func(t: float) -> float: return clamp((t - SETTLE) / 8.0, 0.0, 1.0)
	var samples: Array[Dictionary] = _drive(cfg, wind, SETTLE + 9.0)
	var best: float = 0.0
	for i in range(125, samples.size()):
		if samples[i]["speed"] > _speed * 0.93:
			best = max(best, _mean(samples.slice(i - 125, i), "g", 125))
	for i in range(62, samples.size()):
		if _mean(samples.slice(i - 62, i), "g", 62) >= best * 0.85:
			return Vector2(best, wind.call(SETTLE + (i - 31) * STEP))
	return Vector2(best, 1.0)


## Percent change in how sharply the car turns per metre, 0.5 s after a change of throttle.
func _lift_off(cfg: ChassisConfig, steer: float, throttle: float = 0.0) -> float:
	var corner := func(t: float) -> float: return steer * clamp((t - 1.0) / 1.0, 0.0, 1.0)
	var samples: Array[Dictionary] = _drive(cfg, corner, 4.5, 4.0, throttle)
	var at: int = int((4.0 - SETTLE) / STEP)
	if samples.size() <= at + 1:
		return NAN
	var turned := func(from: int, to: int) -> float: return (samples[to]["heading"] - samples[from]["heading"]) / (samples[to]["gone"] - samples[from]["gone"])
	return 100.0 * (turned.call(at, samples.size() - 1) / turned.call(at - 50, at) - 1.0)


func _measure(cfg: ChassisConfig) -> Dictionary:
	var limit: Vector2 = _limit(cfg)
	var steer: float = limit.y
	var flick: Array[Dictionary] = _drive(cfg, func(t: float) -> float: return steer if t >= SETTLE else 0.0, SETTLE + 2.0)
	var yaw: float = _mean(flick, "yaw", 125)
	var settled: float = _mean(flick, "slide", 125)
	var turn_in: float = 0.0
	var swing: float = 0.0
	for i in range(flick.size()):
		if turn_in == 0.0 and flick[i]["yaw"] >= yaw * 0.9:
			turn_in = i * STEP * 1000.0
		swing = max(swing, flick[i]["slide"] - settled)
	var weave: Array[Dictionary] = _drive(cfg, func(t: float) -> float: return steer * sin(TAU * 2.5 * (t - SETTLE)) if t >= SETTLE else 0.0, SETTLE + 4.0)
	# Size and delay of the 2.5 Hz part of the turning rate, over the last five whole swings
	var a: float = 0.0
	var b: float = 0.0
	for i in range(500, min(1000, weave.size())):
		a += weave[i]["yaw"] * sin(TAU * 2.5 * i * STEP) / 250.0
		b += weave[i]["yaw"] * cos(TAU * 2.5 * i * STEP) / 250.0
	return {"held": limit.x, "steer": steer, "push": _mean(flick, "push", 125), "roll": _mean(flick, "roll", 125), "turn_in": turn_in, "loose_in": swing,
		"lift_off": _lift_off(cfg, steer), "power": _lift_off(cfg, steer, 0.6), "bend": 100.0 * sqrt(a * a + b * b) / yaw, "bend_lag": atan2(-b, a) / (TAU * 2.5) * 1000.0}


func _window(cfg: ChassisConfig, base: Dictionary) -> Vector2:
	var total := Vector2.ZERO
	var runs: int = 0
	for change in [["ride_height_front_mm", 1.0], ["ride_height_rear_mm", 1.0], ["droop_front_mm", 0.5], ["droop_rear_mm", 0.5], ["shock_oil_front_cst", 100.0], ["shock_oil_rear_cst", 100.0], ["front_spring", 1], ["rear_spring", 1]]:
		for way in [-1, 1]:
			var was = cfg.get(change[0])
			if was is String:
				var springs: Array = cfg.get_spring_options("front" if change[0] == "front_spring" else "rear").map(func(s): return s[0])
				var at: int = springs.find(was) + way
				if at < 0 or at >= springs.size():
					continue
				cfg.set(change[0], springs[at])
			else:
				cfg.set(change[0], was + change[1] * way)
			total += Vector2(abs(_limit(cfg).x / base["held"] - 1.0) * 100.0, abs(_lift_off(cfg, base["steer"]) - base["lift_off"]))
			runs += 1
			cfg.set(change[0], was)
	return total / runs
