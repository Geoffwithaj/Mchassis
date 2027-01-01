class_name OutdoorScene
extends RefCounted

## Everything round an outdoor track: ground, sky, trees, fence, tents and vans. Seeded, so it is the same every time.
## Only for looks. The car drives on TrackData.

const TREE_KINDS: Array = [ # Place on the sheet (see tools/make_outdoor_photos.py), height (m), width as a share of it
	[Rect2(0.002, 0.004, 0.121, 0.992), 13.0, 0.345], [Rect2(0.127, 0.004, 0.121, 0.992), 12.0, 0.394], # Tall firs
	[Rect2(0.252, 0.004, 0.121, 0.992), 7.5, 0.565], [Rect2(0.377, 0.004, 0.121, 0.992), 6.5, 0.547], # Young ones
	[Rect2(0.502, 0.004, 0.246, 0.492), 7.5, 1.254], [Rect2(0.502, 0.504, 0.246, 0.492), 8.0, 0.984], # Leafy trees
	[Rect2(0.752, 0.004, 0.121, 0.492), 1.7, 0.773], [Rect2(0.752, 0.504, 0.121, 0.492), 1.4, 0.899], # Bushes
	[Rect2(0.877, 0.004, 0.121, 0.242), 0.1, 2.7], [Rect2(0.877, 0.254, 0.121, 0.242), 0.1, 2.7], # Long grass
	[Rect2(0.877, 0.504, 0.121, 0.242), 0.1, 2.7], [Rect2(0.877, 0.754, 0.121, 0.242), 0.1, 2.7],
]
const GROUND_SHADER := preload("res://src/render/ground.gdshader")
const FOLIAGE_SHADER := preload("res://src/render/foliage.gdshader")
const REACH := 52.0       # Distance to the painted horizon (m), more round a large track
const EYE := 1.5          # The picture was made to be seen from here
const SKY_HEIGHT := 25.0  # Of the picture. Above that its top edge is drawn out
const FOOT_LINE := -0.6
const NAVY := Color(0.10, 0.20, 0.36)
const ORANGE := Color(1.0, 0.45, 0.10)
const WHITE := Color(0.93, 0.93, 0.91)

var _reach: float = REACH
var _track: TrackData
var _root: Node3D
var _parts: VenueMesh     # Plain painted things
var _props: VenueMesh     # Pit tables and what is on them
var _shadows: VenueMesh
var _rng := RandomNumberGenerator.new()


func build(track: TrackData, root: Node3D, parts: VenueMesh, props: VenueMesh, shadows: VenueMesh, surface: Dictionary) -> void:
	_track = track
	_root = root
	_parts = parts
	_props = props
	_shadows = shadows
	_rng.seed = 11
	_reach = maxf(REACH, track.half_width + 45.0)
	_add_ground(surface)
	_add_sky()
	_add_fence()
	_add_paddock()
	_add_trees()


# --- Ground ---

## Where the outdoor scene is cut into tiles: three across the lot, and the paddock, far half and near half.
static func cuts_for(track: TrackData) -> Array:
	return [PackedFloat32Array([-track.half_width / 3.0, track.half_width / 3.0]), PackedFloat32Array([-track.half_depth - 1.0, 0.0])]


func _add_ground(surface: Dictionary) -> void:
	var mesh := GroundMesh.new()
	var half := Vector2(_track.half_width + 0.5, _track.half_depth + 0.5)
	var from: Vector2 = -half
	var to: Vector2 = half
	var level: float = -0.015 # Under the asphalt
	if _track.has_relief:
		_add_lot(mesh)
		from = _track.relief_origin
		to = from + Vector2(_track.relief_size - Vector2i.ONE) * TrackData.RELIEF_CELL
		level = 0.0

	# Wider and wider cells out to the horizon, round the lot
	var xs: Array = _steps_out(from.x, to.x)
	var zs: Array = _steps_out(from.y, to.y)
	var first: int = mesh.get_count()
	for z in zs:
		for x in xs:
			var p := Vector2(x, z)
			var haze: float = 0.95 * smoothstep(0.23, 1.0, p.length() / _reach)
			mesh.point(Vector3(x, level, z), _light(Vector3.UP), _grass_at(p), 0.0, haze, Vector2.ZERO)
	for j in range(zs.size() - 1):
		for i in range(xs.size() - 1):
			if _track.has_relief and xs[i] >= from.x - 0.01 and xs[i + 1] <= to.x + 0.01 and zs[j] >= from.y - 0.01 and zs[j + 1] <= to.y + 0.01:
				continue
			mesh.cell(first + j * xs.size() + i, xs.size())

	var mat := ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	mat.render_priority = 5 # After the walls and props that cover it
	mat.set_shader_parameter("ground", load(TrackBuilder.TEXTURES % "ground"))
	mat.set_shader_parameter("wear", load(TrackBuilder.TEXTURES % "grime"))
	mat.set_shader_parameter("dirt", _vec(surface["surface_color"]) if _track.has_relief else Vector3(0.46, 0.38, 0.28))
	mat.set_shader_parameter("grass", _vec(surface["infield_color"]))
	mesh.commit(_root, mat, cuts_for(_track))


## The lot itself, one point per cell of its height map.
func _add_lot(mesh: GroundMesh) -> void:
	var size: Vector2i = _track.relief_size
	var near_wall: PackedFloat32Array = _spread_walls(size)
	var across: PackedFloat32Array = _measure_across(size)
	var row: int = size.x
	for iz in range(size.y):
		for ix in range(row):
			var at: int = iz * row + ix
			var p: Vector2 = _track.relief_origin + Vector2(ix, iz) * TrackData.RELIEF_CELL
			var dx: float = _track.relief[mini(ix + 1, row - 1) + iz * row] - _track.relief[maxi(ix - 1, 0) + iz * row]
			var dz: float = _track.relief[ix + mini(iz + 1, size.y - 1) * row] - _track.relief[ix + maxi(iz - 1, 0) * row]
			var n := Vector3(-dx * 4.5, TrackData.RELIEF_CELL * 2.0, -dz * 4.5).normalized() # Lit as if steeper, so slopes show
			var light: float = _light(n) * (1.0 + clamp((_track.shape[at] - 0.06) * 2.0, 0.0, 0.32)) # Dry, pale crest
			mesh.point(Vector3(p.x, _track.relief[at], p.y), light, max(_track.rough[at], _grass_at(p)) * (1.0 - 0.42 * near_wall[at] * (0.3 + 0.7 * fposmod(sin(at * 12.9898) * 43758.5, 1.0))), _track.worn[at], 0.0, Vector2(across[at], near_wall[at]))
	mesh.grid(0, size.x, size.y)


static func _vec(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])


## 1 on open grass, less where feet and cars have worn it away.
func _grass_at(p: Vector2) -> float:
	var out: float = -_track.get_edge_distance(p)
	var grass: float = smoothstep(0.0, 1.5, out) if _track.has_relief else 1.0
	var paddock: float = maxf(absf(p.x + 0.5) - 11.5, absf(p.y + _track.half_depth + 9.0) - 3.4) # Trodden ground round the tents
	grass = minf(grass, lerpf(0.42, 1.0, smoothstep(-1.0, 1.6, paddock)))
	var stand: float = p.distance_to(Vector2(_track.rostrum_pos.x, _track.rostrum_pos.z + 0.8)) - 3.6
	return minf(grass, lerpf(0.35, 1.0, smoothstep(-1.0, 1.4, stand)))


func _steps_out(from: float, to: float) -> Array:
	var out: Array = []
	var inside: int = 17 if _track.has_relief else ceili((to - from) / 3.0)
	for i in range(inside + 1):
		out.append(lerpf(from, to, float(i) / inside))
	var step: float = 0.7
	while out[-1] < _reach:
		out.append(out[-1] + step)
		out.push_front(out[0] - step)
		step *= 1.22
	return out


## How close the nearest wall is at each point of the map: loose dirt gathers there.
func _spread_walls(size: Vector2i) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(size.x * size.y)
	var cell: float = TrackData.RELIEF_CELL
	for w in _track.wall_segments:
		var a: Vector2 = w["a"]
		var b: Vector2 = w["b"]
		var from := Vector2i(((a.min(b) - _track.relief_origin) / cell - Vector2(2, 2)).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		var to := Vector2i(((a.max(b) - _track.relief_origin) / cell + Vector2(2, 2)).ceil()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
		for iz in range(from.y, to.y + 1):
			for ix in range(from.x, to.x + 1):
				var p: Vector2 = _track.relief_origin + Vector2(ix, iz) * cell
				var d: float = Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p)
				if d < 0.5:
					out[iz * size.x + ix] = maxf(out[iz * size.x + ix], 1.0 - d / 0.5)
	return out


## Sideways distance from the racing line at each point near it, for the grooves.
func _measure_across(size: Vector2i) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var best := PackedFloat32Array()
	out.resize(size.x * size.y)
	best.resize(size.x * size.y)
	best.fill(INF)
	var line: PackedVector2Array = _track.centre_line
	for i in range(line.size()):
		var a: Vector2 = line[i]
		var along: Vector2 = (line[(i + 1) % line.size()] - a).normalized()
		var at := Vector2i(((a - _track.relief_origin) / TrackData.RELIEF_CELL).round())
		for iz in range(maxi(at.y - 5, 0), mini(at.y + 6, size.y)):
			for ix in range(maxi(at.x - 5, 0), mini(at.x + 6, size.x)):
				var off: Vector2 = _track.relief_origin + Vector2(ix, iz) * TrackData.RELIEF_CELL - a
				var k: int = iz * size.x + ix
				if off.length_squared() < best[k]:
					best[k] = off.length_squared()
					out[k] = along.cross(off)
	return out


static func _light(n: Vector3) -> float:
	return pow(VenueMesh.new().light_at(Vector3.ZERO, n), 1.0 / 2.2)


# --- Sky ---

func _add_sky() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: int = 24
	for half in range(2): # Two rows of the picture, half a turn each
		for ring in range(3): # Wall, then a lid that closes in the colour of its top edge
			for i in range(sides + 1):
				var a: float = PI * (float(i) / sides + half)
				var r: float = _reach * [1.0, 1.0, 0.0][ring]
				st.set_uv(Vector2(clampf(float(i) / sides, 0.0002, 0.9998), half * 0.5 + [0.499, 0.001, 0.001][ring]))
				st.add_vertex(Vector3(cos(a) * r, EYE + ([FOOT_LINE, SKY_HEIGHT, SKY_HEIGHT + 20.0][ring] - EYE) * _reach / REACH, sin(a) * r))
		for ring in range(2):
			for i in range(sides):
				var a: int = (half * 3 + ring) * (sides + 1) + i
				for k in [a, a + 1, a + sides + 2, a, a + sides + 2, a + sides + 1]:
					st.add_index(k)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/render/sky.gdshader")
	mat.set_shader_parameter("tex", load(TrackBuilder.TEXTURES % "sky"))
	mat.render_priority = 20 # Last, so only the part that shows is painted
	_show(st, mat)


func _show(st: SurfaceTool, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_root.add_child(m)


# --- Trees ---

func _add_trees() -> void:
	var cards: Array = []
	var spots: Array[Vector3] = [] # x, z and room taken
	for _i in range(400): # Stands of firs with a few leafy trees and bushes at their edge
		if cards.size() >= 78:
			break
		var a: float = _rng.randf() * TAU
		var middle := Vector2(cos(a), sin(a)) * _rng.randf_range(21.0, 44.0) * _reach / REACH
		var firs: bool = _rng.randf() < 0.72
		for _k in range(_rng.randi_range(3, 9) if firs else _rng.randi_range(1, 3)):
			var p: Vector2 = middle + Vector2(_rng.randfn(), _rng.randfn()) * 2.4
			var kind: int = _rng.randi_range(0, 3) if firs else _rng.randi_range(4, 7)
			if firs and _rng.randf() < 0.14:
				kind = _rng.randi_range(6, 7)
			var tall: float = TREE_KINDS[kind][1] * _rng.randf_range(0.8, 1.2)
			var room: float = tall * TREE_KINDS[kind][2] * 0.3
			if not _is_free(p, room) or spots.any(func(s): return Vector2(s.x, s.y).distance_to(p) < s.z + room):
				continue
			spots.append(Vector3(p.x, p.y, room))
			cards.append([p, tall, kind, _rng.randf_range(0.82, 1.08), _rng.randf() < 0.5])
			if p.length() < _reach * 0.65: # Further off, shade does not show
				var spread: float = room * 2.0
				_shadows.shadow_rect(Vector3(p.x - spread * 0.6, 0.004, p.y - spread * 0.6), Vector2(spread, spread), spread * 0.8, 0.75)
	cards.sort_custom(func(a, b): return a[0].length() < b[0].length()) # Nearest first, so trees hidden behind others are not painted
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in cards:
		_add_card(st, c[0], c[1], c[2], c[3], c[4])
	_add_long_grass(st)
	var mat := ShaderMaterial.new()
	mat.shader = FOLIAGE_SHADER
	mat.set_shader_parameter("tex", load(TrackBuilder.TEXTURES % "trees"))
	mat.render_priority = 10
	_show(st, mat)


## Tufts where the mower does not reach: along the walls and the fence, and here and there further out.
func _add_long_grass(st: SurfaceTool) -> void:
	if _track.has_relief:
		for w in _track.wall_segments:
			var a: Vector2 = w["a"]
			var b: Vector2 = w["b"]
			var side: Vector2 = (b - a).normalized().orthogonal()
			for _k in range(roundi(a.distance_to(b) * 2.2 + _rng.randf() - 0.5)):
				var p: Vector2 = a.lerp(b, _rng.randf()) + side * (0.075 + absf(_rng.randfn()) * 0.05) * (1.0 if _rng.randf() < 0.5 else -1.0)
				var clear: bool = _track.get_edge_distance(p) < -0.08 or _grows_at(p)
				if clear:
					_add_tuft(st, p, _rng.randf_range(0.05, 0.10), _track.get_drawn_height(p))
	else: # Beside the tarmac
		var line: Array = Array(_track.centre_line)
		var sides: PackedVector2Array = VenueMesh.mitres(line, true)
		for _i in range(260):
			var k: int = _rng.randi() % line.size()
			var way: float = -1.0 if _rng.randf() < 0.5 else 1.0
			var off: float = _track.lane_half_width + TrackData.KERB_WIDTH + 0.10 + absf(_rng.randfn()) * 0.25
			_add_tuft(st, line[k].lerp(line[(k + 1) % line.size()], _rng.randf()) + sides[k] * way * off, _rng.randf_range(0.05, 0.10), 0.0)
	var x: float = _track.half_width + 1.9
	var z: float = _track.half_depth + 1.7
	for _i in range(90):
		var along: float = _rng.randf_range(-1.0, 1.0)
		var off: float = _rng.randfn() * 0.12
		var p: Vector2 = [Vector2(-x + off, along * z), Vector2(x + off, along * z), Vector2(along * x, -z + off)][_rng.randi() % 3]
		_add_tuft(st, p, _rng.randf_range(0.10, 0.24), 0.0)
	for _i in range(90):
		var a: float = _rng.randf() * TAU
		var p: Vector2 = Vector2(cos(a), sin(a)) * _rng.randf_range(10.0, 27.0)
		if _is_free(p, -2.0):
			_add_tuft(st, p, _rng.randf_range(0.12, 0.34), 0.0)


func _grows_at(p: Vector2) -> bool:
	var at := Vector2i(((p - _track.relief_origin) / TrackData.RELIEF_CELL).round())
	if at.x < 0 or at.y < 0 or at.x >= _track.relief_size.x or at.y >= _track.relief_size.y:
		return false
	return _track.rough[at.y * _track.relief_size.x + at.x] > 0.8


func _add_tuft(st: SurfaceTool, p: Vector2, tall: float, y: float) -> void:
	_add_card(st, p, tall, _rng.randi_range(8, 11), _rng.randf_range(0.85, 1.10), _rng.randf() < 0.5, y - 0.008)


func _is_free(p: Vector2, room: float) -> bool:
	if p.length() > _reach - 4.0:
		return false
	if absf(p.x) < _track.half_width + 5.0 + room and absf(p.y) < _track.half_depth + 4.0 + room:
		return false
	if absf(p.x) < 14.0 + room and p.y < 0.0 and p.y > -_track.half_depth - 16.5 - room: # Paddock
		return false
	return p.y < 0.0 or absf(p.x) > 7.0 + room or p.y > 20.0 # Way to the stand


func _add_card(st: SurfaceTool, p: Vector2, tall: float, kind: int, light: float, mirror: bool, y: float = -0.05) -> void:
	var on_sheet: Rect2 = TREE_KINDS[kind][0]
	var half: float = tall * TREE_KINDS[kind][2] * 0.5
	var c := Color(light, light, light) / 1.6
	for k in [0, 1, 2, 0, 2, 3]:
		var corner := Vector2([-1, 1, 1, -1][k], [0, 0, 1, 1][k])
		st.set_color(c)
		st.set_uv(on_sheet.position + on_sheet.size * Vector2(0.5 + corner.x * (-0.5 if mirror else 0.5), 1.0 - corner.y))
		st.set_uv2(Vector2(corner.x * half, corner.y * tall))
		st.add_vertex(Vector3(p.x, y, p.y))


# --- Fence, tents and vans ---

## Post-and-rail fence on the three sides away from the stand. Low, so it never hides a car.
func _add_fence() -> void:
	var x: float = _track.half_width + 1.9
	var z: float = _track.half_depth + 1.7
	var wood := Color(0.62, 0.52, 0.40)
	_props.strip = PitProps.WOOD
	for side in [[Vector2(-x, 5.0), Vector2(-x, -z)], [Vector2(-x, -z), Vector2(x, -z)], [Vector2(x, -z), Vector2(x, 5.0)]]:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var posts: int = roundi(a.distance_to(b) / 2.4)
		var yaw: float = atan2(b.x - a.x, b.y - a.y)
		for i in range(posts + 1):
			var p: Vector2 = a.lerp(b, float(i) / posts)
			_props.taper(Vector3(p.x, 0, p.y), Vector2(0.10, 0.10), Vector2(0.09, 0.09), 0.78, wood * _rng.randf_range(0.85, 1.05), yaw + _rng.randf_range(-0.1, 0.1))
			_shadows.shadow_rect(Vector3(p.x - 0.05, 0.004, p.y - 0.05), Vector2(0.12, 0.12), 0.14)
			if i < posts:
				var q: Vector2 = a.lerp(b, float(i + 1) / posts)
				for y in [0.66, 0.36]:
					_props.box(Vector3(0.03, 0.10, p.distance_to(q)), Vector3((p.x + q.x) * 0.5, y + _rng.randf_range(-0.015, 0.015), (p.y + q.y) * 0.5), wood * _rng.randf_range(0.90, 1.10), yaw)
	_props.strip = -1


## Pit tents in a row behind the far fence, with the vans that brought them.
func _add_paddock() -> void:
	var z: float = -_track.half_depth - 8.2 # Far enough back to stay clear of the lap box and buttons
	_props.plain = true # Always seen from far away
	var props := PitProps.new(_props, _shadows, 5)
	var roofs: Array = [[NAVY, WHITE], [WHITE, ORANGE], [ORANGE, WHITE], [NAVY, ORANGE], [Color(0.55, 0.08, 0.10), WHITE]]
	var x: float = -9.4
	for i in range(roofs.size()):
		_add_tent(Vector3(x, 0, z + _rng.randf_range(-0.25, 0.25)), roofs[i][0], roofs[i][1], _rng.randf_range(-0.06, 0.06), props)
		x += 4.3 + (0.9 if i == 2 else 0.0)
	var vans: Array = [[-10.6, Color(0.76, 0.77, 0.78), true], [-5.6, Color(0.16, 0.24, 0.38), false], [0.6, Color(0.52, 0.12, 0.10), false], [5.9, Color(0.78, 0.77, 0.74), true], [11.0, Color(0.42, 0.46, 0.48), false]]
	for v in vans:
		_add_van(Vector3(v[0], 0, -_track.half_depth - 13.0 + _rng.randf_range(-0.5, 0.5)), PI * 0.5 + _rng.randf_range(-0.12, 0.12) + (PI if _rng.randf() < 0.4 else 0.0), v[1], v[2])


func _add_tent(o: Vector3, roof: Color, trim: Color, yaw: float, props: PitProps) -> void:
	var b := Basis(Vector3.UP, yaw)
	var h: float = 1.45
	for x in [-h, h]:
		for z in [-h, h]:
			_parts.box(Vector3(0.05, 2.05, 0.05), o + b * Vector3(x, 1.025, z), Color(0.70, 0.71, 0.73), yaw)
			_parts.box(Vector3(0.12, 0.02, 0.12), o + b * Vector3(x, 0.01, z), Color(0.45, 0.46, 0.48), yaw)
	_props.strip = PitProps.FABRIC
	for turn in range(4):
		var side: Basis = b * Basis(Vector3.UP, turn * PI * 0.5)
		# The cloth hangs between the peak and the corners, and droops a little between two legs
		var cloth: Array = []
		for level in [[1.56, 2.27, 0.05], [1.18, 2.40, 0.04], [0.74, 2.60, 0.02], [0.34, 2.86, 0.0], [0.05, 3.12, 0.0]]:
			var row: Array[Vector3] = []
			for x in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				row.append(o + side * Vector3(x * level[0], level[1] - level[2] * (1.0 - x * x), level[0]))
			cloth.append(row)
		_props.skin(cloth, roof * 1.1, 0.5)
		var hem: Array = []
		for level in [[2.06, 0.05], [2.27, 0.05]]:
			var row: Array[Vector3] = []
			for x in [-1.0, -0.5, 0.0, 0.5, 1.0]:
				row.append(o + side * Vector3(x * 1.56, level[0] - level[1] * (1.0 - x * x), 1.57))
			hem.append(row)
		_props.skin(hem, trim * 1.05, 0.5)
	_props.strip = -1
	_parts.box(Vector3(2.9, 0.02, 2.9), o + Vector3(0, 2.12, 0), roof * 0.42, yaw)
	_shadows.shadow_rect(o + Vector3(-0.35, 0.004, -0.35), Vector2(2.5, 2.5), 0.7, 0.85)
	props.add_table(o + b * Vector3(0, 0, 0.75), yaw, _rng.randi_range(4, 6))
	props.add_chair(o + b * Vector3(_rng.randf_range(-0.6, 0.6), 0, -0.05), yaw + _rng.randf_range(-0.4, 0.4), _rng.randf() < 0.5)


## Outline of a van seen from above and from the side: distance from its middle, top, half width.
const VAN_SHAPE: Array = [[-2.52, 0.78, 0.74], [-2.46, 0.92, 0.86], [-2.25, 1.03, 0.93], [-1.75, 1.14, 0.96], [-1.05, 0.90, 0.97], [-0.72, 1.0, 0.97], [1.0, 1.0, 0.97], [2.20, 0.99, 0.96], [2.42, 0.95, 0.93], [2.50, 0.90, 0.88]]


const VAN_SHADE: Array = [0.42, 0.62, 0.80, 0.94, 1.0, 1.04, 1.04, 1.04, 1.04, 1.0, 0.94, 0.80, 0.62, 0.42] # Darker towards the ground


## Van or people carrier pointing along its own -Z. No particular make.
func _add_van(o: Vector3, yaw: float, paint: Color, tall: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	var top: float = 2.45 if tall else 1.80
	var rows: Array = []
	for k in range(VAN_SHAPE.size()):
		rows.append(_van_ring(o, b, k, top))
	_parts.skin(rows, paint, 1.0, VAN_SHADE)
	for end in [0, VAN_SHAPE.size() - 1]:
		_parts.fan(rows[end], b * Vector3(0, 0, -1.0 if end == 0 else 1.0), paint * 0.92)
	var glass := Color(0.10, 0.13, 0.17)
	var bright := Color(0.34, 0.42, 0.50) # Sky in the upper half of the windows
	for way in [-1.0, 1.0]:
		var n: Vector3 = b * Vector3(way, 0, 0)
		var spans: Array = [[-1.0, -0.12]] if tall else [[-1.0, -0.12], [-0.02, 1.02], [1.12, 2.20]]
		for w in spans:
			var low: float = 1.16
			var high: float = top - 0.24
			var lean: float = 0.10 * (high - low) / (top - 1.2)
			var front: float = 0.42 if w[0] < -0.9 else 0.0 # Follows the windscreen
			var panes: Array = []
			for y in [0.0, 0.5, 1.0]:
				var a: Vector3 = o + b * Vector3(way * (0.985 - lean * y), lerpf(low, high, y), w[0] - front * (1.0 - y))
				var c: Vector3 = o + b * Vector3(way * (0.985 - lean * y), lerpf(low, high, y), w[1])
				panes.append([a, c] if way < 0.0 else [c, a])
			_parts.skin([panes[0], panes[1]], glass)
			_parts.skin([panes[1], panes[2]], glass.lerp(bright, 0.55))
		for z in [-1.55, 1.55]:
			_parts.disc(o + b * Vector3(way * 0.972, 0.38, z), n, 0.43, Color(0.05, 0.05, 0.06))
			_parts.disc(o + b * Vector3(way * 0.985, 0.33, z), n, 0.33, Color(0.10, 0.10, 0.11))
			_parts.disc(o + b * Vector3(way * 0.995, 0.33, z), n, 0.21, Color(0.55, 0.56, 0.58))
			_parts.disc(o + b * Vector3(way * 1.0, 0.33, z), n, 0.09, Color(0.22, 0.22, 0.24))
		_parts.box(Vector3(0.30, 0.17, 0.05), o + b * Vector3(way * 0.62, 0.80, -2.52), Color(0.90, 0.91, 0.90), yaw)
		_parts.box(Vector3(0.10, 0.50, 0.04), o + b * Vector3(way * 0.80, 1.10, 2.50), Color(0.55, 0.07, 0.06), yaw)
		_parts.box(Vector3(0.10, 0.18, 0.14), o + b * Vector3(way * 1.08, 1.24, -1.32), paint * 0.45, yaw)
	_parts.box(Vector3(0.80, 0.16, 0.04), o + b * Vector3(0, 0.78, -2.53), Color(0.09, 0.09, 0.10), yaw)
	_parts.box(Vector3(1.66, 0.20, 0.12), o + b * Vector3(0, 0.48, -2.50), Color(0.13, 0.13, 0.14), yaw)
	_parts.box(Vector3(1.72, 0.20, 0.12), o + b * Vector3(0, 0.48, 2.48), Color(0.13, 0.13, 0.14), yaw)
	var lower: Vector3 = Vector3(0, 1.20, -1.74)
	var upper: Vector3 = Vector3(0, top * 0.90 + 0.10, -0.98)
	for half in range(2): # Windscreen
		var from: Vector3 = lower.lerp(upper, half * 0.5)
		var to: Vector3 = lower.lerp(upper, half * 0.5 + 0.5)
		_parts.skin([[o + b * (from + Vector3(0.80, 0, 0)), o + b * (from - Vector3(0.80, 0, 0))], [o + b * (to + Vector3(0.74, 0, 0)), o + b * (to - Vector3(0.74, 0, 0))]], glass if half == 0 else glass.lerp(bright, 0.6))
	_parts.quad(o + b * Vector3(-0.70, 1.25, 2.515), b * Vector3(1.40, 0, 0), Vector3(0, top - 1.62, 0), b * Vector3.BACK, glass.lerp(bright, 0.3))
	_shadows.shadow_rect(o + Vector3(-0.2, 0.004, -0.2), (Vector2(4.6, 1.6) if absf(sin(yaw)) > 0.7 else Vector2(1.6, 4.6)), 0.6)


func _van_ring(o: Vector3, b: Basis, k: int, top: float) -> Array:
	var roof: float = VAN_SHAPE[k][1] * (top if k > 3 else 1.0)
	var w: float = VAN_SHAPE[k][2]
	var cabin: float = 1.0 if k > 3 else 0.0
	var half: Array[Vector2] = [Vector2(w * 0.93, 0.28), Vector2(w, 0.42), Vector2(w * 1.005, minf(0.80, roof - 0.12)), Vector2(w, minf(1.12, roof - 0.07)),
		Vector2(w * (0.96 - 0.055 * cabin), roof - 0.05 - 0.13 * cabin), Vector2(w * 0.80, roof - 0.01), Vector2(w * 0.4, roof + 0.012)]
	var out: Array = []
	for p in half:
		out.append(o + b * Vector3(p.x, p.y, VAN_SHAPE[k][0]))
	for i in range(half.size() - 1, -1, -1):
		out.append(o + b * Vector3(-half[i].x, half[i].y, VAN_SHAPE[k][0]))
	return out


## The ground's own vertices: see ground.gdshader.
class GroundMesh:
	var _at := PackedVector3Array()
	var _uv := PackedVector2Array()
	var _uv2 := PackedVector2Array()
	var _color := PackedColorArray()
	var _index := PackedInt32Array()

	func point(p: Vector3, light: float, grass: float, worn: float, haze: float, extra: Vector2) -> void:
		_at.append(p)
		_uv.append(Vector2(p.x, p.z))
		_uv2.append(extra)
		_color.append(Color(light / 1.6, grass, worn, haze))

	func get_count() -> int:
		return _at.size()

	func cell(a: int, row: int) -> void:
		_index.append_array([a, a + 1, a + row + 1, a, a + row + 1, a + row])

	func grid(first: int, columns: int, rows: int) -> void:
		for iz in range(rows - 1):
			for ix in range(columns - 1):
				cell(first + iz * columns + ix, columns)

	func commit(parent: Node3D, material: Material, cuts: Array) -> void:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _at
		arrays[Mesh.ARRAY_TEX_UV] = _uv
		arrays[Mesh.ARRAY_TEX_UV2] = _uv2
		arrays[Mesh.ARRAY_COLOR] = _color
		arrays[Mesh.ARRAY_INDEX] = _index
		for tile in VenueMesh.cut(arrays, cuts):
			VenueMesh.show(parent, tile, material)
