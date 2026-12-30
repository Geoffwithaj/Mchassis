class_name TrackData
extends RefCounted

## Analytic track layout representation used by both the 500 Hz physics solver
## (barrier collisions, apex disc heights, grip zones) and the 3D TrackBuilder.

const BARRIER_HALF_WIDTH := 0.045  # 90mm wide PVC / click-track divider boards

const CARCAR_LAYOUTS_PATH := "res://data/carcar_layouts.json"
const CIRCUITS_PATH := "res://data/circuits.json"
const REPLACED_TRACKS := {"indoor_technical": "flowing_carpet", "club_flowing": "flowing_asphalt"} # Old ids
const CURB_POINT_SPACING := 0.2    # Curved curbs are smoothed into straight pieces about this long (m)

var track_id: String = ""
var track_name: String = ""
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

# Flowing circuits: a lane along a closed centre line
const KERB_WIDTH := 0.32
const KERB_HEIGHT := 0.008
const KERB_MAX_RADIUS := 11.0 # Bends tighter than this get kerbs (m)
const KERB_GRIP := 0.90
const GRASS_GRIP := 0.55
var centre_line := PackedVector2Array()
var lane_half_width: float = 0.0
var has_grass: bool = false
var kerbs: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()] # Left and right, 0..1 at each point
var _near_edge: bool = false   # The car is close enough to the lane's edge for kerbs or grass to matter
var _lane_at: int = 0          # Centre line point nearest the car
var _wheel_grip: float = 1.0   # From the last get_ground_height()

# Optional club venue props (pit tables along far edge, safety cones along stand wall)
var has_club_props: bool = false


## Every selectable circuit as {id, label}, club layouts first.
static func list_tracks() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var layouts: Dictionary = _load_json(CARCAR_LAYOUTS_PATH)
	for id in layouts:
		out.append({"id": id, "label": layouts[id]["name"]})
	var circuits: Dictionary = _load_json(CIRCUITS_PATH)
	for id in circuits:
		if not id.begins_with("_"):
			out.append({"id": id, "label": circuits[id]["name"]})
	return out


static func create_preset(id: String) -> TrackData:
	var td := TrackData.new()
	var layouts: Dictionary = _load_json(CARCAR_LAYOUTS_PATH)
	id = REPLACED_TRACKS.get(id, id)
	if layouts.has(id):
		td._build_carcar(id, layouts[id])
	else:
		var circuits: Dictionary = _load_json(CIRCUITS_PATH)
		if circuits.has(id):
			td._build_circuit(id, circuits[id])
		else:
			td._build_carcar("carcar_a", layouts["carcar_a"])
	td._compile_segments()
	return td


static func _load_json(path: String) -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) == TYPE_DICTIONARY:
		return parsed
	push_error("Missing or invalid layouts file: %s" % path)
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


## A flowing circuit: a closed centre line with a lane of constant width. Indoors it runs between pipes; outdoors it has
## kerbs to drive over and grass beyond them.
func _build_circuit(id: String, d: Dictionary) -> void:
	track_id = id
	track_name = d["name"]
	default_surface_id = d["surface"]
	half_width = d["half_width"]
	half_depth = d["half_depth"]
	corner_chamfer = d["corner_chamfer"]
	centre_line = PackedVector2Array(_points(d["centre"]))
	driving_line = _points(d["centre"])
	lane_half_width = d["lane_half_width"]
	has_grass = not d["walls"]
	var ahead: Vector2 = centre_line[1] - centre_line[0]
	spawn_pos = Vector3(centre_line[0].x, 0.0, centre_line[0].y)
	spawn_yaw_rad = atan2(-ahead.x, -ahead.y)
	rostrum_pos = Vector3(0.0, 4.4 if has_grass else 3.2, half_depth + 1.6)

	var sides: PackedVector2Array = VenueMesh.mitres(driving_line, true)
	if has_grass:
		_place_kerbs(sides)
	else:
		for way in [-1.0, 1.0]:
			var edge: Array[Vector2] = []
			for i in range(centre_line.size() + 1):
				var k: int = i % centre_line.size()
				edge.append(centre_line[k] + sides[k] * way * lane_half_width)
			barrier_strips.append(edge)

	var count: int = centre_line.size()
	var gates: int = 6
	for g in range(gates):
		# Start/finish a little ahead of the grid
		var i: int = (4 + g * count / gates) % count
		var reach: Vector2 = sides[i] * (lane_half_width + (KERB_WIDTH if has_grass else 0.0))
		var way: Vector2 = (centre_line[(i + 1) % count] - centre_line[i]).normalized()
		timing_gates.append({"a": centre_line[i] - reach, "b": centre_line[i] + reach, "forward": way})
		var arrow: int = (i + count / gates / 2) % count
		direction_arrows.append({"pos": centre_line[arrow], "dir": (centre_line[(arrow + 1) % count] - centre_line[arrow]).normalized()})


## Kerbs on the inside of every bend, and on the outside where cars run wide leaving it. Each point of the centre line
## gets a left and a right height from 0 to 1, tapered at the ends.
func _place_kerbs(sides: PackedVector2Array) -> void:
	var n: int = centre_line.size()
	var raw: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array()]
	for way in range(2):
		raw[way].resize(n)
	for i in range(n):
		var before: Vector2 = centre_line[i] - centre_line[i - 3]
		var after: Vector2 = centre_line[(i + 3) % n] - centre_line[i]
		var bend: float = before.angle_to(after) / (0.5 * (before.length() + after.length()))
		if absf(bend) < 1.0 / KERB_MAX_RADIUS:
			continue
		var inside: int = 1 if sides[i].dot(after - before) > 0.0 else 0
		raw[inside][i] = 1.0
		for k in range(5, 10):
			raw[1 - inside][(i + k) % n] = 1.0
	for way in range(2):
		var soft := PackedFloat32Array()
		for i in range(n):
			soft.append((raw[way][i - 1] + raw[way][i] + raw[way][(i + 1) % n]) / 3.0)
		kerbs[way] = soft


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
	if has_grass:
		_near_edge = _follow_lane(p) + reach > lane_half_width
	_near_bounds = abs(x) + reach > half_width - 0.1 or abs(z) + reach > half_depth - 0.1


## Finds the centre line point nearest the car, looking near the last one first. Returns the distance to the line.
func _follow_lane(p: Vector2) -> float:
	var n: int = centre_line.size()
	for span in [8, n / 2]:
		var best: int = _lane_at
		for k in range(-span, span + 1):
			var i: int = posmod(_lane_at + k, n)
			if p.distance_squared_to(centre_line[i]) < p.distance_squared_to(centre_line[best]):
				best = i
		_lane_at = best
		if p.distance_to(centre_line[best]) < lane_half_width:
			break
	return p.distance_to(centre_line[_lane_at])


## Kerb height at a wheel, remembering its grip for get_grip_scale().
func _query_lane(p: Vector2) -> float:
	var n: int = centre_line.size()
	var best: float = INF
	var at: int = 0
	var along: float = 0.0
	var side: int = 0
	for k in range(-3, 3):
		var i: int = posmod(_lane_at + k, n)
		var a: Vector2 = centre_line[i]
		var ab: Vector2 = centre_line[(i + 1) % n] - a
		var t: float = clamp((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var off: Vector2 = p - a - ab * t
		if off.length() < best:
			best = off.length()
			at = i
			along = t
			side = 1 if off.dot(ab.orthogonal()) > 0.0 else 0
	_wheel_grip = 1.0
	var over: float = (best - lane_half_width) / KERB_WIDTH
	if over <= 0.0:
		return 0.0
	var kerb: float = lerp(kerbs[side][at], kerbs[side][(at + 1) % n], along) if over < 1.0 else 0.0
	_wheel_grip = lerp(GRASS_GRIP, KERB_GRIP, kerb)
	return KERB_HEIGHT * kerb * sin(over * PI) if over < 1.0 else 0.0


## True when the ground near the car is not simply flat and even.
func has_active_discs() -> bool:
	return _near_edge or not _active_discs.is_empty()


func get_active_wall_points() -> PackedVector2Array:
	return _active_points


func has_active_walls() -> bool:
	return _near_bounds or not _active_walls.is_empty()


func get_ground_height(x: float, z: float) -> float:
	# Smooth dome elevation on circular apex discs (curbs)
	var h: float = _query_lane(Vector2(x, z)) if _near_edge else 0.0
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
	if _near_edge:
		return _wheel_grip # Set by get_ground_height(), which is always asked first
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
