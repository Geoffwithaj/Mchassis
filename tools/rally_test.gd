extends SceneTree
## Checks a dirt circuit: laps at rising pace, driving out of the grass from a standstill, and the cost of a step.
##   godot --headless --path . -s tools/rally_test.gd -- track=rally_club class=touring_stock chassis=tt02sr
## Options: grip=1.0 (loose_grip for all four tires; the tires' own if left out)  laps=0, grass=0 or cost=0 to skip a part  show=1

const STEP := 0.01

var _track: TrackData
var _cfg := ChassisConfig.new()
var _car := VehicleState.new()
var _pts: PackedVector2Array
var _bend: Array[float] = []
var _air: float = 0.0    # Seconds with at least one wheel off the ground
var _all_air: float = 0.0
var _wide: float = 0.0   # Seconds with the car's centre in the grass


func _initialize() -> void:
	var o := {"track": "rally_club", "class": "touring_stock", "chassis": "tt02sr"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_cfg.load_catalogs()
	_cfg.apply_class(o["class"])
	_cfg.apply_chassis_preset(o["chassis"])
	_cfg._enforce_class()
	var began: int = Time.get_ticks_msec()
	_track = TrackData.create_preset(o["track"])
	print("BUILD %s in %d ms" % [o["track"], Time.get_ticks_msec() - began])
	_cfg.apply_surface_preset(_track.default_surface_id)
	if o.has("grip"):
		_cfg.front_tire_data = _cfg.front_tire_data.duplicate()
		_cfg.rear_tire_data = _cfg.rear_tire_data.duplicate()
		_cfg.front_tire_data["loose_grip"] = float(o["grip"])
		_cfg.rear_tire_data["loose_grip"] = float(o["grip"])
	_pts = _track.centre_line
	var n: int = _pts.size()
	for i in range(n):
		var a: Vector2 = _pts[i] - _pts[i - 3]
		var b: Vector2 = _pts[(i + 3) % n] - _pts[i]
		_bend.append(absf(a.angle_to(b)) / b.length())

	if o.get("laps", "1") != "0":
		var best := INF
		for pace in range(4, 15):
			var r: Dictionary = _drive(pace * 0.1)
			if o.has("show"):
				print("  corner %.1f g %s" % [pace * 0.1, r])
			if r["lap"] < best:
				best = r["lap"]
				print("LAP %s %s corner %.1f g: %.2f s, top %.1f km/h, max slide %.0f deg, a wheel light %.0f%%, all four off %.0f%%, in the grass %.0f%%" % [o["track"], o["chassis"],
					pace * 0.1, best, r["top"], r["slide"], r["air"], r["all_air"], r["wide"]])
	if o.get("grass", "1") != "0":
		_grass(o)
	if o.get("cost", "1") != "0":
		_cost(o)
	quit()


func _drive(corner: float) -> Dictionary:
	var n: int = _pts.size()
	var v: Array[float] = []
	for i in range(n):
		v.append(min(sqrt(corner * 9.81 / max(_bend[i], 0.001)), 14.0))
	for _pass in range(2):
		for i in range(n - 1, -1, -1):
			v[i] = min(v[i], sqrt(pow(v[(i + 1) % n], 2.0) + 2.0 * corner * 5.0 * _pts[i].distance_to(_pts[(i + 1) % n])))
	_track.place_car(_car, _track.spawn_pos.x, _track.spawn_pos.z, _track.spawn_yaw_rad, _cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var timer := LapTimer.new()
	timer.reset(_car.position)
	var at: int = 0
	var laps: Array[float] = []
	var top: float = 0.0
	var slid: float = 0.0
	var time: float = 0.0
	_air = 0.0
	_all_air = 0.0
	_wide = 0.0
	while time < 110.0:
		time += STEP
		var p := Vector2(_car.position.x, _car.position.z)
		for _j in range(8):
			if p.distance_squared_to(_pts[(at + 1) % n]) < p.distance_squared_to(_pts[at]):
				at = (at + 1) % n
		var aim: int = (at + int((0.8 + 0.16 * _car.speed_mps) / 0.5) + 1) % n
		var turn: Basis = Basis(_car.orientation).inverse()
		var to: Vector3 = turn * Vector3(_pts[aim].x - p.x, 0.0, _pts[aim].y - p.y)
		var bend: float = 2.0 * to.x / max(to.length_squared(), 0.01)
		var local_v: Vector3 = turn * _car.velocity
		var slide: float = atan2(local_v.x, max(-local_v.z, 1.0))
		var steer: float = clamp((atan(bend * _cfg.wheelbase_mm * 0.001) + slide * 0.6 + 0.05 * (bend * _car.speed_mps + _car.angular_velocity.y)) / deg_to_rad(_cfg.max_steer_deg) * 1.2, -1.0, 1.0)
		var want: float = v[(at + 2 + int(_car.speed_mps * 0.1 / 0.5)) % n] - _car.speed_mps
		var ease_off: float = clamp(1.0 - 2.0 * (absf(slide) - 0.35), 0.2, 1.0)
		solver.step(_car, _cfg, _track, steer, clamp(want * 0.7 + 0.15, 0.0, 1.0) * ease_off, clamp(-want * 0.35 - 0.15, 0.0, 0.6) * ease_off, STEP)
		if _car.is_flipped:
			return {"lap": INF, "why": "rolled", "at": p}
		if _car.wall_contact:
			return {"lap": INF, "why": "hit the edge", "at": p}
		if p.distance_to(_pts[at]) > 4.5:
			return {"lap": INF, "why": "lost the track", "at": p}
		top = max(top, _car.speed_kmh)
		slid = max(slid, absf(rad_to_deg(slide)))
		var up: int = 0
		for g in _car.wheel_grounded:
			up += 0 if g else 1
		_air += STEP if up > 0 else 0.0
		_all_air += STEP if up == 4 else 0.0
		_wide += STEP if p.distance_to(_pts[at]) > _track.lane_half_width else 0.0
		var event: Dictionary = timer.update(_car.position, _track, STEP)
		if event["lap_completed"]:
			laps.append(event["lap_time"])
			if laps.size() == 2:
				return {"lap": laps[1], "top": top, "slide": slid, "air": _air / time * 100.0, "all_air": _all_air / time * 100.0, "wide": _wide / time * 100.0}
	return {"lap": INF, "why": "too slow"}


## Parks the car all over the map, pointing every way, and drives off. It must move and must not roll.
func _grass(o: Dictionary) -> void:
	var tries: int = 0
	var stuck: Array[String] = []
	var rolled: int = 0
	var backed: int = 0
	var slowest: float = INF
	var z: float = -_track.half_depth + 0.35
	while z < _track.half_depth - 0.3:
		var x: float = -_track.half_width + 0.35
		while x < _track.half_width - 0.3:
			var p := Vector2(x, z)
			x += 1.45
			if _track.get_edge_distance(p) < 0.3:
				continue
			tries += 1
			var solver := RCPhysicsSolver.new()
			_track.place_car(_car, p.x, p.y, tries * 2.4, _cfg.get_cg_height_m())
			for _i in range(200):
				solver.step(_car, _cfg, _track, 0.0, 0.5, 0.0, STEP)
			if _car.is_flipped:
				rolled += 1
				continue
			var gone: float = p.distance_to(Vector2(_car.position.x, _car.position.z))
			if not _car.wall_contact and gone > 0.5:
				slowest = min(slowest, _car.speed_mps)
				continue
			backed += 1
			var from: Vector3 = _car.position # Against the edge: back out
			for _i in range(150):
				solver.step(_car, _cfg, _track, 0.6, -1.0, 0.0, STEP)
			for _i in range(150):
				solver.step(_car, _cfg, _track, -0.6, 0.5, 0.0, STEP)
			if _car.position.distance_to(from) < 0.4:
				stuck.append("(%.1f, %.1f)" % [p.x, p.y])
		z += 1.45
	print("GRASS %s %s: %d starts, %d stuck, %d rolled, %d backed off the edge, slowest after 2 s at half throttle %.1f m/s %s" % [o["track"], o["chassis"], tries, stuck.size(), rolled, backed, slowest, " ".join(stuck.slice(0, 6))])


func _cost(o: Dictionary) -> void:
	for id in ["carcar_a", o["track"]]:
		var track: TrackData = TrackData.create_preset(id)
		_cfg.apply_surface_preset(track.default_surface_id)
		track.place_car(_car, track.spawn_pos.x, track.spawn_pos.z, track.spawn_yaw_rad, _cfg.get_cg_height_m())
		var solver := RCPhysicsSolver.new()
		var best: int = 1 << 40
		for _b in range(30):
			var t0: int = Time.get_ticks_usec()
			for _i in range(20):
				solver.step(_car, _cfg, track, 0.25, 0.2, 0.0, 1.0 / 60.0)
			best = min(best, Time.get_ticks_usec() - t0)
		print("COST %s %s: %.0f us per 60 fps frame" % [id, o["chassis"], best / 20.0])
