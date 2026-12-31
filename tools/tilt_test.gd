extends SceneTree
## Tilt test: the car stands sideways on a board, held from sliding, and the board is raised until the car tips.
##   godot --headless --path . -s tools/tilt_test.gd -- vintage_mini:m05 vintage_mini:m06 modern_mini:m07 modern_mini:m08
## Options: glue=0  sauce=0.5  set=<ChassisConfig property>:<value>,...
## "rigid" is the angle for a car with no give at all, turning about the middle of its outside tires. "lifts" is when both
## upper wheels leave the board and "tips" when the car goes over. The g figure is the matching steady cornering force.

const STEP := 0.002
const DEG_PER_SECOND := 2.5


func _initialize() -> void:
	var o := {"set": "", "sauce": "0.5", "glue": "1"}
	var cars: Array[String] = []
	for arg in OS.get_cmdline_user_args():
		if "=" in arg:
			o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
		else:
			cars.append(arg)
	for id in cars:
		var cfg := ChassisConfig.new()
		cfg.load_catalogs()
		cfg.apply_class(id.get_slice(":", 0))
		cfg.apply_chassis_preset(id.get_slice(":", 1))
		cfg._enforce_class()
		cfg.tire_sauce = float(o["sauce"])
		cfg.front_sidewall_glue = o["glue"] != "0"
		for change in o["set"].split(",", false):
			cfg.set(change.get_slice(":", 0), float(change.get_slice(":", 1)))
		# Held from sliding: far more grip than the tires really have, which changes nothing else
		cfg.surface_data = cfg.surface_data.duplicate()
		cfg.surface_data["mu_base"] = 8.0
		cfg.surface_data["bump_amplitude_mm"] = 0.0
		_tilt(id, cfg)
	quit()


func _tilt(id: String, cfg: ChassisConfig) -> void:
	var car := VehicleState.new()
	car.reset(Vector3.ZERO, 0.0, cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var angle: float = 0.0
	var lifts: float = -1.0
	while angle < 85.0 and not car.is_flipped:
		angle += DEG_PER_SECOND * STEP
		# Seen from the board, gravity swings round to the car's left
		var g: float = RCPhysicsSolver.GRAVITY
		car.velocity += Vector3(-sin(deg_to_rad(angle)), 1.0 - cos(deg_to_rad(angle)), 0.0) * g * STEP
		solver.step(car, cfg, null, 0.0, 0.0, 0.0, STEP)
		if lifts < 0.0 and car.wheel_load_n[1] + car.wheel_load_n[3] < 0.01:
			lifts = angle
	var rigid: float = rad_to_deg(atan(cfg.get_track_width_m() * 0.5 / cfg.get_cg_height_m()))
	print("TILT %s | rigid %.1f, lifts %.1f, tips %.1f degrees (%.2f g) | centre of gravity %.1f mm, %.1f with tires and ride height" % [id.get_slice(":", 1), rigid, lifts, angle, tan(deg_to_rad(angle)), cfg.cg_height_mm, cfg.get_cg_height_m() * 1000.0])
