class_name TrackData
extends RefCounted

## Analytic track layout representation used by both the 500 Hz physics solver
## (barrier collisions, apex disc heights, grip zones) and the 3D TrackBuilder.

const BARRIER_HALF_WIDTH := 0.045  # 90mm wide PVC / click-track divider boards

const CARCAR_LAYOUTS_PATH := "res://data/carcar_layouts.json"
const CURB_POINT_SPACING := 0.2    # Curved curbs are smoothed into straight pieces about this long (m)

var track_id: String = "indoor_technical"
var track_name: String = "Technical Indoor CRC Carpet"
var default_surface_id: String = "crc_black_carpet"

# Arena footprint (centered at origin)
var half_width: float = 12.0   # X half-extent (24m wide)
var half_depth: float = 7.0    # Z half-extent (14m deep)
var corner_chamfer: float = 2.4

# Spawn & driver's stand
var spawn_pos: Vector3 = Vector3(-1.5, 0.0, 5.4)
var spawn_yaw_rad: float = -PI * 0.5  # Facing +X (left-to-right on front straight)
var rostrum_pos: Vector3 = Vector3(0.0, 2.8, 10.2)
var rostrum_look_center: Vector3 = Vector3(0.0, 0.0, 0.2)

# Barrier polylines: each entry is Array[Vector2] (open or closed divider wall)
var barrier_strips: Array = []
# Pre-flattened collision segments: Array of {a: Vector2, b: Vector2}
var wall_segments: Array = []

# Subsets of wall_segments / apex_discs near the car (see set_active_region)
var _active_walls: Array = []
var _active_points := PackedVector2Array() # Ends and joints of _active_walls
var _active_discs: Array = []
var _near_bounds: bool = true

# Which barrier_strips are curved red/white curbing (the rest are straight white pipe)
var curb_strips: Array = []
# Blocked-off infield covered with tarp: Array of PackedVector2Array outlines (visual only)
var tarps: Array[PackedVector2Array] = []

# Raised circular apex discs (curbs): Array of {pos: Vector2, radius: float, height: float}
var apex_discs: Array = []

# Painted racing-line / direction arrows on carpet: Array of {pos: Vector2, dir: Vector2}
var direction_arrows: Array = []

# Timing gates (Start/Finish + Sectors): Array of {a: Vector2, b: Vector2, forward: Vector2}
# Index 0 is Start/Finish; 1..N-1 are sequential sector checkpoints
var timing_gates: Array = []

# Rough centre line round the lap, for the scripted driver in tools/ (may be empty)
var driving_line: Array[Vector2] = []

# Optional club venue props (pit tables along far edge, safety cones along stand wall)
var has_club_props: bool = false


## Every selectable circuit as {id, label}, club layouts first.
static func list_tracks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layouts: Dictionary = _load_carcar_layouts()
	for id in layouts:
		out.append({"id": id, "label": layouts[id]["name"]})
	out.append({"id": "indoor_technical", "label": "Technical Indoor CRC Carpet (24x14m)"})
	out.append({"id": "club_flowing", "label": "Flowing Club Circuit (32x18m)"})
	return out


static func create_preset(id: String) -> TrackData:
	var td := TrackData.new()
	var layouts: Dictionary = _load_carcar_layouts()
	if layouts.has(id):
		td._build_carcar(id, layouts[id])
	elif id == "club_flowing":
		td._build_club_flowing()
	else:
		td._build_indoor_technical()
	td._compile_segments()
	return td


static func _load_carcar_layouts() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(CARCAR_LAYOUTS_PATH))
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	push_error("Missing or invalid layouts file: %s" % CARCAR_LAYOUTS_PATH)
	return {}


## CARCAR Calgary at the Calgary Horseshoe Club: the hall and carpet stay put, the layout comes from JSON.
func _build_carcar(id: String, d: Dictionary) -> void:
	track_id = id
	track_name = d["name"]
	default_surface_id = "crc_black_carpet"
	has_club_props = true
	half_width = d["half_width"]
	half_depth = d["half_depth"]
	corner_chamfer = d["corner_chamfer"]

	var spawn: Vector2 = _vec2(d["spawn"])
	var heading: Vector2 = _vec2(d["spawn_heading"])
	spawn_pos = Vector3(spawn.x, 0.0, spawn.y)
	spawn_yaw_rad = atan2(-heading.x, -heading.y)
	# Eye height of a driver on the 1.3 m deck; the stand sits right of centre
	rostrum_pos = Vector3(1.4, 2.95, half_depth + 0.85)
	rostrum_look_center = Vector3(0.0, 0.0, -0.6)

	for strip in d["pipes"].values():
		barrier_strips.append(_points(strip))
	var curbs: Dictionary = {}
	for curb_name in d["curbs"]:
		curbs[curb_name] = _smooth(_points(d["curbs"][curb_name]))
		barrier_strips.append(curbs[curb_name])
		curb_strips.append(curbs[curb_name])

	# A tarp outline mixes corner points with the names of curbs it follows
	for outline in d["tarps"]:
		var poly := PackedVector2Array()
		for item in outline:
			var pts: Array[Vector2] = []
			if item is String:
				pts.assign(curbs[item])
			else:
				pts.append(_vec2(item))
			for pt in pts:
				if poly.is_empty() or not (pt.is_equal_approx(poly[-1]) or pt.is_equal_approx(poly[0])):
					poly.append(pt)
		tarps.append(poly)

	for a in d["arrows"]:
		direction_arrows.append({"pos": _vec2(a[0]), "dir": _vec2(a[1])})
	driving_line = _points(d.get("driving_line", []))
	for g in d["gates"]:
		timing_gates.append({"a": _vec2(g[0]), "b": _vec2(g[1]), "forward": _vec2(g[2])})


static func _vec2(a: Array) -> Vector2:
	return Vector2(a[0], a[1])


static func _points(raw: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for p in raw:
		out.append(_vec2(p))
	return out


## Rounds a curb through its control points (Catmull-Rom).
static func _smooth(pts: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = [pts[0]]
	for i in range(pts.size() - 1):
		var before: Vector2 = pts[max(i - 1, 0)]
		var after: Vector2 = pts[min(i + 2, pts.size() - 1)]
		var steps: int = max(1, roundi(pts[i].distance_to(pts[i + 1]) / CURB_POINT_SPACING))
		for k in range(1, steps + 1):
			out.append(pts[i].cubic_interpolate(pts[i + 1], before, after, float(k) / steps))
	return out


func _build_indoor_technical() -> void:
	## Classic 24m x 14m technical indoor CRC black carpet circuit:
	## - Front straight (left-to-right at z = +5.4m, directly in front of driver's stand)
	## - Fast right sweeper -> back straight -> infield S-chicane -> technical hairpin -> final sweeper
	track_id = "indoor_technical"
	track_name = "Technical Indoor CRC Carpet (24x14m)"
	default_surface_id = "crc_black_carpet"

	half_width = 12.0
	half_depth = 7.0
	corner_chamfer = 2.6

	spawn_pos = Vector3(-1.8, 0.0, 5.45)
	spawn_yaw_rad = -PI * 0.5  # +X direction
	rostrum_pos = Vector3(0.0, 3.0, 10.6)
	rostrum_look_center = Vector3(0.0, 0.0, 0.0)

	barrier_strips.clear()
	apex_discs.clear()
	direction_arrows.clear()
	timing_gates.clear()

	# 1. Main straight divider separating front straight (z ~ +5.4) from infield
	barrier_strips.append([
		Vector2(-8.4, 3.8),
		Vector2(8.2, 3.8)
	])

	# 2. Right-side infield hairpin divider (creates fast T1-T2 sweeper then tight turn-in)
	barrier_strips.append([
		Vector2(8.2, 3.8),
		Vector2(8.2, 0.5),
		Vector2(4.6, 0.5),
		Vector2(4.6, -2.6),
		Vector2(7.6, -2.6)
	])

	# 3. Center S-chicane island
	barrier_strips.append([
		Vector2(1.4, -7.0),
		Vector2(1.4, -1.8),
		Vector2(-1.6, -1.8),
		Vector2(-1.6, 0.8),
		Vector2(1.4, 0.8)
	])

	# 4. Left infield hairpin peninsula (creates technical left-hander before main straight)
	barrier_strips.append([
		Vector2(-5.2, 3.8),
		Vector2(-5.2, -2.8),
		Vector2(-8.2, -2.8)
	])

	# 5. Back-left chicane stub
	barrier_strips.append([
		Vector2(-8.4, 3.8),
		Vector2(-8.4, 0.8)
	])

	# Apex discs (smooth 13mm tall bright orange curbs at corner tips)
	var disc_coords: Array[Vector2] = [
		Vector2(8.2, 3.8),
		Vector2(8.2, 0.5),
		Vector2(4.6, 0.5),
		Vector2(4.6, -2.6),
		Vector2(7.6, -2.6),
		Vector2(1.4, -1.8),
		Vector2(-1.6, -1.8),
		Vector2(-1.6, 0.8),
		Vector2(1.4, 0.8),
		Vector2(-5.2, -2.8),
		Vector2(-8.2, -2.8),
		Vector2(-8.4, 0.8),
		Vector2(-8.4, 3.8)
	]
	for p in disc_coords:
		apex_discs.append({"pos": p, "radius": 0.34, "height": 0.013})

	# Painted directional chevrons along the racing line
	direction_arrows.append({"pos": Vector2(0.5, 5.45), "dir": Vector2(1.0, 0.0)})
	direction_arrows.append({"pos": Vector2(10.1, 0.2), "dir": Vector2(0.0, -1.0)})
	direction_arrows.append({"pos": Vector2(5.2, -4.8), "dir": Vector2(-1.0, 0.0)})
	direction_arrows.append({"pos": Vector2(3.0, -0.5), "dir": Vector2(0.0, 1.0)})
	direction_arrows.append({"pos": Vector2(-3.4, -1.0), "dir": Vector2(0.0, -1.0)})
	direction_arrows.append({"pos": Vector2(-10.1, 0.2), "dir": Vector2(0.0, 1.0)})

	# Timing gates: 0 = Start/Finish, 1 = Sector 1 (back-right), 2 = Sector 2 (center), 3 = Sector 3 (back-left)
	timing_gates.append({"a": Vector2(0.0, 3.8), "b": Vector2(0.0, 7.0), "forward": Vector2(1.0, 0.0)})
	timing_gates.append({"a": Vector2(4.6, -7.0), "b": Vector2(4.6, -2.6), "forward": Vector2(-1.0, 0.0)})
	timing_gates.append({"a": Vector2(-1.6, 0.8), "b": Vector2(-1.6, 3.8), "forward": Vector2(-1.0, 0.0)})
	timing_gates.append({"a": Vector2(-12.0, 0.8), "b": Vector2(-8.4, 0.8), "forward": Vector2(0.0, 1.0)})


func _build_club_flowing() -> void:
	## Larger 32m x 18m flowing club track (great for outdoor asphalt or fast carpet):
	## - Long 26m front straight for top-speed & gearing comparison (Silver Can / 21.5T / 17.5T)
	## - Wide right-hand sweeper -> double-apex back chicane -> flowing left carousel
	track_id = "club_flowing"
	track_name = "Flowing Club Circuit (32x18m)"
	default_surface_id = "outdoor_asphalt"

	half_width = 16.0
	half_depth = 9.0
	corner_chamfer = 3.6

	spawn_pos = Vector3(-2.5, 0.0, 7.0)
	spawn_yaw_rad = -PI * 0.5  # +X
	rostrum_pos = Vector3(0.0, 3.8, 13.8)
	rostrum_look_center = Vector3(0.0, 0.0, 0.0)

	barrier_strips.clear()
	apex_discs.clear()
	direction_arrows.clear()
	timing_gates.clear()

	# 1. Long main straight divider
	barrier_strips.append([
		Vector2(-11.8, 5.0),
		Vector2(11.6, 5.0)
	])

	# 2. Fast right-side sweeper inner wall + sweeping chicane
	barrier_strips.append([
		Vector2(11.6, 5.0),
		Vector2(11.6, -1.8),
		Vector2(6.5, -3.5),
		Vector2(2.2, -0.5),
		Vector2(-2.2, -0.5),
		Vector2(-6.5, -3.8)
	])

	# 3. Back wall chicane bump-in (creates fast flowing S-bends on the back stretch)
	barrier_strips.append([
		Vector2(6.2, -9.0),
		Vector2(6.2, -6.4),
		Vector2(1.8, -4.6),
		Vector2(-2.4, -4.6)
	])

	# 4. Left sweeping carousel island
	barrier_strips.append([
		Vector2(-11.8, 5.0),
		Vector2(-11.8, -1.5),
		Vector2(-8.0, 1.5),
		Vector2(-3.0, 1.5)
	])

	var disc_coords: Array[Vector2] = [
		Vector2(11.6, 5.0),
		Vector2(11.6, -1.8),
		Vector2(6.5, -3.5),
		Vector2(2.2, -0.5),
		Vector2(-2.2, -0.5),
		Vector2(-6.5, -3.8),
		Vector2(6.2, -6.4),
		Vector2(1.8, -4.6),
		Vector2(-2.4, -4.6),
		Vector2(-11.8, -1.5),
		Vector2(-8.0, 1.5),
		Vector2(-3.0, 1.5),
		Vector2(-11.8, 5.0)
	]
	for p in disc_coords:
		apex_discs.append({"pos": p, "radius": 0.42, "height": 0.015})

	direction_arrows.append({"pos": Vector2(0.5, 7.0), "dir": Vector2(1.0, 0.0)})
	direction_arrows.append({"pos": Vector2(13.8, 0.5), "dir": Vector2(0.0, -1.0)})
	direction_arrows.append({"pos": Vector2(0.0, -2.5), "dir": Vector2(-1.0, 0.0)})
	direction_arrows.append({"pos": Vector2(-13.8, 1.2), "dir": Vector2(0.0, 1.0)})

	timing_gates.append({"a": Vector2(0.0, 5.0), "b": Vector2(0.0, 9.0), "forward": Vector2(1.0, 0.0)})
	timing_gates.append({"a": Vector2(11.6, -1.8), "b": Vector2(16.0, -1.8), "forward": Vector2(0.0, -1.0)})
	timing_gates.append({"a": Vector2(0.0, -4.6), "b": Vector2(0.0, -0.5), "forward": Vector2(-1.0, 0.0)})
	timing_gates.append({"a": Vector2(-16.0, 1.5), "b": Vector2(-11.8, 1.5), "forward": Vector2(0.0, 1.0)})


func _compile_segments() -> void:
	wall_segments.clear()
	for strip in barrier_strips:
		for i in range(strip.size() - 1):
			wall_segments.append({"a": strip[i], "b": strip[i + 1]})

	# Outer chamfered octagon perimeter segments
	var c: float = corner_chamfer
	var w: float = half_width
	var d: float = half_depth
	var perim: Array[Vector2] = [
		Vector2(-w + c, -d),
		Vector2(w - c, -d),
		Vector2(w, -d + c),
		Vector2(w, d - c),
		Vector2(w - c, d),
		Vector2(-w + c, d),
		Vector2(-w, d - c),
		Vector2(-w, -d + c)
	]
	for i in range(perim.size()):
		wall_segments.append({"a": perim[i], "b": perim[(i + 1) % perim.size()]})


func get_outer_perimeter_points() -> Array[Vector2]:
	var c: float = corner_chamfer
	var w: float = half_width
	var d: float = half_depth
	return [
		Vector2(-w + c, -d),
		Vector2(w - c, -d),
		Vector2(w, -d + c),
		Vector2(w, d - c),
		Vector2(w - c, d),
		Vector2(-w + c, d),
		Vector2(-w, d - c),
		Vector2(-w, -d + c)
	]


## Restricts the collision and surface queries below to features within reach of (x, z).
## The solver calls this once per frame so its 500 Hz queries usually have little or nothing to test.
func set_active_region(x: float, z: float, reach: float) -> void:
	var p := Vector2(x, z)
	_active_discs.clear()
	for disc in apex_discs:
		if p.distance_to(disc["pos"]) < float(disc["radius"]) + reach:
			_active_discs.append(disc)
	_active_walls.clear()
	_active_points.clear()
	for seg in wall_segments:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, seg["a"], seg["b"])) < BARRIER_HALF_WIDTH + reach:
			_active_walls.append(seg)
			if not _active_points.has(seg["a"]):
				_active_points.append(seg["a"])
			if not _active_points.has(seg["b"]):
				_active_points.append(seg["b"])
	_near_bounds = abs(x) + reach > half_width - 0.1 or abs(z) + reach > half_depth - 0.1


func has_active_discs() -> bool:
	return not _active_discs.is_empty()


func get_active_wall_points() -> PackedVector2Array:
	return _active_points


func has_active_walls() -> bool:
	return _near_bounds or not _active_walls.is_empty()


func get_ground_height(x: float, z: float) -> float:
	# Smooth dome elevation on circular apex discs (curbs)
	var h: float = 0.0
	for disc in _active_discs:
		var dp: Vector2 = disc["pos"]
		var r: float = float(disc["radius"])
		var dx: float = x - dp.x
		var dz: float = z - dp.y
		var dist_sq: float = dx * dx + dz * dz
		if dist_sq < r * r:
			var frac: float = 1.0 - sqrt(dist_sq) / r
			var dome: float = float(disc["height"]) * sin(frac * PI * 0.5)
			if dome > h:
				h = dome
	return h


func get_grip_scale(x: float, z: float) -> float:
	# Slightly slicker plastic curb tops when riding right over an apex disc
	for disc in _active_discs:
		var dp: Vector2 = disc["pos"]
		var r: float = float(disc["radius"])
		var dx: float = x - dp.x
		var dz: float = z - dp.y
		if dx * dx + dz * dz < r * r:
			return 0.72
	return 1.0


func query_wall_collision(pt: Vector2, radius: float) -> Dictionary:
	var hit_any: bool = false
	var best_pen: float = 0.0
	var best_normal := Vector2.ZERO
	var combined_r: float = BARRIER_HALF_WIDTH + radius

	# 1. Hard outer bounding clamp (guarantees zero tunneling out of arena)
	if pt.x < -half_width + combined_r:
		var p: float = (-half_width + combined_r) - pt.x
		if p > best_pen:
			best_pen = p
			best_normal = Vector2(1.0, 0.0)
			hit_any = true
	elif pt.x > half_width - combined_r:
		var p: float = pt.x - (half_width - combined_r)
		if p > best_pen:
			best_pen = p
			best_normal = Vector2(-1.0, 0.0)
			hit_any = true

	if pt.y < -half_depth + combined_r:
		var p: float = (-half_depth + combined_r) - pt.y
		if p > best_pen:
			best_pen = p
			best_normal = Vector2(0.0, 1.0)
			hit_any = true
	elif pt.y > half_depth - combined_r:
		var p: float = pt.y - (half_depth - combined_r)
		if p > best_pen:
			best_pen = p
			best_normal = Vector2(0.0, -1.0)
			hit_any = true

	# 2. All internal PVC divider segments + outer chamfer segments
	for seg in _active_walls:
		var a: Vector2 = seg["a"]
		var b: Vector2 = seg["b"]
		var ab: Vector2 = b - a
		var ab_len_sq: float = ab.length_squared()
		if ab_len_sq < 0.000001:
			continue
		var t: float = clamp((pt - a).dot(ab) / ab_len_sq, 0.0, 1.0)
		var closest: Vector2 = a + ab * t
		var diff: Vector2 = pt - closest
		var dist: float = diff.length()
		if dist < combined_r:
			var pen: float = combined_r - dist
			if pen > best_pen:
				best_pen = pen
				if dist > 0.0001:
					best_normal = diff / dist
				else:
					best_normal = Vector2(-ab.y, ab.x).normalized()
				hit_any = true

	return {
		"hit": hit_any,
		"penetration": best_pen,
		"normal": best_normal
	}
