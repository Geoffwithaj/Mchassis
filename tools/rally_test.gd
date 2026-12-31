extends SceneTree
## Checks a dirt circuit: laps at rising pace, driving out of the grass from a standstill, and the cost of a step.
##   godot --headless --path . -s tools/rally_test.gd -- track=rally_club class=touring_stock chassis=tt02sr
## Options: motor=bl_17_5t (the class's first if left out)  flights=0 to skip the jumps taken flat out
##   grip=1.0 (loose_grip for all four tires; the tires' own if left out)  laps=0, grass=0, crests=0 or cost=0 to skip a part  show=1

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
	if o.has("motor"):
		_cfg.apply_motor_preset(o["motor"])
	_cfg._enforce_class()
	o["chassis"] += "/" + str(_cfg.motor_data["short"])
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
				print("LAP %s %s corner %.1f g: %.2f s, top %.1f km/h, max slide %.0f deg, a wheel light %.0f%%, all four off %.0f%%, in the grass %.0f%%, crests: %s" % [o["track"], o["chassis"],
					pace * 0.1, best, r["top"], r["slide"], r["air"], r["all_air"], r["wide"], r["crests"]])
	if o.get("flights", "1") != "0":
		_flights(o)
	if o.get("grass", "1") != "0":
		_grass(o)
	if o.get("crests", "1") != "0":
		_crests(o)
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
	var hop_now: float = 0.0
	var seen := {} # By crest: speed over the top and longest hop on the timed lap
	var lap_length: float = 0.0
	for i in range(n):
		lap_length += _pts[i].distance_to(_pts[(i + 1) % n])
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
		hop_now = hop_now + _car.speed_mps * STEP if up == 4 else 0.0
		if laps.size() == 1:
			for c in _track.crests:
				var gap: float = at * lap_length / n - c[0]
				if absf(gap) < 0.3 and not seen.has(c[0]):
					seen[c[0]] = [_car.speed_mps, 0.0, 0.0]
				if gap > -1.5 and gap < 3.5 and seen.has(c[0]):
					seen[c[0]][1] = max(seen[c[0]][1], hop_now)
					seen[c[0]][2] = max(seen[c[0]][2], _clearance(solver) * 100.0)
		_wide += STEP if p.distance_to(_pts[at]) > _track.lane_half_width else 0.0
		var event: Dictionary = timer.update(_car.position, _track, STEP)
		if event["lap_completed"]:
			laps.append(event["lap_time"])
			if laps.size() == 2:
				return {"lap": laps[1], "top": top, "slide": slid, "air": _air / time * 100.0, "all_air": _all_air / time * 100.0, "wide": _wide / time * 100.0, "crests": " ".join(seen.values().map(func(v): return "%.1f m/s hop %.2f m %.0f cm up," % v))}
	return {"lap": INF, "why": "too slow"}


## Daylight under the lowest wheel (m), with the suspension hanging at full droop.
func _clearance(solver: RCPhysicsSolver) -> float:
	var least := INF
	for w in range(4):
		var hub: Vector3 = _car.position + Basis(_car.orientation) * solver._corner_local[w]
		least = min(least, hub.y - _track.get_ground_height(hub.x, hub.z) - solver._cg_h - solver._droop[w >> 1])
	return max(least, 0.0)


## Leaves the corner before each jump at several speeds, holds full throttle, and says where the car comes down.
func _flights(o: Dictionary) -> void:
	var n: int = _pts.size()
	for c in _track.crests:
		if c.size() < 5:
			continue
		var lip: int = 0
		var s: float = 0.0
		while s < c[0]:
			s += _pts[lip].distance_to(_pts[(lip + 1) % n])
			lip += 1
		var from: int = lip
		while _bend[from - 1] < 0.05 and lip - from < 100: # Back to where the bend ends
			from -= 1
		var run: float = 0.0
		for i in range(from, lip):
			run += _pts[i].distance_to(_pts[(i + 1) % n])
		run -= s - c[0]
		var ahead: Vector2 = (_pts[lip % n] - _pts[lip - 1]).normalized()
		for speed in [0.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0]:
			_track.place_car(_car, _pts[from].x, _pts[from].y, atan2(-ahead.x, -ahead.y), _cfg.get_cg_height_m())
			_car.velocity = -Basis(_car.orientation).z * speed
			for w in range(4):
				_car.wheel_omega[w] = speed / _cfg.get_tire_radius_m(w < 2)
			var solver := RCPhysicsSolver.new()
			var past: float = -run
			var at_lip: float = 0.0
			var left: float = -1.0
			var best := [0.0, 0.0, 0.0] # Longest flight, where its first wheel comes down, how fast it meets the ground
			var pitch: float = 0.0
			var down: float = 0.0
			for _i in range(600):
				solver.step(_car, _cfg, _track, 0.0, 1.0, 0.0, STEP)
				var now: float = (Vector2(_car.position.x, _car.position.z) - _pts[from]).dot(ahead) - run
				if past < 0.0 and now >= 0.0:
					at_lip = _car.speed_mps
				past = now
				if past > 9.0 or _car.is_flipped or _car.wall_contact:
					break
				var up: int = _car.wheel_grounded.count(false)
				if up == 4:
					left = past if left < -0.5 else left
					_track.get_ground_height(_car.position.x, _car.position.z)
					down = -_car.velocity.dot(_track.ground_normal)
					pitch = max(pitch, rad_to_deg(-asin(clamp(-Basis(_car.orientation).z.y, -1.0, 1.0))))
				elif left > -0.5:
					if past - left > best[0]:
						best = [past - left, past, down]
					left = -1.0
			print("FLIGHT %s %s jump at %.0f m, run-up %.1f m, corner exit %.0f m/s: %.1f m/s at the lip, flies %.2f m, down %.2f m past the lip (%.0f%% of the way down the landing), meets it at %.1f m/s, nose down %.0f deg%s" % [o["track"], o["chassis"], c[0], run, speed,
				at_lip, best[0], best[1], (best[1] - c[3]) / c[4] * 100.0, best[2], pitch, " FLIPPED" if _car.is_flipped else ""])


## Takes each crest at several speeds, straight and crooked, both ways round, and says how the car flies and lands.
func _crests(o: Dictionary) -> void:
	var n: int = _pts.size()
	var at: Array[float] = [0.0]
	for i in range(n):
		at.append(at[i] + _pts[i].distance_to(_pts[(i + 1) % n]))
	for c in range(_track.crests.size()):
		var top: float = _track.crests[c][0]
		for way in [1, -1]:
			for speed in [2.0, 4.0, 5.0, 6.0, 7.0, 7.5]:
				for crooked in [0.0, 12.0, -12.0]:
					var i: int = 0
					while at[i] < fposmod(top - way * 4.0, at[n]):
						i += 1
					var ahead: Vector2 = (_pts[(i + way + n) % n] - _pts[i % n]).normalized().rotated(deg_to_rad(crooked))
					var p: Vector2 = _pts[i % n] - ahead * (0.8 if crooked != 0.0 else 0.0)
					_track.place_car(_car, p.x, p.y, atan2(-ahead.x, -ahead.y), _cfg.get_cg_height_m())
					_car.velocity = -Basis(_car.orientation).z * speed
					for w in range(4):
						_car.wheel_omega[w] = speed / _cfg.get_tire_radius_m(w < 2)
					var solver := RCPhysicsSolver.new()
					var air: float = 0.0
					var hop: float = 0.0
					var hop_now: float = 0.0
					var light: float = 0.0
					var high: float = 0.0
					var pitch: float = 0.0
					var turned: float = 0.0
					var bottomed: float = 0.0
					var time: float = 0.0
					while time < 9.5 / speed and not _car.is_flipped and not _car.wall_contact:
						time += STEP
						solver.step(_car, _cfg, _track, 0.0, clamp((speed - _car.speed_mps) * 1.5 + speed / 9.0, 0.0, 1.0), 0.0, STEP)
						var up: int = _car.wheel_grounded.count(false)
						light += STEP if up > 0 else 0.0
						air += STEP if up == 4 else 0.0
						hop_now = hop_now + _car.speed_mps * STEP if up == 4 else 0.0
						hop = max(hop, hop_now)
						high = max(high, _clearance(solver))
						var b := Basis(_car.orientation)
						pitch = max(pitch, rad_to_deg(asin(clamp(-b.z.y, -1.0, 1.0)) * -1.0))
						turned = max(turned, absf(rad_to_deg(angle_difference(atan2(b.z.x, b.z.z), atan2(-ahead.x, -ahead.y)))))
						bottomed += STEP if _car.chassis_bottomed else 0.0
					print("CREST %d %s %s %.1f m/s crooked %+.0f: air %.2f s, longest hop %.2f m, clear of the ground %.0f mm, a wheel light %.2f s, nose down %.0f deg, turned %.0f deg, bottomed %.2f s%s" % [c + 1, o["chassis"], "forwards" if way > 0 else "other way",
						speed, crooked, air, hop, high * 1000.0, light, pitch, turned, bottomed, " FLIPPED" if _car.is_flipped else (" HIT THE EDGE" if _car.wall_contact else "")])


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
			if _track.has_walls_on_dirt: # Only where a car can get to
				_track.get_ground_height(p.x, p.y)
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
