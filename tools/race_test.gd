extends SceneTree
## Lets computer drivers go round by themselves and prints what they did.
##   godot --headless --path . -s tools/race_test.gd -- class=modern_mini chassis=m07 track=carcar_a
## Options: minutes=5  skill=1,0.75,0.5,0.25,0  sauce=0.5  seeds=1 (drivers of each level)  setup=1 (the same mistakes for everyone)
##          lost=40 (instead: that many times, put the car somewhere near the line facing any way, a quarter on its roof, and time it until it is going again)
##          together=5 (that many cars at once, from the best to the worst skill given, the worst in front)  where=1 (spots of board hits)
## Lap times leave out the first lap, which starts from standstill.

const DT := 1.0 / 60.0


func _initialize() -> void:
	var o := {"class": "modern_mini", "chassis": "m07", "track": "carcar_a", "minutes": "5", "skill": "1,0.75,0.5,0.25,0", "sauce": "0.5", "seeds": "1", "together": "0"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var track: TrackData = TrackData.create_preset(o["track"])
	if o.has("lost"):
		_lose(o, track)
	elif int(o["together"]) > 0:
		_race(o, track)
	else:
		for skill in o["skill"].split(","):
			for k in range(int(o["seeds"])):
				var car := RaceCar.new(track, _setup(o, track), float(skill), k)
				car.place(0.0)
				var where: Array[String] = []
				for _i in range(int(float(o["minutes"]) * 60.0 / DT)):
					var hits: int = car.board_hits
					car.step([], DT)
					if o.has("where") and car.board_hits > hits:
						where.append("%.1f,%.1f@%.1f" % [car.state.position.x, car.state.position.z, car.state.speed_mps])
				_tell("%s %s %s skill=%s #%d" % [o["track"], o["class"], o["chassis"], skill, k], car, " ".join(where))
	quit()


func _setup(o: Dictionary, track: TrackData) -> ChassisConfig:
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(o["class"])
	cfg.apply_chassis_preset(o["chassis"])
	cfg.apply_surface_preset(track.default_surface_id)
	cfg.tire_sauce = float(o["sauce"])
	for change in o.get("set", "").split(",", false):
		cfg.set(change.get_slice(":", 0), float(change.get_slice(":", 1)))
	return cfg


func _tell(what: String, car: RaceCar, more: String = "") -> void:
	var laps: Array = car.laps.slice(1)
	var mean: float = 0.0
	for t in laps:
		mean += t / laps.size()
	var spread: float = 0.0
	for t in laps:
		spread += pow(t - mean, 2.0) / laps.size()
	print("%s | laps %d best %.2f mean %.2f spread %.2f hits/lap %.2f rolls %d marshal %d | g %.2f %s" % [what, car.laps.size(), laps.min() if laps else 0.0, mean, sqrt(spread),
		float(car.board_hits) / maxi(car.laps.size(), 1), car.rolls, car.marshals, ComputerDriver.get_corner_g(car.cfg), more])


func _race(o: Dictionary, track: TrackData) -> void:
	var skills: PackedStringArray = o["skill"].split(",")
	var field := RaceField.new()
	var cars: Array[RaceCar] = field.cars
	var count: int = int(o["together"])
	for k in range(count):
		cars.append(RaceCar.new(track, _setup(o, track), float(skills[k % skills.size()]), k + 10 * int(o["seeds"])))
		cars[k].place(0.6 * (count - 1 - k), 0.17 if k % 2 == 0 else -0.17)
	var deepest: float = 0.0    # Two cars in each other (m)
	var deep: float = 0.0       # Seconds that any two were more than 1 cm in
	var passes: int = 0
	var standing: float = 0.0   # Seconds that any car stood still after the start
	var held_up: Array[float] = []
	held_up.resize(count)
	held_up.fill(0.0)
	var front: Dictionary = {}
	var spent: int = 0
	var took_each := PackedInt32Array()
	var frames: int = int(float(o["minutes"]) * 60.0 / DT)
	for f in range(frames):
		var began: int = Time.get_ticks_usec()
		field.step(DT)
		var took: int = Time.get_ticks_usec() - began
		spent += took
		took_each.append(took)
		for a in range(count):
			held_up[a] += DT * int(cars[a].driver.waiting)
			standing += DT * int(f > 180 and cars[a].state.speed_mps < 0.35)
			for b in range(a + 1, count):
				var key: int = a * 10 + b
				var over: float = CarContact.get_overlap(cars[a].state, cars[a].cfg, cars[b].state, cars[b].cfg)
				deepest = maxf(deepest, over)
				deep += DT * int(over > 0.01)
				var gap: float = cars[a]._line.ahead_of(cars[a].at, cars[b].at)
				if absf(gap) > 0.6 and absf(gap) < 5.0:
					if front.has(key) and front[key] != (gap < 0.0):
						passes += 1
					front[key] = gap < 0.0
				elif absf(gap) >= 5.0:
					front.erase(key)
	for k in range(count):
		_tell("  %s skill=%s" % [o["chassis"], skills[k % skills.size()]], cars[k], "knocks %d held up %.0f s" % [cars[k].knocks, held_up[k]])
	took_each.sort()
	print("RACE %s %s %s: passes %d, knocks %d, standing %.0f s, deepest %.1f cm, over 1 cm %.2f s | ms a frame: %.2f, 99%% under %.1f, worst %.1f" % [o["track"], o["class"], o["chassis"],
		passes, field.touches, standing, deepest * 100.0, deep, spent / 1000.0 / frames, took_each[int(frames * 0.99)] / 1000.0, took_each[-1] / 1000.0])


func _lose(o: Dictionary, track: TrackData) -> void:
	for skill in o["skill"].split(","):
		var car := RaceCar.new(track, _setup(o, track), float(skill))
		var line: RaceLine = car._line
		var rng := RandomNumberGenerator.new()
		rng.seed = 5
		var times: Array[float] = []
		for k in range(int(o["lost"])):
			var i: int = rng.randi_range(0, line.points.size() - 1)
			var p: Vector2 = line.points[i] + line.rights[i] * rng.randf_range(-line.room_left[i], line.room_right[i])
			track.place_car(car.state, p.x, p.y, rng.randf_range(-PI, PI), car.cfg.get_cg_height_m())
			if k % 4 == 0:
				car.state.orientation = car.state.orientation * Quaternion(Vector3.FORWARD, PI * 0.95)
				car.state.position.y += 0.05
			car.driver.look_for_car(car.state)
			car._progress_from = car.driver.at
			car._no_progress = 0.0
			var from: int = car.driver.at
			var t: float = 0.0
			while t < 30.0 and line.ahead_of(from, car.driver.at) < 4.0:
				car.step([], DT)
				t += DT
			times.append(t)
		times.sort()
		print("LOST %s %s skill=%s | 4 m further on after %.1f s typically, %.1f s at worst, marshals %d, rolls %d" % [o["track"], o["chassis"], skill, times[times.size() / 2], times[-1], car.marshals, car.rolls])
