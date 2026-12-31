extends SceneTree
## Looks for places on a track where a car gets caught. Drives into every reachable barrier at several angles, then
## tries to get away the way a person would: throttle and full lock each way, then the reverse button.
##   godot --headless --path . -s tools/hangup_test.gd -- track=carcar_a
## Options: class=modern_mini chassis=m07 pinion=24  spacing=0.5 (m between places)  part=0/4 (to share out the work)
## Also lists dead ends: ground the car can reach that is more than off=2.0 m from the driving line, by the way it must drive.

const STEP := 0.01
const CELL := 0.1
const CAR_ROOM := 0.15  # Half a car's width plus half a pipe: narrower gaps are closed to it
const FREE_DISTANCE := 0.7
const CLEAR_RUN := 0.45 # Driving this far on under power (m) without touching anything also counts as free
const RUN_UP := 0.22
const SPEEDS: Array[float] = [2.0, 6.0] # m/s, used in turn
const ANGLES: Array[float] = [0.0, 35.0, -35.0, 70.0, -70.0]

var _track: TrackData
var _cfg := ChassisConfig.new()
var _car := VehicleState.new()
var _solver := RCPhysicsSolver.new()


func _initialize() -> void:
	var o := {"track": "carcar_a", "class": "modern_mini", "chassis": "m07", "spacing": "0.5", "part": "0/1", "off": "2.0"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	_cfg.load_catalogs()
	_cfg.apply_class(o["class"])
	_cfg.apply_chassis_preset(o["chassis"])
	if o.has("motor"): # Such as bl_17_5t
		_cfg.apply_motor_preset(o["motor"])
	if o.has("pinion"): _cfg.pinion_teeth = int(o["pinion"])
	_cfg._enforce_class()
	_track = TrackData.create_preset(o["track"])
	if _track.has_relief:
		_cfg.apply_surface_preset(_track.default_surface_id)

	var part: int = int(o["part"].get_slice("/", 0))
	var parts: int = int(o["part"].get_slice("/", 1))
	var ground: Dictionary = _reachable(Vector2(_track.spawn_pos.x, _track.spawn_pos.z))
	if part == 0:
		_list_dead_ends(ground, float(o["off"]))

	var tried: int = 0
	var needs_reverse: int = 0
	var caught: Array[String] = []
	var spots: Array = _wall_spots(ground, float(o["spacing"]))
	for i in range(part, spots.size(), parts):
		for angle in ANGLES:
			var from: Vector2 = spots[i][0]
			var into: Vector2 = spots[i][1].rotated(deg_to_rad(angle))
			from -= into * RUN_UP
			if not _fits(from, into):
				continue
			tried += 1
			var how: int = _try(from, into, SPEEDS[tried % SPEEDS.size()])
			if how == 1:
				needs_reverse += 1
			elif how == 2:
				caught.append("(%.1f, %.1f) heading (%.1f, %.1f), ended at (%.1f, %.1f)" % [from.x, from.y, into.x, into.y, _car.position.x, _car.position.z])
	o["chassis"] += "/" + str(_cfg.motor_data["short"])
	print("HANGUP %s %s part %s: %d tries, %d needed reverse, %d stayed caught" % [o["track"], o["chassis"], o["part"], tried, needs_reverse, caught.size()])
	for c in caught:
		print("CAUGHT ", c)
	quit()


func _open(p: Vector2) -> bool:
	if absf(p.x) > _track.half_width - CAR_ROOM or absf(p.y) > _track.half_depth - CAR_ROOM:
		return false
	for seg in _track.wall_segments:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg["a"], seg["b"])) < CAR_ROOM:
			return false
	return true


func _fits(p: Vector2, heading: Vector2) -> bool:
	var length: Vector2 = heading * _cfg.get_half_length_m()
	var side: Vector2 = heading.orthogonal() * _cfg.get_overall_width_m() * 0.5
	for a in [-1.0, -0.5, 0.0, 0.5, 1.0]:
		for b in [-1.0, 0.0, 1.0]:
			var q: Vector2 = p + length * a + side * b
			if absf(q.x) > _track.half_width - 0.07 or absf(q.y) > _track.half_depth - 0.07:
				return false
			for seg in _track.wall_segments:
				if q.distance_to(Geometry2D.get_closest_point_to_segment(q, seg["a"], seg["b"])) < 0.07:
					return false
	return true


## Every CELL-sized square the car's centre can get to from the start.
func _reachable(start: Vector2) -> Dictionary:
	var first := Vector2i((start / CELL).round())
	var seen := {first: true}
	var queue: Array[Vector2i] = [first]
	var at: int = 0
	while at < queue.size():
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = queue[at] + d
			if not seen.has(next) and _open(Vector2(next) * CELL):
				seen[next] = true
				queue.append(next)
		at += 1
	return seen


func _wall_spots(ground: Dictionary, spacing: float) -> Array:
	var out: Array = []
	for cell in ground:
		var p: Vector2 = Vector2(cell) * CELL
		var near := Vector2.INF
		for seg in _track.wall_segments:
			var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, seg["a"], seg["b"])
			if p.distance_to(q) < p.distance_to(near):
				near = q
		if p.distance_to(near) > CAR_ROOM + CELL:
			continue
		var clear: bool = true
		for other in out:
			clear = clear and p.distance_to(other[0]) >= spacing
		if clear:
			out.append([p, p.direction_to(near)])
	return out


func _list_dead_ends(ground: Dictionary, limit: float) -> void:
	if _track.driving_line.is_empty():
		return
	var dist := {}
	var queue: Array[Vector2i] = []
	var line: Array[Vector2] = _track.driving_line
	for i in range(line.size()):
		var b: Vector2 = line[(i + 1) % line.size()]
		for k in range(ceili(line[i].distance_to(b) / CELL)):
			var cell := Vector2i((line[i].move_toward(b, k * CELL) / CELL).round())
			if ground.has(cell) and not dist.has(cell):
				dist[cell] = 0
				queue.append(cell)
	var at: int = 0
	while at < queue.size():
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = queue[at] + d
			if ground.has(next) and not dist.has(next):
				dist[next] = dist[queue[at]] + 1
				queue.append(next)
		at += 1
	var shown: Array[Vector2] = []
	for i in range(queue.size() - 1, -1, -1): # Furthest first
		var p: Vector2 = Vector2(queue[i]) * CELL
		if dist[queue[i]] * CELL <= limit:
			break
		if shown.all(func(s): return s.distance_to(p) > 1.5):
			shown.append(p)
			print("OFF-LINE %s (%.1f, %.1f) is %.1f m from the driving line" % [_track.track_id, p.x, p.y, dist[queue[i]] * CELL])


func _drive(steer: float, drive: float, seconds: float, start: Vector3) -> bool:
	var clear: float = 0.0 # Driven forwards since it last touched a wall
	for _i in range(int(seconds / STEP)):
		_solver.step(_car, _cfg, _track, steer, drive, 0.0, STEP)
		clear = 0.0 if _car.wall_contact or drive < 0.0 else clear + _car.speed_mps * STEP
		if _car.position.distance_to(start) > FREE_DISTANCE or clear > CLEAR_RUN or _car.is_flipped: # A marshal rights a flipped car
			return true
	return false


## 0 = drove away, 1 = needed reverse, 2 = stayed caught
func _try(from: Vector2, into: Vector2, speed: float) -> int:
	_track.place_car(_car, from.x, from.y, atan2(-into.x, -into.y), _cfg.get_cg_height_m())
	_car.velocity = Vector3(into.x, 0.0, into.y) * speed
	for _i in range(50):
		_solver.step(_car, _cfg, _track, 0.0, 0.5, 0.0, STEP)
	var start: Vector3 = _car.position
	for steer in [1.0, -1.0]:
		if _drive(steer, 0.35, 0.9, start):
			return 0
	for steer in [0.0, 1.0, -1.0]:
		_drive(steer, -1.0, 0.8, start)
		if _drive(-steer if steer != 0.0 else 1.0, 0.35, 0.9, start):
			return 1
	return 2
