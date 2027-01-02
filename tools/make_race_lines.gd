extends SceneTree
## Works out the computer drivers' line for every track and writes data/race_lines.json. Run it again when a layout changes:
##   godot --headless --path . -s tools/make_race_lines.gd
## Options: track=<id> (only that one)  clearance=0.30 (from the car's centre to the middle of a barrier)
## The track's rough driving line is first pulled tight, then bent as gently as the barriers allow. Whichever shape is
## quickest for a middling car is kept.

const SPACING := 0.12
const CAR_SIDE := 0.13 # Half a car and a little

var _walls: Array[PackedVector2Array] = []
var _lane: Array[Vector2] = []


func _initialize() -> void:
	var o := {"clearance": "0.30"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var out: Dictionary = {}
	if FileAccess.file_exists(RaceLine.PATH):
		out = JSON.parse_string(FileAccess.get_file_as_string(RaceLine.PATH))
	for info in TrackData.list_tracks():
		if o.has("track") and o["track"] != info["id"]:
			continue
		var track: TrackData = TrackData.create_preset(info["id"])
		track.set_active_region(0.0, 0.0, 1000.0)
		var clear: float = float(o["clearance"])
		var best: PackedVector2Array
		var best_time: float = INF
		var said: Array[String] = []
		for tight in [0, 30, 150]:
			for gentle in [0, 600, 1800]:
				if track.has_relief and tight + gentle > 0: # The dirt lines were drawn by hand round the jump and the grass
					continue
				var pts: PackedVector2Array = _shape(track, tight, gentle, clear)
				var time: float = _time(pts)
				said.append("%d/%d %.2f" % [tight, gentle, time])
				if time < best_time:
					best_time = time
					best = pts
		var left: Array = []
		var right: Array = []
		var xy: Array = []
		var line: RaceLine = RaceLine.from_points(best)
		for i in range(best.size()):
			xy.append_array([snappedf(best[i].x, 0.001), snappedf(best[i].y, 0.001)])
			right.append(snappedf(_room(track, best[i], line.rights[i]), 0.01))
			left.append(snappedf(_room(track, best[i], -line.rights[i]), 0.01))
		out[info["id"]] = {"points": xy, "left": left, "right": right}
		print("%s: %.1f m, %d points, least room %.2f | %s" % [info["id"], line.length, best.size(), range(best.size()).map(func(i): return left[i] + right[i]).min(), ", ".join(said)])
	var file := FileAccess.open(RaceLine.PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	quit()


func _shape(track: TrackData, tight: int, gentle: int, clear: float) -> PackedVector2Array:
	var pts: PackedVector2Array = _resample(PackedVector2Array(track.driving_line), 0.5)
	for pass_no in range(tight):
		if pass_no % 10 == 0:
			_look_round(track, pts)
		for i in range(pts.size()):
			pts[i] = _keep_clear(track, pts[i].lerp((pts[i - 1] + pts[(i + 1) % pts.size()]) * 0.5, 0.8), i, clear)
		if pass_no % 10 == 9:
			pts = _resample(pts, 0.5)
	for spacing in [0.5, 0.25, SPACING]:
		pts = _resample(pts, spacing)
		for pass_no in range(gentle if spacing > SPACING else gentle / 4):
			if pass_no % 25 == 0:
				_look_round(track, pts)
			var n: int = pts.size()
			for i in range(n): # Towards the spot where the bend changes evenly
				var even: Vector2 = (4.0 * (pts[i - 1] + pts[(i + 1) % n]) - pts[i - 2] - pts[(i + 2) % n]) / 6.0
				pts[i] = _keep_clear(track, pts[i].lerp(even, 0.8), i, clear)
			if pass_no % 50 == 49:
				pts = _resample(pts, spacing)
	for _pass in range(4): # Take out the kinks
		for i in range(pts.size()):
			pts[i] = pts[i].lerp((pts[i - 1] + pts[(i + 1) % pts.size()]) * 0.5, 0.5)
	return _resample(pts, SPACING)


## Walls and lane near each point, as testing them all every time takes minutes.
func _look_round(track: TrackData, pts: PackedVector2Array) -> void:
	_walls.clear()
	_lane.clear()
	for p in pts:
		var near := PackedVector2Array()
		for seg in track.wall_segments:
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg["a"], seg["b"])) < 0.8:
				near.append_array([seg["a"], seg["b"]])
		_walls.append(near)
		if track.has_grass:
			_lane.append(_nearest_on_lane(track, p))


func _keep_clear(track: TrackData, p: Vector2, i: int, clear: float) -> Vector2:
	var near: PackedVector2Array = _walls[i]
	for k in range(0, near.size(), 2):
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, near[k], near[k + 1])
		var gap: float = p.distance_to(q)
		if gap < clear and gap > 0.001:
			p = q + (p - q) / gap * clear
	p = p.clamp(-Vector2(track.half_width - clear, track.half_depth - clear), Vector2(track.half_width - clear, track.half_depth - clear))
	if track.has_grass:
		p = _lane[i] + (p - _lane[i]).limit_length(track.lane_half_width - 0.05)
	return p


func _nearest_on_lane(track: TrackData, p: Vector2) -> Vector2:
	var best := Vector2.INF
	var n: int = track.centre_line.size()
	for i in range(n):
		var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, track.centre_line[i], track.centre_line[(i + 1) % n])
		if p.distance_squared_to(q) < p.distance_squared_to(best):
			best = q
	return best


func _room(track: TrackData, from: Vector2, way: Vector2) -> float:
	var far: float = 0.0
	while far < 2.0:
		var p: Vector2 = from + way * (far + 0.05)
		if track.query_wall_collision(p, CAR_SIDE)["hit"]:
			break
		if track.has_grass and p.distance_to(_nearest_on_lane(track, p)) > track.lane_half_width:
			break
		if track.has_relief:
			track.get_ground_height(p.x, p.y)
			if track.ground_rough > 0.3:
				break
		far += 0.05
	return far


## Lap time of a car with 1.5 g of grip everywhere and a stock motor's pull.
func _time(pts: PackedVector2Array) -> float:
	var line: RaceLine = RaceLine.from_points(pts)
	var n: int = pts.size()
	var v: Array = []
	for i in range(n):
		v.append(minf(sqrt(15.0 / maxf(absf(line.bends[i]), 0.001)), 10.0))
	for _pass in range(2):
		for i in range(n):
			v[i] = minf(v[i], sqrt(v[i - 1] * v[i - 1] + 2.0 * 5.0 * line.gaps[i - 1]))
		for i in range(n - 1, -1, -1):
			v[i] = minf(v[i], sqrt(pow(v[(i + 1) % n], 2.0) + 2.0 * 8.0 * line.gaps[i]))
	var t: float = 0.0
	for i in range(n):
		t += line.gaps[i] / v[i]
	return t


static func _resample(raw: PackedVector2Array, spacing: float) -> PackedVector2Array:
	var total: float = 0.0
	for i in range(raw.size()):
		total += raw[i].distance_to(raw[(i + 1) % raw.size()])
	var step: float = total / roundf(total / spacing) # The last gap is as long as the others
	var out := PackedVector2Array()
	var left: float = 0.0
	for i in range(raw.size()):
		var a: Vector2 = raw[i]
		var b: Vector2 = raw[(i + 1) % raw.size()]
		var long: float = a.distance_to(b)
		while left < long - 0.0001:
			out.append(a.lerp(b, left / long))
			left += step
		left -= long
	return out
