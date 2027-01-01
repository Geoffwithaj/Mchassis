extends SceneTree
## Finds how fast each car can lap the CARCAR layout: plans speeds from the car's own power, brakes and grip,
## then keeps asking for more until it hits a pipe or rolls. Prints the quickest clean pace found.
##   godot --headless --path . -s tools/pace_test.gd -- class=touring_stock chassis=x4
## Options: pinion=<teeth>  sauce=0.5  body, motor, front_tire, rear_tire=<id>  show=1 (every attempt)
##          grip=1.1 (what if the tires had 10% more grip?)  tuck=0.5 (half the sidewall roll-over effect)  diff=<cSt>
##          width=0.5 (share of the front tires sauced, from the inside edge; the car's own default if left out)
##          set=<ChassisConfig property>:<value>,...  front=1.1 (10% more grip at the front only, on top of grip=)
## Every car follows the same line with the same driver, so compare cars with each other, not with real seconds.
## The line is for carcar_a at 84 x 36 ft (see lap_test.gd). Takes about half a minute a car.

const STEP := 0.01
const RUN_TIME := 48.0
const LAPS_NEEDED := 2 # Flying laps in a row, after the first one

var _pts: Array[Vector2] = []
var _gap: Array[float] = []
var _bend: Array[float] = []
var _track: TrackData


func _initialize() -> void:
	var o := {"class": "modern_mini", "chassis": "m07", "sauce": "0.5"}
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
	if o.has("width"): cfg.sauce_front_width = float(o["width"])
	for change in o.get("set", "").split(",", false):
		cfg.set(change.get_slice(":", 0), float(change.get_slice(":", 1)))
	if o.has("diff"): cfg.diff_oil_cst = float(o["diff"])
	if o.has("grip") or o.has("tuck") or o.has("front"):
		cfg.front_tire_data = cfg.front_tire_data.duplicate()
		cfg.rear_tire_data = cfg.rear_tire_data.duplicate()
		for tire in [cfg.front_tire_data, cfg.rear_tire_data]:
			tire["grip_multiplier"] = float(tire["grip_multiplier"]) * float(o.get("grip", 1.0))
			tire["sidewall_bite_factor"] = float(tire["sidewall_bite_factor"]) * float(o.get("tuck", 1.0))
		cfg.front_tire_data["grip_multiplier"] = float(cfg.front_tire_data["grip_multiplier"]) * float(o.get("front", 1.0))
	_track = TrackData.create_preset("carcar_a")
	_load_line()

	var best := {"lap": INF}
	for push in [0.7, 0.9]: # Share of the grip used for speeding up and slowing down
		var misses: int = 0
		var corner: float = 1.1
		while corner < 3.5 and misses < 3: # Cornering, in g
			best = _try(cfg, corner, push, best, o.has("show"))
			misses = misses + 1 if _missed else 0
			corner += 0.1
	for nudge in [-0.05, 0.05]:
		if best["lap"] < INF:
			best = _try(cfg, best["corner"] + nudge, best["push"], best, o.has("show"))
	print("%s %s %dT sauce=%s | lap=%.2f corner=%.2f push=%.2f max_kmh=%.1f avg_kmh=%.1f max_g=%.2f" % [o["class"], o["chassis"], cfg.pinion_teeth, o["sauce"],
		best["lap"], best.get("corner", 0.0), best.get("push", 0.0), best.get("max_kmh", 0.0), best.get("avg_kmh", 0.0), best.get("max_g", 0.0)])
	quit()


var _missed: bool = false


func _try(cfg: ChassisConfig, corner: float, push: float, best: Dictionary, show: bool) -> Dictionary:
	var r: Dictionary = _drive(cfg, corner, push)
	if show:
		print("  corner=%.2f push=%.2f %s" % [corner, push, r])
	_missed = r["lap"] == INF
	if r["lap"] >= best["lap"]:
		return best
	r["corner"] = corner
	r["push"] = push
	return r


func _load_line() -> void:
	var file := FileAccess.open("%s/carcar_a_line_24t.csv" % get_script().resource_path.get_base_dir(), FileAccess.READ)
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() >= 3:
			_pts.append(Vector2(float(row[0]), float(row[1])))
	var n: int = _pts.size()
	for i in range(n):
		_gap.append(_pts[i].distance_to(_pts[(i + 1) % n]))
		var a: Vector2 = _pts[(i - 2 + n) % n]
		var b: Vector2 = _pts[i]
		var c: Vector2 = _pts[(i + 2) % n]
		_bend.append(2.0 * abs((b - a).cross(c - b)) / (a.distance_to(b) * b.distance_to(c) * a.distance_to(c)))


## Full-throttle acceleration (m/s^2) at a speed, before the tires are considered.
func _power(cfg: ChassisConfig, v: float) -> float:
	var r: float = cfg.get_tire_radius_m(cfg.drivetrain == "FWD")
	var rev: float = v / r * cfg.get_fdr() / (float(cfg.motor_data["no_load_rpm"]) * TAU / 60.0)
	var torque: float = min(float(cfg.motor_data["stall_torque_nm"]) * (1.0 - rev), float(cfg.motor_data["max_torque_nm"]) * cfg.esc_punch)
	return max(torque, 0.0) * cfg.get_fdr() * Drivetrain.DRIVE_EFFICIENCY / r / cfg.mass_kg


func _plan(cfg: ChassisConfig, corner: float, push: float) -> Array[float]:
	var driven: float = {"AWD": 1.0, "FWD": cfg.front_weight_bias, "RWD": 1.0 - cfg.front_weight_bias}[cfg.drivetrain]
	var along: float = corner * push * driven * RCPhysicsSolver.GRAVITY
	var n: int = _pts.size()
	var v: Array[float] = []
	for i in range(n):
		v.append(min(sqrt(corner * RCPhysicsSolver.GRAVITY / max(_bend[i], 0.001)), 25.0))
	for _pass in range(2):
		for i in range(n):
			var spare: float = sqrt(max(0.0, 1.0 - pow(v[i] * v[i] * _bend[i] / (corner * RCPhysicsSolver.GRAVITY), 2.0)))
			var gain: float = min(_power(cfg, v[i]), along * max(spare, 0.15))
			v[(i + 1) % n] = min(v[(i + 1) % n], sqrt(v[i] * v[i] + 2.0 * gain * _gap[i]))
		for i in range(n - 1, -1, -1):
			var w: float = v[(i + 1) % n]
			var spare: float = sqrt(max(0.0, 1.0 - pow(w * w * _bend[(i + 1) % n] / (corner * RCPhysicsSolver.GRAVITY), 2.0)))
			v[i] = min(v[i], sqrt(w * w + 2.0 * along * max(spare, 0.15) * _gap[i]))
	return v


func _drive(cfg: ChassisConfig, corner: float, push: float) -> Dictionary:
	var plan: Array[float] = _plan(cfg, corner, push)
	var n: int = _pts.size()
	var at: int = 0
	for i in range(n):
		if _pts[i].distance_to(Vector2(-5.0, -4.1)) < _pts[at].distance_to(Vector2(-5.0, -4.1)):
			at = i
	var ahead: Vector2 = _pts[(at + 1) % n] - _pts[at]
	var car := VehicleState.new()
	car.reset(Vector3(_pts[at].x, 0.0, _pts[at].y), atan2(-ahead.x, -ahead.y), cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var timer := LapTimer.new()
	timer.reset(car.position)
	var brake_power: float = float(cfg.motor_data["brake_torque_nm"]) * cfg.esc_brake_strength * cfg.get_fdr() * Drivetrain.DRIVE_EFFICIENCY / cfg.get_tire_radius_m(cfg.drivetrain == "FWD") / cfg.mass_kg
	var laps: Array[float] = []
	var top: float = 0.0
	var top_g: float = 0.0
	for _k in range(int(RUN_TIME / STEP)):
		var p := Vector2(car.position.x, car.position.z)
		for _j in range(8):
			if p.distance_squared_to(_pts[(at + 1) % n]) < p.distance_squared_to(_pts[at]):
				at = (at + 1) % n
		var aim: int = at
		var gone: float = 0.0
		while gone < 0.35 + 0.09 * car.speed_mps:
			gone += _gap[aim]
			aim = (aim + 1) % n
		var turn: Basis = Basis(car.orientation).inverse()
		var to: Vector3 = turn * Vector3(_pts[aim].x - p.x, 0.0, _pts[aim].y - p.y)
		var bend: float = 2.0 * to.x / max(to.length_squared(), 0.01)
		var steer: float = clamp((atan(bend * cfg.wheelbase_mm * 0.001) + 0.05 * (bend * car.speed_mps + car.angular_velocity.y)) / deg_to_rad(cfg.get_steer_lock_deg()) * 1.3, -1.0, 1.0)

		# Follow the planned speed, easing off when the tail slides
		var soon: int = (at + 1 + int(car.speed_mps * 0.05 / _gap[at])) % n
		var next: int = (soon + 1) % n
		var want: float = (plan[next] * plan[next] - plan[soon] * plan[soon]) / (2.0 * _gap[soon]) + 8.0 * (plan[soon] - car.speed_mps)
		var local_v: Vector3 = turn * car.velocity
		var slide: float = abs(atan2(local_v.x + cfg.get_rear_axle_dist_m() * car.angular_velocity.y, max(-local_v.z, 1.0)))
		var ease_off: float = clamp(1.0 - 4.0 * (slide - 0.14), 0.0, 1.0)
		var throttle: float = clamp((want + 0.4) / max(_power(cfg, car.speed_mps), 0.5), 0.0, 1.0) * ease_off
		var brake: float = clamp((-want - 1.0) / brake_power, 0.0, 1.0) * ease_off
		solver.step(car, cfg, _track, steer, throttle, brake, STEP)
		if car.wall_contact or car.is_flipped:
			return {"lap": INF, "why": "rolled" if car.is_flipped else "hit a pipe", "at": p.snapped(Vector2.ONE * 0.1)}
		top = max(top, car.speed_kmh)
		top_g = max(top_g, abs(car.lateral_g))
		var event = timer.update(car.position, _track, STEP)
		if event.lap_completed:
			laps.append(event.lap_time)
			if laps.size() > LAPS_NEEDED:
				var mean: float = 0.0
				for i in range(1, laps.size()):
					mean += laps[i] / LAPS_NEEDED
				var length: float = 0.0
				for g in _gap:
					length += g
				return {"lap": mean, "max_kmh": top, "avg_kmh": length / mean * 3.6, "max_g": top_g}
	return {"lap": INF, "why": "too slow"}
