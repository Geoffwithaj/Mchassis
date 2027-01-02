extends SceneTree
## Cars driven into each other on open carpet, and against a board. Prints what came of it and FAIL where it breaks a rule.
##   godot --headless --path . -s tools/contact_test.gd
## Options: class=modern_mini  chassis=m07  fps=60  (run other frame rates too: the results should be close)

var _o := {"class": "modern_mini", "chassis": "m07", "fps": "60"}
var _dt: float
var _bad: int = 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		_o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_dt = 1.0 / float(_o["fps"])
	_check_sums()
	# Name, where the second car is (right, ahead) and faces (degrees), speeds of both, throttle of both
	_meet("nose to tail, 6 into 4 m/s", Vector2(0.0, 0.7), 0.0, 6.0, 4.0)
	_meet("nose to tail, 6 into standing", Vector2(0.0, 0.7), 0.0, 6.0, 0.0)
	_meet("head on, 5 and 5 m/s", Vector2(0.0, 1.5), 180.0, 5.0, 5.0)
	_meet("head on, half a car to the side", Vector2(0.09, 1.5), 180.0, 5.0, 5.0)
	_meet("into the side at 5 m/s", Vector2(0.0, 0.7), 90.0, 5.0, 0.0)
	_meet("into the rear corner at 5 m/s", Vector2(-0.14, 0.6), 90.0, 5.0, 0.0)
	_meet("side by side, steering in", Vector2(0.25, 0.0), 0.0, 4.0, 4.0, 0.3)
	_meet("tap on the rear quarter", Vector2(0.15, 0.28), 0.0, 5.0, 4.3, 0.25)
	_pin()
	_drop()
	print("contact_test: %s" % ("all rules kept" if _bad == 0 else "%d FAILED" % _bad))
	quit(_bad)


func _make(track: TrackData, x: float, z: float, yaw: float, speed: float) -> RaceCar:
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(_o["class"])
	cfg.apply_chassis_preset(_o["chassis"])
	cfg.apply_surface_preset(track.default_surface_id)
	var car := RaceCar.new(track, cfg, RaceCar.NO_DRIVER)
	track.place_car(car.state, x, z, yaw, cfg.get_cg_height_m())
	car.state.velocity = Vector3(-sin(yaw), 0.0, -cos(yaw)) * speed
	for i in range(4):
		car.state.wheel_omega[i] = speed / cfg.get_tire_radius_m(i < 2)
	return car


func _open_floor() -> TrackData:
	var track: TrackData = TrackData.create_preset("carcar_a")
	track.wall_segments.clear()
	track.apex_discs.clear()
	track.half_width = 50.0
	track.half_depth = 50.0
	return track


func _rule(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		print("   FAIL: ", what)


## One touch by itself, at any angle and tilt: momentum is kept and energy never grows.
func _check_sums() -> void:
	var track: TrackData = _open_floor()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var touched: int = 0
	var worst_push: float = 0.0
	var worst_turn: float = 0.0
	var worst_gain: float = -INF
	for _i in range(3000):
		var a: RaceCar = _pool(track, 0)
		var b: RaceCar = _pool(track, 1)
		for c in [a, b]:
			c.state.position = Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.03, 0.08), rng.randf_range(-0.2, 0.2))
			c.state.orientation = Quaternion.from_euler(Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-PI, PI), rng.randf_range(-1.0, 1.0)))
			c.state.velocity = Vector3(rng.randf_range(-6, 6), rng.randf_range(-1, 1), rng.randf_range(-6, 6))
			c.state.angular_velocity = Vector3(rng.randf_range(-4, 4), rng.randf_range(-8, 8), rng.randf_range(-4, 4))
		var before: Array = _sums(a, b)
		var places: Array = [a.state.position, b.state.position]
		if CarContact.settle(a.state, a.cfg, b.state, b.cfg) < 0.0:
			continue
		touched += 1
		a.state.position = places[0] # The push apart moves them, which is not part of the sum
		b.state.position = places[1]
		var after: Array = _sums(a, b)
		worst_push = maxf(worst_push, (after[0] - before[0]).length())
		worst_turn = maxf(worst_turn, (after[1] - before[1]).length())
		worst_gain = maxf(worst_gain, after[2] - before[2])
	print("single touches: %d, momentum off by %.6f, turning by %.6f, most energy gained %.5f J" % [touched, worst_push, worst_turn, worst_gain])
	_rule(worst_push < 0.0001 and worst_turn < 0.0001, "momentum not kept")
	_rule(worst_gain < 0.001, "energy from nowhere")


var _kept: Array[RaceCar] = []
func _pool(track: TrackData, k: int) -> RaceCar:
	while _kept.size() <= k:
		_kept.append(_make(track, 0.0, 0.0, 0.0, 0.0))
	return _kept[k]


func _sums(a: RaceCar, b: RaceCar) -> Array:
	var push := Vector3.ZERO
	var turn := Vector3.ZERO
	var energy: float = 0.0
	for c in [a, b]:
		var m: float = c.cfg.mass_kg
		var way := Basis(c.state.orientation)
		var w: Vector3 = way.inverse() * c.state.angular_velocity
		var iw: Vector3 = w * c.cfg.get_inertia_tensor()
		push += c.state.velocity * m
		turn += way * iw + c.state.position.cross(c.state.velocity * m)
		energy += 0.5 * m * c.state.velocity.length_squared() + 0.5 * w.dot(iw)
	return [push, turn, energy]


func _run(field: RaceField, seconds: float) -> Dictionary:
	var out := {"deepest": 0.0, "fastest": 0.0, "tilt": 0.0, "hit": 0.0, "yaw": [0.0, 0.0], "rolled": false, "met": false}
	for _i in range(roundi(seconds / _dt)):
		field.step(_dt)
		out["deepest"] = maxf(out["deepest"], CarContact.get_overlap(field.cars[0].state, field.cars[0].cfg, field.cars[1].state, field.cars[1].cfg))
		out["met"] = out["met"] or field.cars[0].since_touch == 0.0
		for k in range(2):
			var s: VehicleState = field.cars[k].state
			out["fastest"] = maxf(out["fastest"], s.velocity.length())
			out["tilt"] = maxf(out["tilt"], rad_to_deg(Basis(s.orientation).y.angle_to(Vector3.UP)))
			out["yaw"][k] += rad_to_deg(s.angular_velocity.y) * _dt
			out["hit"] = maxf(out["hit"], field.cars[k].knock)
			out["rolled"] = out["rolled"] or s.is_flipped
	return out


func _meet(what: String, where: Vector2, facing: float, v1: float, v2: float, steer: float = 0.0) -> void:
	var track: TrackData = _open_floor()
	var field := RaceField.new()
	field.cars = [_make(track, 0.0, 0.0, 0.0, v1), _make(track, where.x, -where.y, deg_to_rad(facing), v2)]
	field.cars[0].steer = steer
	var r: Dictionary = _run(field, 1.0)
	print("%-34s hit %.1f m/s, deepest %.1f cm, turned %4.0f and %4.0f deg, leaned %2.0f%s, after 1 s %.1f and %.1f m/s" % [what, r["hit"], r["deepest"] * 100.0, r["yaw"][0], r["yaw"][1], r["tilt"],
		" (ROLLED)" if r["rolled"] else "", field.cars[0].state.speed_mps, field.cars[1].state.speed_mps])
	_rule(r["met"], "never touched")
	_rule(r["deepest"] < 0.05, "too deep in each other")
	_rule(r["fastest"] < maxf(v1, v2) + 1.0, "thrown faster than either came")


## One car held against a board by another at full throttle.
func _pin() -> void:
	var track: TrackData = _open_floor()
	track.wall_segments.append({"a": Vector2(-3.0, -1.0), "b": Vector2(3.0, -1.0)})
	for facing in [0.0, 90.0]:
		var field := RaceField.new()
		field.cars = [_make(track, 0.0, 0.2, 0.0, 3.0), _make(track, 0.0, -0.6, deg_to_rad(facing), 0.0)]
		field.cars[0].drive = 1.0
		var r: Dictionary = _run(field, 3.0)
		var s: VehicleState = field.cars[1].state
		var box: Array = CarContact.get_box(s, field.cars[1].cfg)
		var through: float = -1.0 - (box[0].y - absf(box[1].y) * box[3] - absf(box[2].y) * box[4])
		field.cars[0].drive = -1.0
		var z: float = field.cars[0].state.position.z
		_run(field, 1.0)
		print("held against a board, facing %-3.0f    deepest %.1f cm, past the board's middle by %.1f cm, leaned %.0f, backs away %.2f m" % [facing, r["deepest"] * 100.0, through * 100.0, r["tilt"], field.cars[0].state.position.z - z])
		_rule(r["deepest"] < 0.05, "too deep in each other")
		_rule(through < 0.02, "pushed through the board")
		_rule(field.cars[0].state.position.z - z > 0.2, "stuck to the other car")


## A car coming down on another.
func _drop() -> void:
	var track: TrackData = _open_floor()
	var field := RaceField.new()
	field.cars = [_make(track, 0.0, 0.0, 0.0, 0.0), _make(track, 0.05, 0.1, 0.4, 0.0)]
	field.cars[1].state.position.y += 0.20
	var r: Dictionary = _run(field, 2.0)
	var left: float = CarContact.get_overlap(field.cars[0].state, field.cars[0].cfg, field.cars[1].state, field.cars[1].cfg)
	print("dropped on another from 20 cm      fastest %.1f m/s, leaned %.0f, %.1f cm apart still to go" % [r["fastest"], r["tilt"], left * 100.0])
	_rule(r["fastest"] < 2.6, "thrown away")
	_rule(left < 0.01, "still in each other after 2 s")
