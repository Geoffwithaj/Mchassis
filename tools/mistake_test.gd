extends SceneTree
## How often one mistake rolls a car on a CARCAR lap. The scripted driver of lap_test.gd laps, and at 32 moments makes a mistake
## of up to 1.2 s: turns in and holds, flicks left-right, or floors it mid-corner, each with five amounts of steering. 480 in all.
##   godot --headless --path . -s tools/mistake_test.gd -- class=vintage_mini chassis=m05 speed=1.0 sauce=0.5
## Takes lap_test.gd's options. speed=1.0 is a normal pace; always say which pace a result is for. In 2.4, at 1.0: M-05 5, M-06 12, M-07 and M-08 0.

const LinePlanner := preload("res://tools/line_planner.gd")
const STEP := 0.005


func _initialize() -> void:
	var o := {"class": "modern_mini", "chassis": "m07", "speed": "1.0", "sauce": "0.5"}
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
	if o.has("body"): cfg.apply_body(o["body"])
	if o.has("motor"): cfg.apply_motor_preset(o["motor"])
	if o.has("front_tire"): cfg.apply_front_tire_preset(o["front_tire"])
	if o.has("rear_tire"): cfg.apply_rear_tire_preset(o["rear_tire"])
	if o.has("pinion"): cfg.pinion_teeth = int(o["pinion"])
	cfg._enforce_class()
	cfg.tire_sauce = float(o["sauce"])
	for change in o.get("set", "").split(",", false):
		cfg.set(change.get_slice(":", 0), float(change.get_slice(":", 1)))

	var track_id: String = o.get("track", "carcar_a")
	var track: TrackData = TrackData.create_preset(track_id)
	var pts: Array[Vector2] = []
	var plan: Array[float] = []
	if track_id == "carcar_a":
		_load_line(o.get("line", "24t" if cfg.pinion_teeth > 20 else "20t"), pts, plan)
	else:
		pts = LinePlanner.smooth_line(track)
		plan = LinePlanner.plan_speeds(pts, float(o.get("grip", "1.2")), 0.35, 9.0)
	for i in range(plan.size()):
		plan[i] *= float(o["speed"])
	var n: int = pts.size()

	var start := Vector2(-5.0, -4.1) if track_id == "carcar_a" else Vector2(track.spawn_pos.x, track.spawn_pos.z)
	var at: int = 0
	for i in range(n):
		if pts[i].distance_to(start) < pts[at].distance_to(start):
			at = i
	var ahead: Vector2 = pts[(at + 1) % n] - pts[at]
	var car := VehicleState.new()
	car.reset(Vector3(pts[at].x, 0.0, pts[at].y), atan2(-ahead.x, -ahead.y), cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var timer := LapTimer.new()
	timer.reset(car.position)

	var at0: int = at
	var kinds := ["hold", "flick", "floor"]
	for kind in kinds:
		var res: Array[String] = []
		for amount in [0.3, 0.45, 0.6, 0.8, 1.0]:
			var rolled := 0; var lifts := 0; var made := 0; var hit := 0
			for q in range(32):
				var T0: float = 5.0 + q * 0.25
				var side := 0.0; var near := 0.0; var hitwall := false
				at = at0
				car = VehicleState.new()
				car.reset(Vector3(pts[at].x, 0.0, pts[at].y), atan2(-ahead.x, -ahead.y), cfg.get_cg_height_m())
				solver = RCPhysicsSolver.new()
				timer = LapTimer.new(); timer.reset(car.position)
				var laps: Array = []
				var walls: int = 0
				var tipped: int = 0
				var two_wheels: int = 0
				var max_g: float = 0.0
				var off_line: float = 0.0
				for _k in range(int(14.0 / STEP)):
					var p := Vector2(car.position.x, car.position.z)
					for _j in range(8):
						if p.distance_squared_to(pts[(at + 1) % n]) < p.distance_squared_to(pts[at]):
							at = (at + 1) % n
					off_line = max(off_line, p.distance_to(pts[at]))
					var aim: int = at # Pure pursuit: steer for a point further along the line
					var gone: float = 0.0
					while gone < 0.35 + 0.11 * car.speed_mps:
						gone += pts[aim].distance_to(pts[(aim + 1) % n])
						aim = (aim + 1) % n
					var to: Vector3 = Basis(car.orientation).inverse() * Vector3(pts[aim].x - p.x, 0.0, pts[aim].y - p.y)
					var bend: float = 2.0 * to.x / max(to.length_squared(), 0.01)
					var yaw_rate: float = -car.angular_velocity.y
					var steer: float = clamp((atan(bend * cfg.wheelbase_mm * 0.001) + 0.05 * (bend * car.speed_mps - yaw_rate)) / deg_to_rad(cfg.get_steer_lock_deg()) * 1.3, -1.0, 1.0)
					if o.has("yank"): # A driver who snatches at the wheel and holds more of it than the corner needs
						steer = clamp(steer * float(o["yank"]), -1.0, 1.0)
					var want: float = min(plan[(at + 1) % n], plan[(at + 2) % n])
					var short: float = want - car.speed_mps
					var tm: float = _k * STEP - T0
					var gas: float = clamp(short * 1.5 + 0.35 * want / 9.0, 0.0, 1.0)
					var brk: float = clamp(-short * 0.5 - 0.05, 0.0, 0.6)
					if tm >= 0.0:
						if side == 0.0: side = signf(steer); near = car.speed_mps
						if kind == "hold": steer = side * amount; gas = maxf(gas, 0.5); brk = 0.0
						elif kind == "flick": steer = side * amount * (-1.0 if tm < 0.25 else 1.0); gas = maxf(gas, 0.5); brk = 0.0
						elif kind == "floor": steer = steer * 1.3 if absf(steer) > 0.2 else side * amount; gas = 1.0; brk = 0.0
						if tm > 1.2 or car.is_flipped: break
						if car.wall_contact: hitwall = true; break
					solver.step(car, cfg, track, steer, gas, brk, STEP)
					walls += int(car.wall_contact)
					tipped += int(car.is_flipped)
					two_wheels += int(min(car.wheel_load_n[0] + car.wheel_load_n[2], car.wheel_load_n[1] + car.wheel_load_n[3]) < 0.01)
					max_g = max(max_g, abs(car.lateral_g))
					var event = timer.update(car.position, track, STEP)
					if event.lap_completed:
						laps.append(snapped(event.lap_time, 0.01))

				made += 1; rolled += int(car.is_flipped); hit += int(hitwall and not car.is_flipped)
			res.append("%d%%: %d" % [amount * 100, rolled])
		print("MISTAKES %s speed=%s sauce=%s %s rolled of 32: %s" % [o["chassis"], o["speed"], o["sauce"], kind, "  ".join(res)])
	quit()


func _load_line(which: String, pts: Array[Vector2], plan: Array[float]) -> void:
	var file := FileAccess.open("%s/carcar_a_line_%s.csv" % ["res://tools", which], FileAccess.READ)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			pts.append(Vector2(float(row[0]), float(row[1])))
			plan.append(float(row[2]))
