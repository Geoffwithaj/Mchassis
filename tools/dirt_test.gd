extends SceneTree
## Checks a dirt lot: laps at rising pace, the jump, driving off from a standstill anywhere, and the cost of a step.
##   godot --headless --path . -s tools/dirt_test.gd -- track=dirt_lot_a chassis=xv02 motor=bl_17_5t
## Options: from=6 to=-3 (x of the staggered walls on layout A; ignore those figures on B)  show=1 for every pace  part=laps, jump, starts or cost for only that

const STEP := 0.01
const SPACING := 0.25

var _track: TrackData
var _cfg := ChassisConfig.new()
var _car := VehicleState.new()
var _line: Array[Vector2] = []
var _bend: Array[float] = []
var _from: float # Where the staggered walls begin and end, for timing them
var _to: float


func _initialize() -> void:
	var o := {"track": "dirt_lot_a", "chassis": "xv02", "motor": "bl_21_5t", "part": "", "from": "6.0", "to": "-3.0"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_cfg.load_catalogs()
	_cfg.apply_class("rally")
	_cfg.apply_chassis_preset(o["chassis"])
	_cfg.apply_motor_preset(o["motor"])
	_cfg._enforce_class()
	var began: int = Time.get_ticks_msec()
	_track = TrackData.create_preset(o["track"])
	var name: String = "%s/%s" % [o["chassis"], _cfg.motor_data["short"]]
	print("BUILD %d ms, %d walls" % [Time.get_ticks_msec() - began, _track.wall_segments.size()])
	_cfg.apply_surface_preset(_track.default_surface_id)
	_resample()
	_from = float(o["from"])
	_to = float(o["to"])
	if o["part"] in ["", "laps"]:
		var slow: Dictionary = {}
		var best: Dictionary = {"lap": INF}
		for pace in [0.15, 0.25, 0.35, 0.45, 0.55, 0.65, 0.75, 0.85, 0.95, 1.05]:
			for look in [0.30, 0.42, 0.55]:
				var r: Dictionary = _drive(pace, look)
				if o.has("show"):
					print("  %.2f g look %.2f %s" % [pace, look, r])
				if r["touches"] == 0 and r["lap"] < INF:
					if slow.is_empty():
						slow = r
					if r["lap"] < best["lap"]:
						best = r
						best["pace"] = pace
		print("LAPS %s careful %.1f s, best clean %.2f s at %.2f g, gain %.1f s, staggered walls %.1f to %.1f s (average %.1f to %.1f m/s, slowest point %.1f to %.1f), top %.0f km/h, max slide %.0f deg" % [name, slow.get("lap", INF), best["lap"], best.get("pace", 0.0),
			slow.get("lap", INF) - best["lap"], slow.get("walls", 0.0), best.get("walls", 0.0), (_from - _to) / slow.get("walls", INF), (_from - _to) / best.get("walls", INF), slow.get("least", 0.0), best.get("least", 0.0), best.get("top", 0.0), best.get("slide", 0.0)])
	if o["part"] in ["", "jump"]:
		_jump(name)
	if o["part"] in ["", "starts"]:
		_starts(name)
	if o["part"] in ["", "cost"]:
		_cost(name)
	quit()


func _resample() -> void:
	var raw: Array[Vector2] = _track.driving_line
	var left: float = 0.0
	for i in range(raw.size()):
		var a: Vector2 = raw[i]
		var b: Vector2 = raw[(i + 1) % raw.size()]
		var long: float = a.distance_to(b)
		while left < long:
			_line.append(a.lerp(b, left / long))
			left += SPACING
		left -= long
	var n: int = _line.size()
	for i in range(n):
		var u: Vector2 = _line[i] - _line[i - 3]
		var v: Vector2 = _line[(i + 3) % n] - _line[i]
		_bend.append(absf(u.angle_to(v)) / v.length())


func _drive(corner: float, look: float) -> Dictionary:
	var n: int = _line.size()
	var v: Array[float] = []
	for i in range(n):
		v.append(min(sqrt(corner * 9.81 / max(_bend[i], 0.001)), 3.2 + corner * 6.0))
	for _pass in range(2):
		for i in range(n - 1, -1, -1):
			v[i] = min(v[i], sqrt(pow(v[(i + 1) % n], 2.0) + 2.0 * corner * 4.0 * SPACING))
	_track.place_car(_car, _track.spawn_pos.x, _track.spawn_pos.z, _track.spawn_yaw_rad, _cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var timer := LapTimer.new()
	timer.reset(_car.position)
	var at: int = 0
	var out := {"lap": INF, "touches": 0, "slide": 0.0, "top": 0.0, "walls": 0.0, "least": INF, "where": []}
	var since: float = 1.0
	var time: float = 0.0
	while time < 100.0:
		time += STEP
		var p := Vector2(_car.position.x, _car.position.z)
		for _j in range(6):
			if p.distance_squared_to(_line[(at + 1) % n]) < p.distance_squared_to(_line[at]):
				at = (at + 1) % n
		var ahead: float = (look + 0.09 * _car.speed_mps) / SPACING
		var aim: Vector2 = _line[(at + int(ahead)) % n].lerp(_line[(at + int(ahead) + 1) % n], ahead - int(ahead))
		var turn: Basis = Basis(_car.orientation).inverse()
		var to: Vector3 = turn * Vector3(aim.x - p.x, 0.0, aim.y - p.y)
		var bend: float = 2.0 * to.x / max(to.length_squared(), 0.01)
		var local_v: Vector3 = turn * _car.velocity
		var slide: float = atan2(local_v.x, max(-local_v.z, 1.0))
		var steer: float = clamp((atan(bend * _cfg.wheelbase_mm * 0.001) + slide * 0.6 + 0.05 * (bend * _car.speed_mps + _car.angular_velocity.y)) / deg_to_rad(_cfg.get_steer_lock_deg()) * 1.2, -1.0, 1.0)
		var want: float = v[(at + 1 + int(_car.speed_mps * 0.1 / SPACING)) % n] - _car.speed_mps
		var ease_off: float = clamp(1.0 - 2.0 * (absf(slide) - 0.35), 0.2, 1.0)
		solver.step(_car, _cfg, _track, steer, clamp(want * 0.7 + 0.15, 0.0, 1.0) * ease_off, clamp(-want * 0.35 - 0.1, 0.0, 0.6) * ease_off, STEP)
		since += STEP
		if _car.wall_contact:
			if since > 0.3:
				out["touches"] += 1
				out["where"].append("%.1f,%.1f" % [p.x, p.y])
			since = 0.0
		if _car.is_flipped or p.distance_to(_line[at]) > 2.0:
			out["why"] = "rolled" if _car.is_flipped else "lost"
			return out
		out["top"] = max(out["top"], _car.speed_kmh)
		out["slide"] = max(out["slide"], absf(rad_to_deg(slide)))
		if timer.lap_count == 1 and p.y > 5.8 and p.x < _from and p.x > _to: # The staggered walls
			out["walls"] += STEP
			out["least"] = min(out["least"], _car.speed_mps)
		var event: Dictionary = timer.update(_car.position, _track, STEP)
		if event["lap_completed"] and timer.lap_count == 2:
			out["lap"] = event["lap_time"]
			return out
	return out


## Full throttle at the jump from a standstill or a rolling start at the hairpin before it.
func _jump(name: String) -> void:
	var crest: Array = _track.crests[0]
	var lip: int = int(crest[0] / SPACING)
	var lip_x: float = _line[lip].x
	for speed in [0.0, 2.0, 3.0, 4.0, 5.0]:
		_track.place_car(_car, lip_x + 2.3, _line[lip].y, PI * 0.5, _cfg.get_cg_height_m())
		_car.velocity = Vector3(-speed, 0.0, 0.0)
		for w in range(4):
			_car.wheel_omega[w] = speed / _cfg.get_tire_radius_m(w < 2)
		var solver := RCPhysicsSolver.new()
		var at_lip: float = 0.0
		var left: float = -1.0
		var best := [0.0, 0.0, 0.0]
		var pitch: float = 0.0
		var down: float = 0.0
		for _i in range(400):
			solver.step(_car, _cfg, _track, 0.0, 1.0, 0.0, STEP)
			var past: float = lip_x - _car.position.x
			if past < 0.0:
				at_lip = _car.speed_mps
			if past > 5.5 or _car.is_flipped:
				break
			if _car.wheel_grounded.count(false) == 4:
				left = past if left < 0.0 else left
				_track.get_ground_height(_car.position.x, _car.position.z)
				down = -_car.velocity.dot(_track.ground_normal)
				pitch = max(pitch, rad_to_deg(-asin(clamp(-Basis(_car.orientation).z.y, -1.0, 1.0))))
			elif left >= 0.0:
				if past - left > best[0]:
					best = [past - left, past, down]
				left = -1.0
		print("JUMP %s from %.0f m/s: %.1f m/s at the lip, flies %.2f m, down %.2f m past the lip (%.0f%% of the landing), %.1f m from the far wall, meets it at %.1f m/s, nose down %.0f deg%s" % [name, speed, at_lip, best[0], best[1],
			(best[1] - crest[3]) / crest[4] * 100.0, lip_x - best[1] + _track.half_width, best[2], pitch, " FLIPPED" if _car.is_flipped else ""])


## Parks the car all over the map, pointing every way, and drives off. It must move and must not roll.
func _starts(name: String) -> void:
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
			_track.get_ground_height(p.x, p.y) # Only where a car can get to
			if _track.ground_rough > 0.0 or _track.wall_segments.any(func(w): return p.distance_to(Geometry2D.get_closest_point_to_segment(p, w["a"], w["b"])) < 0.3):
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
			var from: Vector3 = _car.position # Against a wall: back out
			for _i in range(150):
				solver.step(_car, _cfg, _track, 0.6, -1.0, 0.0, STEP)
			for _i in range(150):
				solver.step(_car, _cfg, _track, -0.6, 0.5, 0.0, STEP)
			if _car.position.distance_to(from) < 0.4:
				stuck.append("(%.1f, %.1f)" % [p.x, p.y])
		z += 1.45
	print("STARTS %s: %d starts, %d stuck, %d rolled, %d backed off a wall, slowest after 2 s at half throttle %.1f m/s %s" % [name, tries, stuck.size(), rolled, backed, slowest, " ".join(stuck.slice(0, 6))])


func _cost(name: String) -> void:
	for id in ["carcar_a", _track.track_id]:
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
		print("COST %s %s: %.0f us per 60 fps frame" % [id, name, best / 20.0])
