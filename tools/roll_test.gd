extends SceneTree
## Which mistakes roll a car, on flat, open carpet. Every move is made at several speeds and steering angles.
##   godot --headless --path . -s tools/roll_test.gd -- class=vintage_mini chassis=m05 sauces=0.5,0.75,1
## Options: width=1 (front sauce width; the car's own if left out)  glue=0  front_tire=<id>  set=<ChassisConfig property>:<value>,...
##          stick=1 (only the second line)  show=1 (every move that rolled)
## Moves: "hold" = turn in and keep the steering and throttle there, "flick" = hard left, then right,
##        "power" = turn in off the throttle, then floor it 0.4 s later, "ease" = as hold, but the steering is halved as
##        soon as the mark in the lap panel would come on.
## The second line is a pad or radio thrown hard: full throttle, the stick moved in STICK_TIME through the game's usual expo for a pad (or expo=0.5),
##        "stick" = turn in and stay there, "throw" = one way, then the other. Rolls of 6 speeds, at each stick position.
## Each count is moves that rolled out of moves made. "lift" counts the ones that got onto two wheels.

const STEP := 1.0 / 60.0
const SPEEDS: Array[float] = [4.0, 5.5, 7.0, 8.5]
const STEERS: Array[float] = [0.3, 0.45, 0.6, 0.8, 1.0]
const MARK_DELAY := 0.06
const STICK_SPEEDS: Array[float] = [4.0, 5.0, 6.0, 7.0, 8.0, 9.0]
const STICKS: Array[float] = [0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1.0]
const STICK_TIME := 0.1
var _expo: float = 0.4 # RadioInput's starting value for a gamepad


func _initialize() -> void:
	var o := {"class": "vintage_mini", "chassis": "m05", "sauces": "0.5,0.75,1", "set": ""}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(o["class"])
	cfg.apply_chassis_preset(o["chassis"])
	cfg._enforce_class()
	if o.has("width"): cfg.sauce_front_width = float(o["width"])
	if o.has("front_tire"): cfg.apply_front_tire_preset(o["front_tire"])
	if o.has("glue"): cfg.front_sidewall_glue = o["glue"] != "0"
	for change in o["set"].split(",", false):
		cfg.set(change.get_slice(":", 0), float(change.get_slice(":", 1)))
	if o.has("expo"): _expo = float(o["expo"])
	for sauce in o["sauces"].split_floats(","):
		cfg.tire_sauce = sauce
		var out: Array[String] = []
		var rolled_moves: Array[String] = []
		var warned: Array[float] = []
		for move in (["hold", "flick", "power", "ease", "late"] if not o.has("stick") else []):
			var made: int = 0
			var rolled: int = 0
			var lifted: int = 0
			for v in SPEEDS:
				for steer in STEERS:
					for throttle in ([0.0, 0.3, 0.6, 1.0] if move != "power" else [1.0]):
						var r: Vector2 = _drive(cfg, move, v, steer, throttle)
						made += 1
						rolled += int(r.x >= 0.0)
						lifted += int(r.y >= 0.0)
						if r.x >= 0.0:
							rolled_moves.append("%s %.1f m/s %d%% steering %d%% throttle at %.2f s" % [move, v, steer * 100.0, throttle * 100.0, r.x])
							if move != "ease" and move != "late":
								warned.append(r.x - r.y if r.y >= 0.0 else 0.0)
			out.append("%s %d/%d lift %d" % [move, rolled, made, lifted])
		warned.sort()
		print("ROLL %s w%.2f sauce %3d%% %s| %s | mark to roll %s" % [o["chassis"], cfg.sauce_front_width, sauce * 100.0, o["set"] + " ", "  ".join(out),
			"%.2f s least, %.2f s typical" % [warned[0], warned[warned.size() / 2]] if not warned.is_empty() else "-"])
		var line: String = "STICK %s w%.2f sauce %3d%% %s| stick 40..100%%" % [o["chassis"], cfg.sauce_front_width, sauce * 100.0, o["set"] + " "]
		for move in ["stick", "throw"]:
			line += " | %s" % move
			for stick in STICKS:
				var count: int = 0
				for v in STICK_SPEEDS:
					var r: Vector2 = _drive(cfg, move, v, stick, 1.0)
					count += int(r.x >= 0.0)
					if r.x >= 0.0:
						rolled_moves.append("%s %.1f m/s %d%% stick at %.2f s" % [move, v, stick * 100.0, r.x])
				line += " %d" % count
		print(line)
		if o.has("show"):
			print("  " + "\n  ".join(rolled_moves))
	quit()


## x = when it rolled, y = when the mark came on, in seconds from the first steering. -1 = never.
func _drive(cfg: ChassisConfig, move: String, v: float, steer: float, throttle: float) -> Vector2:
	var car := VehicleState.new()
	car.reset(Vector3.ZERO, 0.0, cfg.get_cg_height_m())
	car.velocity = Vector3(0.0, 0.0, -v)
	for i in range(4):
		car.wheel_omega[i] = v / cfg.get_tire_radius_m(i < 2)
	var solver := RCPhysicsSolver.new()
	var tipping: float = 0.0
	var mark: float = -1.0
	var at: float = 0.0
	for k in range(int(2.4 / STEP)):
		var t: float = k * STEP - 0.2
		var wheel: float = steer if t >= 0.0 else 0.0
		var gas: float = throttle if t >= 0.0 else 0.4
		if move == "stick" or move == "throw":
			var way: float = -1.0 if move == "throw" and t < 0.3 else 1.0
			at = move_toward(at, steer * way if t >= 0.0 else 0.0, STEP / STICK_TIME)
			wheel = RadioInput._apply_expo(at, _expo)
		elif move == "flick" and t < 0.3:
			wheel = -wheel
		elif move == "power":
			gas = throttle if t >= 0.4 else 0.0
		elif (move == "ease" or move == "late") and mark >= 0.0 and t > mark + (0.15 if move == "ease" else 0.3): # A driver's reaction
			wheel *= 0.5
		solver.step(car, cfg, null, wheel, gas, 0.0, STEP)
		if car.is_flipped:
			return Vector2(t, mark)
		tipping = tipping + STEP if car.is_tipping else 0.0
		if tipping >= MARK_DELAY and mark < 0.0:
			mark = t
	return Vector2(-1.0, mark)
