class_name TrackData
extends RefCounted

## Analytic track layout representation used by both the 500 Hz physics solver
## (barrier collisions, apex disc heights, grip zones) and the 3D TrackBuilder.

const BARRIER_HALF_WIDTH := 0.045  # 90mm wide PVC / click-track divider boards

const CARCAR_LAYOUTS_PATH := "res://data/carcar_layouts.json"
const CIRCUITS_PATH := "res://data/circuits.json"
const RALLY_PATH := "res://data/rally_tracks.json"
const REPLACED_TRACKS := {"indoor_technical": "flowing_carpet", "club_flowing": "flowing_asphalt"} # Old ids
const CURB_POINT_SPACING := 0.2    # Curved curbs are smoothed into straight pieces about this long (m)

var track_id: String = ""
var track_name: String = ""
var default_surface_id: String = "crc_black_carpet"
var default_class_id: String = "" # Class to switch to when this track is picked, if it exists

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

# Dirt circuits: a height map with grass around the lane. Everything is worked out once, so wheels only look it up
const RELIEF_CELL := 0.25       # m
const BANK_PER_BEND := 0.30     # Slope of a bend per 1/m of curve, up to BANK_MAX
const BANK_MAX := 0.12
const BERM_HEIGHT := 0.022      # Soft lip along the lane
const BERM_WIDTH := 0.8
const JUMP_CURVE := 2.0         # Steepness at the lip, compared with an even ramp. Above 1 the nose is still rising there
const JUMP_TOP_FALL := 0.04
const JUMP_LIP := 0.40          # Metres over which the lip bends
const RIPPLE := Vector2(0.0008, 0.0035) # Height of the ripples on the lane and in the grass (m)
const ROUGH_GRIP := 0.80
const ROUGH_DRAG := 0.09        # Share of the load that holds a wheel back in the grass
const EDGE_BANK := Vector2(1.8, 0.14) # Width and height of the grass bank inside the boundary (m)
const LEDGE_SLOPE := 0.35       # Grass steeper than this gets smoothed
var has_relief: bool = false
var ground_normal := Vector3.UP # From the last get_ground_height()
var ground_drag: float = 0.0
var ground_rough: float = 0.0   # 0 on the lane, 1 in the grass
var crests: Array = []          # Tops a car can hop over, see data/rally_tracks.json
var shape := PackedFloat32Array() # Height that the crests and bumps add at each point of the map, for shading
var worn := PackedFloat32Array() # 1 where cars drive most, for drawing
var relief := PackedFloat32Array()
var rough := PackedFloat32Array()
var relief_size := Vector2i.ZERO
var relief_origin := Vector2.ZERO

# Walled dirt yard
const POST_RADIUS := 0.10
const WALL_BANK := 0.5          # A jump falls away over this distance beyond its walls (m)
var posts: Array[Vector2] = []  # Slalom posts, passed on alternate sides
var has_walls_on_dirt: bool = false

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
	var rally: Dictionary = _load_json(RALLY_PATH)
	for id in rally:
		if not id.begins_with("_"):
			out.append({"id": id, "label": rally[id]["name"]})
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
			var rally: Dictionary = _load_json(RALLY_PATH)
			if rally.has(id) and rally[id].has("islands"):
				td._build_yard(id, rally[id])
			elif rally.has(id):
				td._build_rally(id, rally[id])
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

	_add_gates(sides, KERB_WIDTH if has_grass else 0.0)


func _add_gates(sides: PackedVector2Array, spare: float) -> void:
	var count: int = centre_line.size()
	var gates: int = 6
	for g in range(gates):
		# Start/finish a little ahead of the grid
		var i: int = (4 + g * count / gates) % count
		var reach: Vector2 = sides[i] * (lane_half_width + spare)
		var way: Vector2 = (centre_line[(i + 1) % count] - centre_line[i]).normalized()
		timing_gates.append({"a": centre_line[i] - reach, "b": centre_line[i] + reach, "forward": way})
		var arrow: int = (i + count / gates / 2) % count
		direction_arrows.append({"pos": centre_line[arrow], "dir": (centre_line[(arrow + 1) % count] - centre_line[arrow]).normalized()})


func _build_rally(id: String, d: Dictionary) -> void:
	track_id = id
	track_name = d["name"]
	default_surface_id = d["surface"]
	default_class_id = d["class"]
	half_width = d["half_width"]
	half_depth = d["half_depth"]
	corner_chamfer = d["corner_chamfer"]
	centre_line = PackedVector2Array(_points(d["centre"]))
	driving_line = _points(d["centre"])
	lane_half_width = d["lane_half_width"]
	has_relief = true
	crests = d["jumps"] + d["bumps"].filter(func(b): return b[3] > 0.2)
	_shape_ground(d["hills"], d["jumps"], d["bumps"])
	var ahead: Vector2 = centre_line[1] - centre_line[0]
	spawn_pos = Vector3(centre_line[0].x, 0.0, centre_line[0].y)
	spawn_yaw_rad = atan2(-ahead.x, -ahead.y)
	rostrum_pos = Vector3(0.0, 5.4, half_depth + 3.6)
	_add_gates(VenueMesh.mitres(driving_line, true), 1.0)


## A square of open dirt where walls make the track.
func _build_yard(id: String, d: Dictionary) -> void:
	track_id = id
	track_name = d["name"]
	default_surface_id = d["surface"]
	default_class_id = d["class"]
	half_width = d["half_width"]
	half_depth = d["half_depth"]
	corner_chamfer = d["corner_chamfer"]
	driving_line = _points(d["line"])
	centre_line = PackedVector2Array(driving_line)
	has_relief = true
	has_walls_on_dirt = true
	crests = d["crests"]
	var islands: Array[PackedVector2Array] = []
	for island in d["islands"]:
		var outline: Array[Vector2] = _points(island)
		islands.append(PackedVector2Array(outline))
		_wall_round(outline)
	for p in _points(d["posts"]):
		posts.append(p)
		var ring: Array[Vector2] = []
		for i in range(9):
			ring.append(p + Vector2.from_angle(TAU * i / 8.0) * POST_RADIUS)
		barrier_strips.append(ring)
	_shape_yard(islands, d["jump"], d["jump_lane"])
	for a in d["arrows"]:
		direction_arrows.append({"pos": _vec2(a[0]), "dir": _vec2(a[1])})
	for g in d["gates"]:
		timing_gates.append({"a": _vec2(g[0]), "b": _vec2(g[1]), "forward": _vec2(g[2])})
		if g.size() > 3:
			timing_gates[-1]["wrong"] = _vec2(g[3])
	var heading: Vector2 = _vec2(d["spawn_heading"])
	spawn_pos = Vector3(d["spawn"][0], 0.0, d["spawn"][1])
	spawn_yaw_rad = atan2(-heading.x, -heading.y)
	rostrum_pos = Vector3(0.0, 5.0, half_depth + 1.8)


## Walls round a blocked-off patch, except along the boundary, which has its own. Tight bends get red and white curbing.
func _wall_round(outline: Array[Vector2]) -> void:
	var n: int = outline.size()
	var kinds: Array[int] = []
	for i in range(n):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % n]
		var outside: bool = get_edge_distance((a + b) * 0.5) < 0.02
		var turn: float = absf((a - outline[i - 1]).angle_to(b - a)) + absf((b - a).angle_to(outline[(i + 2) % n] - b))
		kinds.append(0 if outside else (2 if turn * 0.5 > a.distance_to(b) * 1.2 else 1))
	var first: int = 0
	while first < n and kinds[first] == kinds[first - 1]:
		first += 1
	var strip: Array[Vector2] = []
	for k in range(n):
		var i: int = (first + k) % n
		if strip.is_empty():
			strip.append(outline[i])
		strip.append(outline[(i + 1) % n])
		if k == n - 1 or kinds[(i + 1) % n] != kinds[i]:
			if kinds[i] > 0:
				barrier_strips.append(strip)
				if kinds[i] == 2:
					curb_strips.append(strip)
			strip = []


func _shape_yard(islands: Array[PackedVector2Array], jump: Array, lane: Array) -> void:
	relief_origin = Vector2(-half_width - 0.5, -half_depth - 0.5)
	relief_size = Vector2i((-relief_origin * 2.0 / RELIEF_CELL).ceil()) + Vector2i.ONE * 2
	var count: int = relief_size.x * relief_size.y
	for map in [relief, rough, shape, worn]:
		map.resize(count)
	for iz in range(relief_size.y):
		for ix in range(relief_size.x):
			var at: int = iz * relief_size.x + ix
			var p: Vector2 = relief_origin + Vector2(ix, iz) * RELIEF_CELL
			var beyond: float = max(lane[0] - p.y, p.y - lane[1], 0.0)
			if beyond < WALL_BANK: # The jump is taken toward -x
				shape[at] = _jump_height(jump, jump[0] - p.x) * (1.0 - beyond / WALL_BANK)
				relief[at] = shape[at]
			if islands.any(func(o): return Geometry2D.is_point_in_polygon(p, o)):
				rough[at] = 1.0
	for i in range(centre_line.size()):
		for k in range(2):
			var p: Vector2 = centre_line[i].lerp(centre_line[(i + 1) % centre_line.size()], k * 0.5)
			var cell := Vector2i(((p - relief_origin) / RELIEF_CELL).round())
			for dz in range(-4, 5):
				for dx in range(-4, 5):
					var at: int = (cell.y + dz) * relief_size.x + cell.x + dx
					var away: float = (relief_origin + Vector2(cell + Vector2i(dx, dz)) * RELIEF_CELL).distance_to(p)
					worn[at] = max(worn[at], 1.0 - smoothstep(0.2, 0.95, away))


## Fills the height map: hills, banked bends, a soft lip along the lane and a grass bank inside the boundary.
func _shape_ground(hills: Array, jumps: Array, bumps: Array) -> void:
	relief_origin = Vector2(-half_width - 0.5, -half_depth - 0.5)
	relief_size = Vector2i((-relief_origin * 2.0 / RELIEF_CELL).ceil()) + Vector2i.ONE * 2
	var count: int = relief_size.x * relief_size.y
	relief.resize(count)
	rough.resize(count)
	rough.fill(1.0)
	for h in hills:
		var from := Vector2i(((Vector2(h[0] - h[2], h[1] - h[3]) - relief_origin) / RELIEF_CELL).ceil())
		var to := Vector2i(((Vector2(h[0] + h[2], h[1] + h[3]) - relief_origin) / RELIEF_CELL).floor())
		for iz in range(max(from.y, 0), min(to.y, relief_size.y - 1) + 1):
			for ix in range(max(from.x, 0), min(to.x, relief_size.x - 1) + 1):
				var off: Vector2 = (relief_origin + Vector2(ix, iz) * RELIEF_CELL - Vector2(h[0], h[1])) / Vector2(h[2], h[3])
				var r: float = off.length()
				if r < 1.0:
					relief[iz * relief_size.x + ix] += float(h[4]) * pow(cos(r * PI * 0.5), 2.0)

	# How far each cell is from the lane's centre line, sideways (+ = the side orthogonal() points to), and the slope there
	var n: int = centre_line.size()
	var bank := PackedFloat32Array()
	for i in range(n):
		var before: Vector2 = centre_line[i] - centre_line[i - 5]
		var after: Vector2 = centre_line[(i + 5) % n] - centre_line[i]
		bank.append(clamp(before.angle_to(after) / after.length() * BANK_PER_BEND, -BANK_MAX, BANK_MAX))
	for _pass in range(6):
		var soft := PackedFloat32Array()
		for i in range(n):
			soft.append((bank[i - 1] + bank[i] + bank[(i + 1) % n]) / 3.0)
		bank = soft
	var along: Array[float] = [0.0] # Metres to each point of the centre line
	for i in range(n):
		along.append(along[i] + centre_line[i].distance_to(centre_line[(i + 1) % n]))
	shape.resize(count)
	worn.resize(count)
	var reach: float = lane_half_width + 1.6
	var near := PackedFloat32Array()
	near.resize(count)
	near.fill(INF)
	var side := PackedFloat32Array()
	side.resize(count)
	var slope := PackedFloat32Array()
	slope.resize(count)
	for i in range(n):
		var a: Vector2 = centre_line[i]
		var ab: Vector2 = centre_line[(i + 1) % n] - a
		var from := Vector2i(((a - Vector2.ONE * reach - relief_origin) / RELIEF_CELL).floor())
		var to := Vector2i(((a + Vector2.ONE * reach - relief_origin) / RELIEF_CELL).ceil())
		for iz in range(max(from.y, 0), min(to.y, relief_size.y - 1) + 1):
			for ix in range(max(from.x, 0), min(to.x, relief_size.x - 1) + 1):
				var p: Vector2 = relief_origin + Vector2(ix, iz) * RELIEF_CELL - a
				var t: float = clamp(p.dot(ab) / ab.length_squared(), 0.0, 1.0)
				var off: Vector2 = p - ab * t
				var d: float = off.length()
				var at: int = iz * relief_size.x + ix
				if d < near[at]:
					near[at] = d
					side[at] = 1.0 if off.dot(ab.orthogonal()) > 0.0 else -1.0
					slope[at] = lerp(bank[i], bank[(i + 1) % n], t)
					shape[at] = _bump_height(jumps, bumps, lerp(along[i], along[i + 1], t))
	for iz in range(relief_size.y):
		for ix in range(relief_size.x):
			var at: int = iz * relief_size.x + ix
			if near[at] < reach:
				var out: float = near[at] - lane_half_width
				var lift: float = slope[at] * side[at] * min(near[at], lane_half_width) + shape[at]
				if out > 0.0:
					lift *= 1.0 - smoothstep(0.0, 1.6, out)
					if out < BERM_WIDTH:
						lift += BERM_HEIGHT * pow(sin(out / BERM_WIDTH * PI), 2.0)
				relief[at] += lift
				rough[at] = smoothstep(0.0, 0.5, out)
				shape[at] *= 1.0 - rough[at]
				worn[at] = 1.0 - smoothstep(0.35, 1.15, near[at])
			else:
				shape[at] = 0.0
	_soften_ledges()
	for iz in range(relief_size.y):
		for ix in range(relief_size.x):
			var at: int = iz * relief_size.x + ix
			var p: Vector2 = relief_origin + Vector2(ix, iz) * RELIEF_CELL
			relief[at] += EDGE_BANK.y * smoothstep(EDGE_BANK.x, 0.0, get_edge_distance(p))


## Where two lanes at different heights run close together, the grass between them would have a ledge that can tip a car.
## Smooths the grass around any such place. The lanes keep their shape.
func _soften_ledges() -> void:
	var row: int = relief_size.x
	var todo := {}
	for iz in range(3, relief_size.y - 3):
		for ix in range(3, row - 3):
			var at: int = iz * row + ix
			if rough[at] == 0.0 or max(absf(relief[at + 1] - relief[at]), absf(relief[at + row] - relief[at])) < LEDGE_SLOPE * RELIEF_CELL:
				continue
			for dz in range(-3, 4):
				for dx in range(-3, 4):
					if rough[at + dz * row + dx] > 0.0:
						todo[at + dz * row + dx] = true
	for _pass in range(30):
		for at in todo:
			relief[at] = 0.2 * (relief[at] + relief[at - 1] + relief[at + 1] + relief[at - row] + relief[at + row])


## Height of the jumps and bumps at a distance along the lane.
static func _bump_height(jumps: Array, bumps: Array, s: float) -> float:
	var h: float = 0.0
	for b in bumps:
		var off: float = s - b[0]
		off /= b[1] if off < 0.0 else b[2]
		if absf(off) < 1.0:
			h += float(b[3]) * pow(cos(off * PI * 0.5), 2.0)
	for j in jumps: # Averaged over a short length, so that the lip is a tight curve and not an edge
		for k in range(5):
			h += 0.2 * _jump_height(j, s - j[0] + (k - 2) * JUMP_LIP / 5.0)
	return h


## A ramp that gets steeper up to its lip, a top that falls away gently, and a ramp down to land on.
static func _jump_height(j: Array, s: float) -> float:
	var top_end: float = float(j[2]) - JUMP_TOP_FALL * float(j[3])
	if s <= -j[1] or s >= j[3] + j[4]:
		return 0.0
	if s < 0.0:
		return float(j[2]) * pow(1.0 + s / float(j[1]), JUMP_CURVE)
	if s < j[3]:
		return float(j[2]) - JUMP_TOP_FALL * s
	# An even slope to land on, rounded off over the first and last fifth
	var t: float = (s - j[3]) / float(j[4])
	var dropped: float = (t - 0.1) / 0.8
	if t < 0.2:
		dropped = t * t / 0.32
	elif t > 0.8:
		dropped = 1.0 - (1.0 - t) * (1.0 - t) / 0.32
	return top_end * (1.0 - dropped)


## How far inside the boundary a point is.
func get_edge_distance(p: Vector2) -> float:
	var in_x: float = half_width - absf(p.x)
	var in_z: float = half_depth - absf(p.y)
	return min(min(in_x, in_z), (in_x + in_z - corner_chamfer) * 0.7071)


## Height of the ground, also setting ground_normal, ground_drag and ground_rough.
func _query_relief(x: float, z: float) -> float:
	var gx: float = clamp((x - relief_origin.x) / RELIEF_CELL, 0.0, relief_size.x - 1.001)
	var gz: float = clamp((z - relief_origin.y) / RELIEF_CELL, 0.0, relief_size.y - 1.001)
	var ix: int = int(gx)
	var iz: int = int(gz)
	gx -= ix
	gz -= iz
	var at: int = iz * relief_size.x + ix
	var below: int = at + relief_size.x
	var a: float = relief[at]
	var b: float = relief[at + 1]
	var c: float = relief[below]
	var d: float = relief[below + 1]
	var near_edge: float = a + (b - a) * gx
	var far_edge: float = c + (d - c) * gx
	a = b - a + (d - c - b + a) * gz # Rise across the cell along x
	var ra: float = rough[at]
	var rc: float = rough[below]
	ra += (rough[at + 1] - ra) * gx
	rc += (rough[below + 1] - rc) * gx
	ground_rough = ra + (rc - ra) * gz
	ground_drag = ROUGH_DRAG * ground_rough
	_wheel_grip = 1.0 - (1.0 - ROUGH_GRIP) * ground_rough
	var ripple: float = RIPPLE.x + (RIPPLE.y - RIPPLE.x) * ground_rough
	var phase: float = x * 5.1 + z * 3.7
	var cross: float = x * 2.9 - z * 4.6
	var rise: float = ripple * cos(phase)
	var rise_2: float = ripple * cos(cross)
	ground_normal = Vector3(-a / RELIEF_CELL - rise * 5.1 - rise_2 * 2.9, 1.0, -(far_edge - near_edge) / RELIEF_CELL - rise * 3.7 + rise_2 * 4.6).normalized()
	return near_edge + (far_edge - near_edge) * gz + ripple * (sin(phase) + sin(cross))


## Ground height for drawing, 0 on a flat track.
func get_drawn_height(p: Vector2) -> float:
	return _query_relief(p.x, p.y) if has_relief else 0.0


## Stands the car on the ground at (x, z), square to the slope.
func place_car(state: VehicleState, x: float, z: float, yaw: float, cg_height_m: float) -> void:
	state.reset(Vector3(x, 0.0, z), yaw, cg_height_m)
	if not has_relief:
		return
	var basis := Basis(state.orientation)
	var feet: Array[Vector3] = []
	for corner in [Vector3(-0.08, 0.0, -0.12), Vector3(0.08, 0.0, -0.12), Vector3(-0.08, 0.0, 0.12), Vector3(0.08, 0.0, 0.12)]:
		var foot: Vector3 = basis * corner + Vector3(x, 0.0, z)
		foot.y = _query_relief(foot.x, foot.z)
		feet.append(foot)
	var up: Vector3 = (feet[1] + feet[3] - feet[0] - feet[2]).cross(feet[0] + feet[1] - feet[2] - feet[3]).normalized()
	var middle: Vector3 = (feet[0] + feet[1] + feet[2] + feet[3]) * 0.25
	var twist: float = 0.0 # Clear of the highest corner, so that no wheel starts pressed into the ground
	for foot in feet:
		twist = max(twist, (foot - middle).dot(up))
	state.position = middle + up * (cg_height_m + twist)
	state.orientation = (Quaternion(Vector3.UP, up) * state.orientation).normalized()
	for i in range(4):
		state.wheel_prev_dist[i] = 0.0 # The dampers start at rest
	state.update_render_pose(0.0)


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
	return has_relief or _near_edge or not _active_discs.is_empty()


func get_active_wall_points() -> PackedVector2Array:
	return _active_points


func has_active_walls() -> bool:
	return _near_bounds or not _active_walls.is_empty()


func get_ground_height(x: float, z: float) -> float:
	if has_relief:
		return _query_relief(x, z)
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
	if has_relief or _near_edge:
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
