class_name OutdoorScene
extends RefCounted

## Everything round an outdoor track: ground, sky, trees, fence, tents and vans. Seeded, so it is the same every time.
## Only for looks. The car drives on TrackData.

const TREE_TOPS: Array[float] = [0.98, 0.92, 0.86, 0.80, 0.93, 0.93, 0.38, 0.36] # How much of its picture each kind fills, from the foot
const GROUND_SHADER := preload("res://src/render/ground.gdshader")
const FOLIAGE_SHADER := preload("res://src/render/foliage.gdshader")
const REACH := 52.0       # Distance to the painted horizon (m)
const SKY_HEIGHT := 44.0
const FOOT_LINE := -0.6
const NAVY := Color(0.10, 0.20, 0.36)
const ORANGE := Color(1.0, 0.45, 0.10)
const WHITE := Color(0.93, 0.93, 0.91)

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
	_add_ground(surface)
	_add_sky()
	_add_fence()
	_add_paddock()
	_add_trees()


# --- Ground ---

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
			var haze: float = 0.62 * smoothstep(16.0, REACH, p.length())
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
	mesh.commit(_root, mat)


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
			mesh.point(Vector3(p.x, _track.relief[at], p.y), light, max(_track.rough[at], _grass_at(p)), _track.worn[at], 0.0, Vector2(across[at], near_wall[at]))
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


static func _steps_out(from: float, to: float) -> Array:
	var out: Array = []
	for i in range(18):
		out.append(lerpf(from, to, i / 17.0))
	var step: float = 0.7
	while out[-1] < REACH:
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
	var sides: int = 40
	for ring in range(3): # Wall, then a lid that closes in the colour of its top edge
		for i in range(sides + 1):
			var a: float = TAU * i / sides
			var r: float = REACH * [1.0, 1.0, 0.0][ring]
			st.set_uv(Vector2(float(i) / sides, [1.0, 0.003, 0.002][ring]))
			st.set_color(Color.WHITE * 0.8)
			st.add_vertex(Vector3(cos(a) * r, [FOOT_LINE, SKY_HEIGHT, SKY_HEIGHT + 14.0][ring], sin(a) * r))
	for ring in range(2):
		for i in range(sides):
			var a: int = ring * (sides + 1) + i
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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var clear := Vector2(_track.half_width + 5.0, _track.half_depth + 4.0)
	var spots: Array[Vector3] = [] # x, z and size
	var cards: Array = []
	for _i in range(900):
		if spots.size() >= 125:
			break
		var a: float = _rng.randf() * TAU
		var far: float = _rng.randf_range(17.0, 47.0)
		var p := Vector2(cos(a), sin(a)) * far
		var bush: bool = _rng.randf() < 0.30
		if absf(p.x) < clear.x + (0.0 if bush else 2.0) and absf(p.y) < clear.y + (0.0 if bush else 2.0):
			continue
		if absf(p.x) < 14.0 and p.y < 0.0 and p.y > -_track.half_depth - 16.5: # Paddock
			continue
		if p.y > 0.0 and absf(p.x) < 7.0 and p.y < 20.0: # Way to the stand
			continue
		var tall: float = _rng.randf_range(0.7, 1.5) if bush else _rng.randf_range(4.0, 8.5)
		if spots.any(func(s): return Vector2(s.x, s.y).distance_to(p) < (s.z + tall) * 0.16 + 0.3):
			continue
		spots.append(Vector3(p.x, p.y, tall))
		var kind: int = _rng.randi_range(6, 7) if bush else (_rng.randi_range(0, 3) if _rng.randf() < 0.72 else _rng.randi_range(4, 5))
		var light: float = _rng.randf_range(0.86, 1.10)
		cards.append([far, p, tall * (2.4 if bush else 1.0), kind, light, _rng.randf() < 0.5])
		if far > 30.0: # Too far off for its shade to show
			continue
		var spread: float = tall * (0.5 if bush else 0.20)
		_shadows.shadow_rect(Vector3(p.x - spread * 0.5, 0.004, p.y - spread * 0.5), Vector2(spread, spread), spread, 0.75)
	cards.sort_custom(func(a, b): return a[0] < b[0]) # Nearest first, so trees hidden behind others are not painted
	for c in cards:
		_add_card(st, c[1], c[2], c[3], c[4], c[5])
	var mat := ShaderMaterial.new()
	mat.shader = FOLIAGE_SHADER
	mat.set_shader_parameter("tex", load(TrackBuilder.TEXTURES % "trees"))
	mat.render_priority = 10
	_show(st, mat)


func _add_card(st: SurfaceTool, p: Vector2, tall: float, kind: int, light: float, mirror: bool) -> void:
	var half: float = tall * 0.25
	var used: float = TREE_TOPS[kind] # The empty part above it is cut off
	var c := Color(light, light, light) * (0.8 / 1.28)
	for k in [0, 1, 2, 0, 2, 3]:
		var corner := Vector2([-1, 1, 1, -1][k], [0.0, 0.0, used, used][k])
		st.set_color(c)
		st.set_uv(Vector2((kind + 0.5 + corner.x * (0.49 if not mirror else -0.49)) / 8.0, 1.0 - corner.y))
		st.set_uv2(Vector2(corner.x * half, corner.y * tall))
		st.add_vertex(Vector3(p.x, -0.03, p.y))


# --- Fence, tents and vans ---

## Post-and-rail fence on the three sides away from the stand. Low, so it never hides a car.
func _add_fence() -> void:
	var x: float = _track.half_width + 1.9
	var z: float = _track.half_depth + 1.7
	var wood := Color(0.62, 0.52, 0.40)
	for side in [[Vector2(-x, 5.0), Vector2(-x, -z)], [Vector2(-x, -z), Vector2(x, -z)], [Vector2(x, -z), Vector2(x, 5.0)]]:
		var a: Vector2 = side[0]
		var b: Vector2 = side[1]
		var posts: int = roundi(a.distance_to(b) / 2.4)
		var yaw: float = atan2(b.x - a.x, b.y - a.y)
		for i in range(posts + 1):
			var p: Vector2 = a.lerp(b, float(i) / posts)
			_parts.taper(Vector3(p.x, 0, p.y), Vector2(0.10, 0.10), Vector2(0.09, 0.09), 0.78, wood * _rng.randf_range(0.85, 1.05), yaw + _rng.randf_range(-0.1, 0.1))
			_shadows.shadow_rect(Vector3(p.x - 0.05, 0.004, p.y - 0.05), Vector2(0.12, 0.12), 0.14)
			if i < posts:
				var q: Vector2 = a.lerp(b, float(i + 1) / posts)
				for y in [0.66, 0.36]:
					_parts.box(Vector3(0.03, 0.10, p.distance_to(q)), Vector3((p.x + q.x) * 0.5, y + _rng.randf_range(-0.015, 0.015), (p.y + q.y) * 0.5), wood * _rng.randf_range(0.90, 1.10), yaw)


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
	var vans: Array = [[-10.6, Color(0.86, 0.87, 0.88), true], [-5.6, Color(0.16, 0.24, 0.38), false], [0.6, Color(0.72, 0.13, 0.11), false], [5.9, Color(0.90, 0.90, 0.88), true], [11.0, Color(0.42, 0.46, 0.48), false]]
	for v in vans:
		_add_van(Vector3(v[0], 0, -_track.half_depth - 13.0 + _rng.randf_range(-0.5, 0.5)), PI * 0.5 + _rng.randf_range(-0.12, 0.12) + (PI if _rng.randf() < 0.4 else 0.0), v[1], v[2])


func _add_tent(o: Vector3, roof: Color, trim: Color, yaw: float, props: PitProps) -> void:
	var b := Basis(Vector3.UP, yaw)
	var h: float = 1.45
	for x in [-h, h]:
		for z in [-h, h]:
			_parts.box(Vector3(0.05, 2.05, 0.05), o + b * Vector3(x, 1.025, z), Color(0.80, 0.81, 0.83), yaw)
	_parts.taper(o + Vector3(0, 2.05, 0), Vector2(3.1, 3.1), Vector2(3.1, 3.1), 0.24, trim, yaw)
	_parts.taper(o + Vector3(0, 2.29, 0), Vector2(3.14, 3.14), Vector2(0.10, 0.10), 0.78, roof, yaw)
	_parts.box(Vector3(2.9, 0.02, 2.9), o + Vector3(0, 2.05, 0), roof * 0.45, yaw)
	_shadows.shadow_rect(o + Vector3(-0.35, 0.004, -0.35), Vector2(2.5, 2.5), 0.7, 0.85)
	props.add_table(o + b * Vector3(0, 0, 0.75), yaw, _rng.randi_range(4, 6))
	props.add_chair(o + b * Vector3(_rng.randf_range(-0.6, 0.6), 0, -0.05), yaw + _rng.randf_range(-0.4, 0.4), _rng.randf() < 0.5)


## Van or people carrier from its side view, pointing along its own -Z.
func _add_van(o: Vector3, yaw: float, paint: Color, tall: bool) -> void:
	var top: float = 2.45 if tall else 1.80
	var glass := Color(0.12, 0.15, 0.19)
	var side: Array = [Vector2(-2.45, 0.42), Vector2(-2.50, 0.95), Vector2(-1.75, 1.18), Vector2(-1.05, top - 0.10), Vector2(-0.75, top), Vector2(2.30, top), Vector2(2.48, top - 0.25), Vector2(2.50, 0.42)]
	_parts.extrude(o, yaw, side, 1.90, paint)
	_parts.extrude(o, yaw, [Vector2(-2.38, 0.24), Vector2(-2.38, 0.42), Vector2(2.42, 0.42), Vector2(2.42, 0.24)], 1.80, Color(0.12, 0.12, 0.13))
	var b := Basis(Vector3.UP, yaw)
	for way in [-1.0, 1.0]: # Windows, wheels and lamps
		var n: Vector3 = b * Vector3(way, 0, 0)
		_parts.flat(o + n * 0.955, b, [Vector2(-1.50, 1.20), Vector2(-1.00, top - 0.26), Vector2(-0.12, top - 0.26), Vector2(-0.12, 1.20)], glass, way)
		if not tall:
			_parts.flat(o + n * 0.955, b, [Vector2(0.02, 1.20), Vector2(0.02, top - 0.26), Vector2(2.24, top - 0.26), Vector2(2.34, 1.20)], glass, way)
		for z in [-1.55, 1.55]:
			_parts.disc(o + b * Vector3(way * 0.93, 0.34, z), n, 0.34, Color(0.07, 0.07, 0.08))
			_parts.disc(o + b * Vector3(way * 0.965, 0.34, z), n, 0.20, Color(0.62, 0.63, 0.65))
		_parts.box(Vector3(0.24, 0.20, 0.03), o + b * Vector3(way * 0.74, 0.86, -2.50), Color(0.92, 0.92, 0.86), yaw)
		_parts.box(Vector3(0.12, 0.42, 0.03), o + b * Vector3(way * 0.84, 1.05, 2.51), Color(0.62, 0.08, 0.07), yaw)
	_parts.quad(o + b * Vector3(-0.80, 1.20, -1.78), b * Vector3(1.60, 0, 0), b * Vector3(0, top - 1.36, 0.70), (b * Vector3(0, 0.45, -1.0)).normalized(), glass)
	_parts.quad(o + b * Vector3(-0.72, 1.25, 2.515), b * Vector3(1.44, 0, 0), Vector3(0, top - 1.62, 0), b * Vector3.BACK, glass)
	_shadows.shadow_rect(o + Vector3(-0.2, 0.004, -0.2), (Vector2(4.6, 1.6) if absf(sin(yaw)) > 0.7 else Vector2(1.6, 4.6)), 0.6)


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

	func commit(parent: Node3D, material: Material) -> void:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _at
		arrays[Mesh.ARRAY_TEX_UV] = _uv
		arrays[Mesh.ARRAY_TEX_UV2] = _uv2
		arrays[Mesh.ARRAY_COLOR] = _color
		arrays[Mesh.ARRAY_INDEX] = _index
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var m := MeshInstance3D.new()
		m.mesh = mesh
		m.material_override = material
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(m)
