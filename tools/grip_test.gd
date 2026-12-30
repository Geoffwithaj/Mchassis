extends SceneTree
## Finds how hard a car can corner: holds a speed on flat, open carpet while the steering slowly winds on,
## and prints the most sideways g it held for half a second, and what happened at the limit.
##   godot --headless --path . -s tools/grip_test.gd -- class=touring_stock chassis=x4
## Options: speed=5 (m/s)  sauce=0.5  pinion=<teeth>  motor=<id>
## What-ifs, which change nothing in the data files: grip=1.3 (30% more tire grip)  cg=19 (centre of gravity, mm)
##          tuck=0.5 (half the sidewall tuck-under that tips the car)  spool=0 (10,000 cSt front diff instead of a spool)
## Ends as: rolls, lifts (both inside wheels off the ground), spins (tail out over 30 degrees) or pushes.

const STEP := 0.01
const WIND_ON := 8.0


static func apply_what_ifs(cfg: ChassisConfig, o: Dictionary) -> void:
	if o.has("cg"): cfg.cg_height_mm = float(o["cg"])
	if o.get("spool", "1") == "0":
		cfg.front_diff_spool = false
		cfg.front_diff_oil_cst = 10000.0
	cfg.front_tire_data = cfg.front_tire_data.duplicate()
	cfg.rear_tire_data = cfg.rear_tire_data.duplicate()
	for tire in [cfg.front_tire_data, cfg.rear_tire_data]:
		tire["grip_multiplier"] = float(tire["grip_multiplier"]) * float(o.get("grip", "1"))
		tire["sidewall_bite_factor"] = float(tire.get("sidewall_bite_factor", 1.0)) * float(o.get("tuck", "1"))


func _initialize() -> void:
	var o := {"class": "touring_stock", "chassis": "x4", "speed": "5", "sauce": "0.5"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(o["class"])
	if not o["chassis"] in cfg.get_class_rules()["chassis"]:
		print("%s is not legal in %s" % [o["chassis"], o["class"]])
		quit(1)
		return
	cfg.apply_chassis_preset(o["chassis"])
	if o.has("motor"): cfg.apply_motor_preset(o["motor"])
	if o.has("pinion"): cfg.pinion_teeth = int(o["pinion"])
	cfg._enforce_class()
	cfg.tire_sauce = float(o["sauce"])
	apply_what_ifs(cfg, o)

	var speed: float = float(o["speed"])
	var car := VehicleState.new()
	car.reset(Vector3.ZERO, 0.0, cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var recent: Array[float] = []
	var held: float = 0.0
	var held_steer: float = 0.0
	var lifted: float = 0.0
	var slide: float = 0.0
	var ends: String = "pushes"
	for i in range(int((3.0 + WIND_ON) / STEP)):
		var t: float = i * STEP
		var steer: float = clamp((t - 2.0) / WIND_ON, 0.0, 1.0)
		solver.step(car, cfg, null, steer, clamp((speed - car.speed_mps) * 1.5 + 0.1, 0.0, 1.0), 0.0, STEP)
		if car.is_flipped:
			ends = "rolls"
			break
		if t < 2.0:
			continue
		var v: Vector3 = Basis(car.orientation).inverse() * car.velocity
		slide = rad_to_deg(abs(atan2(v.x, -v.z)))
		if slide > 30.0:
			ends = "spins"
			break
		var inside: float = min(car.wheel_load_n[0] + car.wheel_load_n[2], car.wheel_load_n[1] + car.wheel_load_n[3])
		lifted += STEP if inside < 0.01 else 0.0
		recent.append(abs(car.lateral_g))
		if recent.size() > int(0.5 / STEP):
			recent.pop_front()
			var mean: float = 0.0
			for g in recent:
				mean += g / recent.size()
			if mean > held and car.speed_mps > speed * 0.93:
				held = mean
				held_steer = steer
	if ends == "pushes" and lifted > 0.1:
		ends = "lifts"
	print("%s %s %dT speed=%s sauce=%s grip=%s cg=%.1f tuck=%s | held=%.2f g at %.0f%% steering, %s, inside wheels up %.1f s" % [o["class"], o["chassis"], cfg.pinion_teeth, o["speed"], o["sauce"],
		o.get("grip", "1"), cfg.cg_height_mm, o.get("tuck", "1"), held, held_steer * 100.0, ends, lifted])
	quit()
