class_name TrackBuilder
extends Node3D

## Builds the 3D circuit and venue from TrackData, so the pipes on screen sit exactly where the 500 Hz
## solver collides with them. Lighting is baked into the vertices and parts are merged per texture,
## which keeps the whole venue to about a dozen draw calls. Textures come from tools/make_track_textures.py.

const TEXTURES := "res://assets/track/%s.png"
const VENUE_SHADER := preload("res://src/render/venue.gdshader")
const CARPET_SHADER := preload("res://src/render/carpet.gdshader")
const SHINY_SHADER := preload("res://src/render/venue_shiny.gdshader")
## Shine and roughness of what the hall's tubes show up in
const SHINY := {"floor": [0.80, 0.045], "pipe": [0.75, 0.10], "curb": [0.75, 0.10], "tarp": [1.2, 0.12], "windows": [1.6, 0.01]}
const SURFACE_SHADER := preload("res://src/render/surface.gdshader")
const SHADOW_SHADER := preload("res://src/render/soft_shadow.gdshader")

const WALL_H := 4.6
const TUBE_ROWS: Array = [-7.5, -2.5, 2.2, 6.4]
const HALL_TUBE_ROWS: Array = [-9.6, -3.2, 3.2, 9.6]
const PIPE_H := 0.085
const PIPE_TILE := 1.5  # Metres of pipe in the pipe texture
const CURB_TILE := 0.8  # Four red and four white blocks

var _track_root: Node3D
var _ceiling_node: Node3D
var _stand_node: Node3D
var _parts: Dictionary = {} # Texture name ("" for plain paint) -> VenueMesh
var _ceiling_parts: Dictionary = {}
var _stand_parts: Dictionary = {}
var _shadows: VenueMesh
var _tubes: Array = []
var _gear: PitGear


## The ceiling would hide the view from above, and the stand its own driver's view along the rail.
func set_camera_mode(mode: int) -> void:
	if _ceiling_node != null:
		_ceiling_node.visible = mode != CameraRig.Mode.OVERHEAD
	_stand_node.visible = mode != CameraRig.Mode.ROSTRUM


## Called once a frame, after the camera has moved.
func update_detail(camera: Camera3D) -> void:
	if _gear != null:
		_gear.update(camera)


## Where the ceiling lights hang. None outdoors.
static func tubes_for(track: TrackData) -> Array:
	return TUBE_ROWS if track.has_club_props else ([] if track.has_grass or track.has_relief else HALL_TUBE_ROWS)


func build_track(track: TrackData, surface_data: Dictionary) -> void:
	if _track_root != null:
		_track_root.queue_free()
	_ceiling_node = null
	_gear = null
	_track_root = Node3D.new()
	_track_root.name = "TrackGeometry"
	add_child(_track_root)
	_stand_node = Node3D.new()
	_stand_node.name = "DriversStand"
	_track_root.add_child(_stand_node)
	_parts.clear()
	_ceiling_parts.clear()
	_stand_parts.clear()
	_tubes = tubes_for(track)
	var in_hall: bool = not _tubes.is_empty()
	_shadows = VenueMesh.new()

	var stripe: Color = _color(surface_data.get("stripe_color", [0.92, 0.92, 0.94]))
	_add_surface(track, surface_data)
	_add_pipes(track, stripe)
	for outline in track.tarps:
		_part("tarp").polygon(outline, 0.006, Color.WHITE, 2.6)
	for disc in track.apex_discs:
		var r: float = disc["radius"]
		_part().cone(Vector3(disc["pos"].x, 0.0, disc["pos"].y), r, r * 0.72, disc["height"], Color(0.98, 0.48, 0.08), 24)
		_shadows.shadow_rect(Vector3(disc["pos"].x, 0.002, disc["pos"].y), Vector2(r, r) * 1.6, 0.12)
	for arrow in track.direction_arrows:
		_add_direction_arrow(arrow["pos"], arrow["dir"], stripe, 1.6 if track.has_relief else 1.0, track.get_drawn_height(arrow["pos"]))
	if track.timing_gates.size() > 0:
		_add_start_finish(track, track.has_grass) # Indoors a gantry would block the view from the stand

	if track.has_club_props:
		_add_carcar_hall(track)
	elif in_hall:
		_add_plain_hall(track)
	_add_stand(track)

	var cuts: Array = OutdoorScene.cuts_for(track) if track.has_relief or track.has_grass else []
	for key in _parts:
		_parts[key].commit(_track_root, _material(key, in_hall), in_hall, cuts)
	for key in _stand_parts:
		_stand_parts[key].commit(_stand_node, _material(key))
	if _ceiling_node != null:
		for key in _ceiling_parts:
			_ceiling_parts[key].commit(_ceiling_node, _material(key))
	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = SHADOW_SHADER
	_shadows.commit(_track_root, shadow_mat, false, cuts)
	_parts.clear()
	_ceiling_parts.clear()
	_stand_parts.clear()


func _part(texture: String = "", store: Dictionary = _parts) -> VenueMesh:
	if not store.has(texture):
		store[texture] = VenueMesh.new(_tubes)
	return store[texture]


func _material(texture: String, in_hall: bool = false) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	if in_hall and SHINY.has(texture):
		_light_by_tubes(mat, SHINY_SHADER)
		mat.set_shader_parameter("shine", SHINY[texture][0])
		mat.set_shader_parameter("rough", SHINY[texture][1])
		if texture == "floor":
			mat.render_priority = 6 # After the carpet, which hides most of it
		if texture == "tarp":
			mat.set_shader_parameter("creases", 1.2)
			mat.set_shader_parameter("cloth", Vector3(0.13, 0.31, 0.42))
		if texture != "":
			mat.set_shader_parameter("tex", load(TEXTURES % texture))
		return mat
	mat.shader = VENUE_SHADER
	if texture == "wall" or texture == "boards":
		mat.render_priority = 4 # After what stands in front
	if texture != "":
		mat.set_shader_parameter("tex", load(TEXTURES % texture))
	return mat


func _light_by_tubes(mat: ShaderMaterial, shader: Shader) -> void:
	mat.shader = shader
	mat.set_shader_parameter("tube_rows", Vector4(_tubes[0], _tubes[1], _tubes[2], _tubes[3]))


static func _color(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


# --- Circuit ---

func _add_surface(track: TrackData, surface_data: Dictionary) -> void:
	var half := Vector2(track.half_width + 0.2, track.half_depth + 0.2)
	var mesh := VenueMesh.new(_tubes)
	if track.has_relief:
		OutdoorScene.new().build(track, _track_root, _part(), _part("props"), _shadows, surface_data)
		return
	elif track.has_grass:
		_add_lane(track, mesh, surface_data)
		OutdoorScene.new().build(track, _track_root, _part(), _part("props"), _shadows, surface_data)
	elif track.lane_half_width > 0.0: # Bare floor shows either side of the carpet lane
		mesh.ribbon(Array(track.centre_line), -track.lane_half_width, track.lane_half_width, 0.0, _color(surface_data.get("surface_color", [0.11, 0.12, 0.14])))
	else:
		mesh.quad(Vector3(-half.x, 0, -half.y), Vector3(half.x * 2.0, 0, 0), Vector3(0, 0, half.y * 2.0), Vector3.UP,
			_color(surface_data.get("surface_color", [0.11, 0.12, 0.14])).lerp(Color(0.115, 0.115, 0.115), 0.6), Rect2(-half, half * 2.0))
	var mat := ShaderMaterial.new()
	if not _tubes.is_empty():
		_light_by_tubes(mat, CARPET_SHADER)
		mat.set_shader_parameter("layout", load(TEXTURES % ("floor_" + track.track_id)))
		mat.set_shader_parameter("fibre", load(TEXTURES % "fibre"))
		var dye: Color = _color(surface_data.get("surface_color", [0.11, 0.12, 0.14])).lerp(Color(0.115, 0.115, 0.115), 0.75) * 1.38
		mat.set_shader_parameter("dye", Vector3(dye.r, dye.g, dye.b))
		mat.set_shader_parameter("half_size", half)
		mat.render_priority = 5 # After the pipes and props that stand on it
		mesh.commit(_track_root, mat)
		return
	mat.shader = SURFACE_SHADER
	mat.set_shader_parameter("grain", load(TEXTURES % "asphalt"))
	mat.set_shader_parameter("line", _draw_wear(track, half))
	mat.set_shader_parameter("half_size", half)
	mesh.commit(_track_root, mat)


## Map of the whole track. Red is how much each spot is driven on, from full along the racing line to none away from it.
## Green is worn patches, 0.5 being neutral.
func _draw_wear(track: TrackData, half: Vector2) -> ImageTexture:
	const SIZE := Vector2i(512, 256)
	var amount := PackedByteArray()
	amount.resize(SIZE.x * SIZE.y)
	var cell: Vector2 = half * 2.0 / Vector2(SIZE)
	var reach := Vector2i((Vector2(0.75, 0.75) / cell).ceil())
	var line: PackedVector2Array = track.driving_line if not track.driving_line.is_empty() else track.centre_line
	for i in range(line.size()):
		var a: Vector2 = line[i]
		var b: Vector2 = line[(i + 1) % line.size()]
		for k in range(ceili(a.distance_to(b) / 0.15)):
			var p: Vector2 = a.lerp(b, k * 0.15 / a.distance_to(b))
			var at := Vector2i(((p + half) / cell).floor())
			for y in range(maxi(at.y - reach.y, 0), mini(at.y + reach.y + 1, SIZE.y)):
				for x in range(maxi(at.x - reach.x, 0), mini(at.x + reach.x + 1, SIZE.x)):
					var away: float = ((Vector2(x, y) + Vector2(0.5, 0.5)) * cell - half).distance_to(p)
					var v: int = int(255.0 * (1.0 - smoothstep(0.08, 0.75, away)))
					if v > amount[y * SIZE.x + x]:
						amount[y * SIZE.x + x] = v
	var patches: Image = (load(TEXTURES % "grime") as Texture2D).get_image()
	if patches.is_compressed():
		patches.decompress()
	patches.clear_mipmaps()
	patches.convert(Image.FORMAT_L8)
	var tile := Vector2i((Vector2(9.0, 9.0) / cell).round()) # They repeat every 9 m
	patches.resize(tile.x, tile.y, Image.INTERPOLATE_LANCZOS)
	var patch: PackedByteArray = patches.get_data()
	var map := PackedByteArray()
	map.resize(SIZE.x * SIZE.y * 2)
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			map[(y * SIZE.x + x) * 2] = amount[y * SIZE.x + x]
			map[(y * SIZE.x + x) * 2 + 1] = patch[(y % tile.y) * tile.x + x % tile.x]
	return ImageTexture.create_from_image(Image.create_from_data(SIZE.x, SIZE.y, false, Image.FORMAT_RG8, map))


## Asphalt with white edge lines and kerbs, laid over the grass.
func _add_lane(track: TrackData, mesh: VenueMesh, surface_data: Dictionary) -> void:
	var line: Array = Array(track.centre_line)
	var w: float = track.lane_half_width
	mesh.ribbon(line, -w, w, 0.0, _color(surface_data.get("surface_color", [0.22, 0.23, 0.24])))
	for way in [-1.0, 1.0]:
		_part("kerb").ribbon(line, way * (w - 0.09), way * (w - 0.02), 0.003, Color(0.88, 0.88, 0.86))
		_part("kerb").ribbon(line, way * w, way * (w + TrackData.KERB_WIDTH), 0.004, Color(0.80, 0.14, 0.12),
			track.kerbs[0 if way < 0.0 else 1], Color(0.92, 0.92, 0.90))


## A hired sports hall: painted block walls with a stripe, club banners, pit tables and rows of tube lights.
func _add_plain_hall(track: TrackData) -> void:
	var x: float = track.half_width + 2.0
	var far_z: float = -track.half_depth - 4.8
	var near_z: float = track.half_depth + 2.9
	var d: float = near_z - far_z
	var across := Vector3(x * 2.0, 0, 0)
	var deep := Vector3(0, 0, d)
	var up := Vector3(0, WALL_H - 1.2, 0)
	var cream := Color(0.88, 0.86, 0.80) * 1.07
	var low := Color(0.30, 0.38, 0.50) # Hard-wearing paint up to shoulder height
	_part("floor").quad(Vector3(-x, -0.015, far_z), across, deep, Vector3.UP, Color.WHITE, Rect2(0, 0, x / 4.0, d / 8.0))
	for wall in [[Vector3(-x, 0, far_z), across, Vector3.BACK], [Vector3(-x, 0, near_z), across, Vector3.FORWARD], [Vector3(-x, 0, far_z), deep, Vector3.RIGHT], [Vector3(x, 0, far_z), deep, Vector3.LEFT]]:
		var long: float = wall[1].length()
		_part("wall").quad(wall[0], wall[1], Vector3(0, 1.2, 0), wall[2], low, Rect2(0, 0, long / 7.0, 0.17))
		_part("wall").quad(wall[0] + Vector3(0, 1.2, 0), wall[1], up, wall[2], cream, Rect2(0, 0.17, long / 7.0, 0.48))
		var size: Vector3 = Vector3(absf(wall[1].x), 0, absf(wall[1].z)) + wall[2].abs() * 0.05
		var mid: Vector3 = wall[0] + wall[1] * 0.5
		_part().box(size + Vector3(0, 0.07, 0), mid + Vector3(0, 1.22, 0), Color(0.88, 0.45, 0.14))
		_part().box(size + Vector3(0, 0.12, 0), mid + Vector3(0, 0.05, 0), Color(0.16, 0.16, 0.17))
	for k in range(4): # Doors to the corridor, with a sign over them
		_part("windows").quad(Vector3(-x + 5.0 + k * (x * 2.0 - 11.1) / 3.0, 0.0, far_z + 0.05), Vector3(1.1, 0, 0), Vector3(0, 2.72, 0), Vector3.BACK, Color.WHITE, Rect2(2.0 / 3.0, 1, 1.0 / 3.0, -1))
	_add_door(x, near_z - 2.0)

	var cloth: Array[Color] = [Color(0.12, 0.20, 0.42), Color(0.88, 0.40, 0.10), Color(0.86, 0.86, 0.84), Color(0.60, 0.10, 0.10)]
	_part("props").strip = PitProps.FABRIC
	for i in range(9): # Banners along the far wall and down both sides
		var at_x: float = lerpf(-x + 2.6, x - 4.0, i / 8.0)
		_part("props").quad(Vector3(at_x, 2.95, far_z + 0.04), Vector3(1.4, 0, 0), Vector3(0, 1.15, 0), Vector3.BACK, cloth[i % 4], Rect2(i * 0.3, 0, 1.4, 1))
	for i in range(5):
		for way in [-1.0, 1.0]:
			_part("props").quad(Vector3(way * (x - 0.04), 2.75, lerpf(far_z + 2.5, near_z - 5.5, i / 4.0)), Vector3(0, 0, 1.4), Vector3(0, 1.15, 0), Vector3(-way, 0, 0), cloth[(i + 1) % 4], Rect2(i * 0.3, 0, 1.4, 1))
	_part("props").strip = -1
	_add_pits(track)
	_add_ceiling(-x, x * 2.0, far_z, d)


func _add_pipes(track: TrackData, stripe: Color) -> void:
	var w: float = TrackData.BARRIER_HALF_WIDTH
	var profile: Array = []
	for i in range(7):
		var a: float = PI * (1.0 - i / 6.0)
		profile.append([w * signf(cos(a)) * pow(absf(cos(a)), 0.75), PIPE_H * pow(sin(a), 0.75) if i % 6 > 0 else 0.0])
	var mud: String = "_dirt" if track.has_relief else ""
	var ground: TrackData = track if track.has_relief else null
	var step: float = 2.0 if ground == null else 0.8
	for strip in track.barrier_strips:
		var is_curb: bool = strip in track.curb_strips
		var pts: Array = _spaced(strip if track.has_club_props else _bent(strip, false), false, step)
		if is_curb and ground != null: # Tucked into the plain wall it joins, so no gap shows at the bend
			pts.push_front(pts[0] + (pts[0] - pts[1]).normalized() * 0.02)
			pts.append(pts[-1] + (pts[-1] - pts[-2]).normalized() * 0.02)
		_part(("curb" if is_curb else "pipe") + mud).sweep(pts, false, profile, Color.WHITE if is_curb else stripe, CURB_TILE if is_curb else PIPE_TILE, ground, true)
		if not track.has_club_props: # That carpet has its shade painted in
			_shadows.shadow_line(pts, false, w, 0.10, 0.002)
	var edge: Array = _spaced(track.get_outer_perimeter_points() if track.has_club_props else _bent(track.get_outer_perimeter_points(), true), true, step)
	_part("pipe" + mud).sweep(edge, true, profile, stripe, PIPE_TILE, ground, true)
	if not track.has_club_props:
		_shadows.shadow_line(edge, true, w, 0.10, 0.002)


## Takes the corners of a wall round a small bend, never further than 25 mm from where it stands.
static func _bent(raw: Array, closed: bool) -> Array:
	var out: Array = []
	var n: int = raw.size()
	for i in range(n):
		if not closed and (i == 0 or i == n - 1):
			out.append(raw[i])
			continue
		var before: Vector2 = raw[(i - 1 + n) % n] - raw[i]
		var after: Vector2 = raw[(i + 1) % n] - raw[i]
		var turn: float = PI - absf(before.angle_to(after))
		if turn < 0.10 or before.length() < 0.01 or after.length() < 0.01:
			out.append(raw[i])
			continue
		var back: float = minf(0.025 * tan(turn * 0.5) / (1.0 / cos(minf(turn, 2.6) * 0.5) - 1.0), minf(0.22, minf(before.length(), after.length()) * 0.45))
		var a: Vector2 = raw[i] + before.normalized() * back
		var b: Vector2 = raw[i] + after.normalized() * back
		var pieces: int = clampi(ceili(turn / 0.45), 1, 4)
		for k in range(pieces + 1):
			var t: float = float(k) / pieces
			out.append(a.lerp(raw[i], t).lerp(raw[i].lerp(b, t), t))
	return out


## Splits long runs so the light can change along them, and drops repeated points.
func _spaced(raw: Array, closed: bool = false, step: float = 2.0) -> Array:
	var pts: Array = []
	for i in range(raw.size() if closed else raw.size() - 1):
		var a: Vector2 = raw[i]
		var b: Vector2 = raw[(i + 1) % raw.size()]
		var pieces: int = ceili(a.distance_to(b) / step)
		for k in range(pieces):
			pts.append(a.lerp(b, float(k) / pieces))
	if not closed:
		pts.append(raw[-1])
	return pts


func _add_direction_arrow(pos: Vector2, dir: Vector2, color: Color, size: float = 1.0, y: float = 0.0) -> void:
	# Two flat strips of tape, dulled into the surface instead of blended
	var angle: float = atan2(dir.x, dir.y)
	var basis := Basis(Vector3.UP, angle)
	for side in [-1.0, 1.0]:
		var at: Vector3 = Vector3(pos.x, y + 0.002 * size, pos.y) + basis * Vector3(side * 0.13, 0.0, -0.04) * size
		if size > 1.0: # Chalk on dirt, a little dusty
			_part("wall").box(Vector3(0.07, 0.0012, 0.42) * size, at, color.lerp(Color(0.80, 0.64, 0.46), 0.30), angle + side * -0.65)
		else:
			_part("grime").box(Vector3(0.05, 0.002, 0.42), at, color.darkened(0.25), angle + side * -0.65)


func _add_start_finish(track: TrackData, with_gantry: bool) -> void:
	var gate: Dictionary = track.timing_gates[0]
	var a: Vector2 = gate["a"]
	var b: Vector2 = gate["b"]
	if not with_gantry: # From wall to wall, even where the timing loop is longer
		var on_line: Vector2 = (a + b) * 0.5
		for p in track.centre_line:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
			if near.distance_to(p) < 0.2:
				on_line = near
		var ends: Array[Vector2] = [a, b]
		for wall in track.wall_segments:
			for k in range(2):
				var hit: Variant = Geometry2D.segment_intersects_segment(on_line, ends[k], wall["a"], wall["b"])
				if hit != null:
					ends[k] = hit
		a = ends[0]
		b = ends[1]
	var mid: Vector2 = (a + b) * 0.5
	var length: float = a.distance_to(b)
	var angle: float = atan2(b.x - a.x, b.y - a.y)
	var basis := Basis(Vector3.UP, angle)

	# Checkered tape over the timing loop
	var rows: int = roundi(length / 0.14)
	for i in range(rows):
		for k in range(2):
			var white: bool = (i + k) % 2 == 0
			var at: Vector3 = Vector3(mid.x, 0.0045, mid.y) + basis * Vector3((k - 0.5) * 0.14, 0.0, (i + 0.5) / rows * length - length * 0.5)
			at.y += track.get_drawn_height(Vector2(at.x, at.z))
			_part().box(Vector3(0.14, 0.002, length / rows), at, Color(0.90, 0.90, 0.88) if white else Color(0.07, 0.07, 0.08), angle)

	if with_gantry:
		_add_gantry(Vector3(a.x, 0.0, a.y), Vector3(b.x, 0.0, b.y), basis)
	else:
		for pt in [a, b]: # Low cones on rubber feet keep the view from the stand clear
			var foot := Vector3(pt.x, track.get_drawn_height(pt) + PIPE_H - 0.004, pt.y)
			_part().rounded(foot, Vector2(0.17, 0.17), Vector2(0.15, 0.15), 0.018, 0.02, Color(0.10, 0.10, 0.11), angle)
			_part().turned(foot + Vector3(0, 0.018, 0), [[0.060, 0.0, 0.85], [0.045, 0.062, 1.0], [0.045, 0.063, 1.0]], Color(0.93, 0.33, 0.08), 16)
			_part().turned(foot + Vector3(0, 0.080, 0), [[0.0455, 0.0, 1.0], [0.034, 0.045, 1.0], [0.034, 0.046, 1.0]], Color(0.90, 0.90, 0.88), 16)
			_part().turned(foot + Vector3(0, 0.125, 0), [[0.0345, 0.0, 1.0], [0.015, 0.075, 1.0], [0.010, 0.082, 0.7]], Color(0.93, 0.33, 0.08), 16)


## Aluminium truss over the start line with a cloth banner on both sides.
func _add_gantry(a: Vector3, b: Vector3, across: Basis) -> void:
	const TALL := 0.78
	const WIDE := 0.055 # Half the width of the truss
	var metal := Color(0.72, 0.73, 0.75)
	var side: Vector3 = across * Vector3(WIDE, 0, 0)
	var along: Vector3 = across * Vector3(0, 0, WIDE)
	for foot in [a, b]:
		_part().box(Vector3(0.30, 0.02, 0.30), foot + Vector3(0, 0.01, 0), Color(0.16, 0.16, 0.17), across.get_euler().y)
		_shadows.shadow_rect(foot + Vector3(-0.05, 0.004, -0.05), Vector2(0.30, 0.30), 0.12)
		for corner in [side + along, side - along, -side - along, -side + along]:
			_part().beam(foot + corner, foot + corner + Vector3(0, TALL, 0.0001), 0.016, 0.016, metal)
		for k in range(6):
			var way: float = 1.0 if k % 2 == 0 else -1.0
			for face in [side, -side]:
				_part().beam(foot + face + along * way + Vector3(0, k * 0.13, 0), foot + face - along * way + Vector3(0, (k + 1) * 0.13, 0), 0.008, 0.008, metal * 0.9)
	for face in [side, -side]:
		for y in [TALL - 0.11, TALL]:
			_part().beam(a + face + Vector3(0, y, 0), b + face + Vector3(0, y, 0), 0.016, 0.016, metal)
	_part("props").strip = PitProps.FABRIC
	for face in [side, -side]:
		var from: Vector3 = a.lerp(b, 0.10) + face * 1.25 + Vector3(0, TALL - 0.19, 0)
		var to: Vector3 = b.lerp(a, 0.10) + face * 1.25 + Vector3(0, TALL - 0.19, 0)
		_part("props").quad(from, to - from, Vector3(0, 0.23, 0), face.normalized(), Color(0.13, 0.17, 0.27), Rect2(0, 0, 5, 1))
		for row in range(2): # Checks at both ends
			for k in range(8):
				var at: float = k * 0.022 if k < 4 else 1.0 - (k - 3) * 0.022
				_part("props").quad(from.lerp(to, at) + face * 0.02 + Vector3(0, row * 0.115, 0), (to - from) * 0.022, Vector3(0, 0.115, 0), face.normalized(),
					Color(0.92, 0.92, 0.90) if (k + row) % 2 == 0 else Color(0.06, 0.06, 0.07))
	_part("props").strip = -1


# --- CARCAR hall ---

func _add_carcar_hall(track: TrackData) -> void:
	## Calgary Horseshoe Club, from club photos, as seen from the driver's stand:
	##   ahead (-Z)  : pit tables, brown wainscot, lounge windows and blue doors
	##   right (+X)  : pale painted wall with crests, timing screen and exit door
	##   left (-X)   : provincial flags, then the horseshoe lanes
	##   behind (+Z) : wainscot and the Rocky Mountains mural
	##   above       : dark speckled ceiling with four rows of tube lights
	var right_x: float = track.half_width + 0.7
	var left_x: float = -track.half_width - 21.0
	var far_z: float = -track.half_depth - 4.8
	var near_z: float = track.half_depth + 2.9
	var w: float = right_x - left_x
	var d: float = near_z - far_z
	var cream := Color(0.88, 0.86, 0.80)
	var across := Vector3(w, 0, 0)
	var deep := Vector3(0, 0, d)

	_part("floor").quad(Vector3(left_x, -0.015, far_z), across, deep, Vector3.UP, Color.WHITE, Rect2(0, 0, w / 8.0, d / 8.0))

	# Far wall: wainscot, lounge windows, plain wall above
	_part("boards").quad(Vector3(left_x, 0, far_z), across, Vector3(0, 1.2, 0), Vector3.BACK, Color.WHITE, Rect2(0, 1, w / 2.4, -1))
	_part("wall").quad(Vector3(left_x, 1.2, far_z), across, Vector3(0, WALL_H - 1.2, 0), Vector3.BACK, cream * 1.07, Rect2(0, 0, w / 7.0, 0.5))
	_part().box(Vector3(w - 2.0, 0.07, 0.16), Vector3(left_x + w * 0.5, 1.26, far_z + 0.06), Color(0.93, 0.93, 0.92))
	_part().box(Vector3(w - 2.0, 0.26, 0.20), Vector3(left_x + w * 0.5, 2.86, far_z + 0.08), Color(0.95, 0.95, 0.94))
	var x: float = right_x - 2.6
	var bay: int = 0
	while x > left_x + 3.0:
		if bay % 5 == 2:
			_part("windows").quad(Vector3(x - 0.55, 0.0, far_z + 0.05), Vector3(1.1, 0, 0), Vector3(0, 2.72, 0), Vector3.BACK, Color.WHITE, Rect2(2.0 / 3.0, 1, 1.0 / 3.0, -1))
			x -= 1.6
		else:
			_part("windows").quad(Vector3(x - 1.0, 1.29, far_z + 0.05), Vector3(2.0, 0, 0), Vector3(0, 1.44, 0), Vector3.BACK, Color.WHITE, Rect2((bay % 2) / 3.0, 1, 1.0 / 3.0, -1))
			x -= 2.1
		bay += 1

	# Right wall
	_part("wall").quad(Vector3(right_x, 0, far_z), deep, Vector3(0, WALL_H, 0), Vector3.LEFT, cream * 1.07, Rect2(0, 0, d / 7.0, 0.65))
	_part().box(Vector3(0.05, 0.14, d), Vector3(right_x - 0.02, 0.07, far_z + d * 0.5), Color(0.40, 0.38, 0.35))
	_part().box(Vector3(0.07, 0.07, d), Vector3(right_x - 0.05, 3.7, far_z + d * 0.5), Color(0.78, 0.77, 0.74)) # Conduit
	for z in [-4.6, 0.9, 4.4]:
		_part().box(Vector3(0.05, 3.7, 0.05), Vector3(right_x - 0.04, 1.85, z), Color(0.80, 0.79, 0.75))
	_add_door(right_x, near_z - 2.0)
	# Painted crests and the timing screen
	_part("signs").quad(Vector3(right_x - 0.02, 2.3, -4.1), Vector3(0, 0, 3.0), Vector3(0, 1.5, 0), Vector3.LEFT, Color.WHITE, Rect2(0.0, 0.5, 0.5, -0.5))
	_part().box(Vector3(0.09, 1.18, 2.0), Vector3(right_x - 0.05, 2.95, 0.6), Color(0.07, 0.07, 0.08))
	_part("signs").quad(Vector3(right_x - 0.10, 2.38, -0.38), Vector3(0, 0, 1.96), Vector3(0, 1.14, 0), Vector3.LEFT, Color.WHITE, Rect2(0.5, 0.5625, 0.5, -0.5625), 1.1)

	# Left end wall, columns and near wall with the mural
	_part("wall").quad(Vector3(left_x, 0, far_z), deep, Vector3(0, WALL_H, 0), Vector3.RIGHT, Color(0.72, 0.72, 0.70) * 1.07, Rect2(0, 0, d / 7.0, 0.65))
	for z in [-9.0, 7.2]:
		_part().box(Vector3(0.38, WALL_H, 0.38), Vector3(-track.half_width - 1.55, WALL_H * 0.5, z), Color(0.80, 0.79, 0.76))
	_part("boards").quad(Vector3(left_x, 0, near_z), across, Vector3(0, 1.4, 0), Vector3.FORWARD, Color.WHITE, Rect2(0, 1, w / 2.4, -1))
	_part("mural").quad(Vector3(left_x, 1.4, near_z), across, Vector3(0, WALL_H - 1.4, 0), Vector3.FORWARD, Color.WHITE, Rect2(2, 1, -2, -1))

	_add_pits(track)
	_add_horseshoe_wing(track, far_z + d * 0.5, d)

	# Orange cones along the stand side
	for i in range(-4, 5):
		var at := Vector3(i * 2.7, 0.0, track.half_depth + 0.42)
		if absf(at.x - track.rostrum_pos.x) > 3.2:
			_part("props").strip = PitProps.RUBBER
			_part("props").rounded(at - Vector3(0, 0.012, 0), Vector2(0.28, 0.28), Vector2(0.27, 0.27), 0.028, 0.02, Color(0.92, 0.32, 0.08), i * 0.4, 0.6)
			_part("props").turned(at + Vector3(0, 0.014, 0), [[0.108, 0.0, 0.62], [0.100, 0.02, 0.85], [0.082, 0.12, 1.0], [0.036, 0.40, 1.0], [0.028, 0.445, 1.0], [0.020, 0.452, 0.7]], Color(1.0, 0.37, 0.08), 18)
			_shadows.shadow_rect(at + Vector3(0, -0.012, 0), Vector2(0.24, 0.24), 0.14)

	_add_ceiling(left_x, w, far_z, d)


## Hidden for the overhead camera.
func _add_ceiling(left_x: float, w: float, far_z: float, d: float) -> void:
	_ceiling_node = Node3D.new()
	_ceiling_node.name = "HallCeiling"
	_track_root.add_child(_ceiling_node)
	_part("ceiling", _ceiling_parts).quad(Vector3(left_x, WALL_H, far_z), Vector3(w, 0, 0), Vector3(0, 0, d), Vector3.DOWN, Color.WHITE, Rect2(0, 0, w / 3.0, d / 3.0))
	for z in _tubes:
		_part("", _ceiling_parts).box(Vector3(w - 2.4, 0.05, 0.42), Vector3(left_x + w * 0.5, WALL_H - 0.03, z), Color(0.80, 0.80, 0.78), 0.0, 0.8)
		for off in [-0.10, 0.10]:
			_part("", _ceiling_parts).box(Vector3(w - 2.4, 0.05, 0.06), Vector3(left_x + w * 0.5, WALL_H - 0.08, z + off), Color.WHITE, 0.0, 2.0)
	for z in [-5.0, 4.4]: # Ducts
		_part("", _ceiling_parts).box(Vector3(w - 4.0, 0.16, 0.24), Vector3(left_x + w * 0.5, WALL_H - 0.12, z), Color(0.36, 0.35, 0.34))


func _add_door(wall_x: float, z: float) -> void:
	_part().box(Vector3(0.10, 2.25, 1.10), Vector3(wall_x - 0.03, 1.125, z), Color(0.70, 0.69, 0.66))
	_part().box(Vector3(0.12, 2.12, 0.94), Vector3(wall_x - 0.04, 1.06, z), Color(0.76, 0.14, 0.13))
	_part().box(Vector3(0.05, 0.05, 0.66), Vector3(wall_x - 0.13, 1.02, z), Color(0.75, 0.75, 0.76))
	_part().box(Vector3(0.10, 0.18, 0.40), Vector3(wall_x - 0.05, 2.52, z), Color(0.95, 0.30, 0.25), 0.0, 1.2)


func _add_stand(track: TrackData) -> void:
	var orange := Color(0.93, 0.35, 0.11)
	var wood := Color(0.66, 0.54, 0.37)
	var deck: float = track.rostrum_pos.y - 1.58 # The driver's eyes are just over the rail
	var sx: float = track.rostrum_pos.x
	var sz: float = track.rostrum_pos.z + 0.89
	var parts: VenueMesh = _part("", _stand_parts)
	_part("wall", _stand_parts).box(Vector3(5.8, 0.14, 1.55), Vector3(sx, deck, sz), wood * 1.07)
	for y in [0.96, 0.52]:
		parts.box(Vector3(5.8, 0.07, 0.05), Vector3(sx, deck + y, sz - 0.74), orange)
	for px in [-2.87, -0.96, 0.96, 2.87]:
		parts.box(Vector3(0.09, deck + 1.0, 0.09), Vector3(sx + px, deck * 0.5 + 0.5, sz - 0.74), orange)
		parts.box(Vector3(0.09, deck, 0.09), Vector3(sx + px, deck * 0.5, sz + 0.70), orange)
	var steps: int = roundi(deck / 0.24) - 1
	for side in [-1.0, 1.0]: # Stairs at both ends, on sloping side boards
		for k in range(steps):
			parts.box(Vector3(0.30, 0.05, 1.1), Vector3(sx + side * (3.05 + k * 0.28), deck - 0.2 - k * 0.24, sz + 0.1), wood)
		var top := Vector3(sx + side * 2.92, deck, 0.0)
		var foot := Vector3(sx + side * (3.05 + (deck - 0.16) / 0.24 * 0.28), 0.0, 0.0)
		for z in [-0.47, 0.67]:
			parts.beam(Vector3(top.x, deck - 0.10, sz + z), Vector3(foot.x, 0.0, sz + z), 0.05, 0.22, wood * 0.9)
			for y in [0.95]: # Handrail
				parts.beam(Vector3(top.x, deck + y, sz + z), Vector3(foot.x - side * 0.25, y + 0.05, sz + z), 0.045, 0.06, orange)
			parts.box(Vector3(0.06, 1.0, 0.06), Vector3(foot.x - side * 0.25, 0.5, sz + z), orange)
	for px in [-2.87, 2.87]: # Rails across the back and braces under the deck
		parts.box(Vector3(0.09, 1.0, 0.09), Vector3(sx + px, deck + 0.5, sz + 0.70), orange)
	for y in [0.96, 0.52]:
		parts.box(Vector3(5.8, 0.06, 0.05), Vector3(sx, deck + y, sz + 0.72), orange)
	if deck > 1.6:
		for z in [-0.72, 0.72]:
			for way in [-1.0, 1.0]:
				parts.beam(Vector3(sx + way * 2.87, 0.15, sz + z), Vector3(sx + way * 0.96, deck - 0.15, sz + z), 0.04, 0.08, orange * 0.9)
	if track.has_relief or track.has_grass: # Plain cloth along the front
		parts.box(Vector3(5.6, 0.52, 0.02), Vector3(sx, deck + 0.24, sz - 0.79), UiTheme.LIFTED)
		parts.box(Vector3(5.6, 0.09, 0.022), Vector3(sx, deck + 0.10, sz - 0.79), UiTheme.ORANGE)
	if track.has_club_props:
		for k in range(2): # Banners, facing the track
			_part("signs", _stand_parts).quad(Vector3(sx + 0.12 + (k - 1) * 2.05, 0.46, sz - 0.80), Vector3(1.85, 0, 0), Vector3(0, 0.78, 0), Vector3.FORWARD, Color.WHITE, Rect2(0.5 + k * 0.5, 1.0, -0.5, -0.414))
	_shadows.shadow_rect(Vector3(sx, 0.004 if track.has_grass or track.has_relief else -0.012, sz + 0.1), Vector2(5.6, 1.5), 0.5)


## Pit tables, the same every time.
func _add_pits(track: TrackData) -> void:
	_gear = PitGear.new()
	_track_root.add_child(_gear)
	var shade := ShaderMaterial.new()
	shade.shader = SHADOW_SHADER
	_gear.build(_place_pits.bind(track), _tubes, _shadows, _material("props"), shade, 7)


func _place_pits(props: PitProps, pick: Callable, track: TrackData) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var places: Array = []
	var last: int = 6 if track.has_club_props else 7
	for i in range(-last, last): # Two rows ahead of the stand and a few down the left side
		places.append([Vector3(i * 2.25 + 1.1, 0, -track.half_depth - 1.2), 0.0])
		if i % 3 != 0:
			places.append([Vector3(i * 2.25 + 0.6, 0, -track.half_depth - 3.3), 0.0])
	for z in [-3.4, -1.0, 1.4] if track.has_club_props else []:
		places.append([Vector3(-track.half_width - 2.4, 0, z), PI * 0.5])
	for place in places:
		var o: Vector3 = place[0]
		var yaw: float = place[1] + rng.randf_range(-0.05, 0.05)
		var b := Basis(Vector3.UP, yaw)
		pick.call(o)
		props.add_table(o, yaw, rng.randi_range(4, 7))
		if rng.randf() < 0.8:
			props.add_chair(o + b * Vector3(rng.randf_range(-0.5, 0.5), 0, -0.78), yaw + rng.randf_range(-0.5, 0.5), rng.randf() < 0.3)
		if rng.randf() < 0.75:
			props.add_floor_item(o + b * Vector3(rng.randf_range(-0.5, 0.5), 0, 0.02), yaw + rng.randf_range(-0.2, 0.2))


func _add_horseshoe_wing(track: TrackData, centre_z: float, depth: float) -> void:
	var fence_x: float = -track.half_width - 1.3
	var steel := Color(0.52, 0.53, 0.55)
	for y in [1.02, 0.52]:
		_part().box(Vector3(0.04, 0.04, depth - 2.0), Vector3(fence_x, y, centre_z), steel)
	for z in range(-8, 9, 2):
		_part().box(Vector3(0.05, 1.05, 0.05), Vector3(fence_x, 0.525, z), Color(0.14, 0.36, 0.72) if z % 4 == 0 else steel)
	_part().box(Vector3(0.03, 0.70, 2.0), Vector3(fence_x + 0.05, 0.62, 2.2), Color(0.13, 0.24, 0.62))

	# Row of flags, readable from both sides
	for i in range(10):
		var z: float = -6.6 + i * 0.86
		for way in [-1.0, 1.0]:
			_part("flags").quad(Vector3(fence_x - 0.15 + way * 0.01, 2.75, z), Vector3(0, 0, 0.74), Vector3(0, 1.2, 0), Vector3(way, 0, 0),
				Color.WHITE, Rect2((i + (1.0 if way > 0.0 else 0.0)) / 10.0, 1, -way / 10.0, -1))
		_part().box(Vector3(0.03, 0.03, 0.80), Vector3(fence_x - 0.15, 3.97, z + 0.37), Color(0.70, 0.55, 0.35))

	for lane in range(5): # Horseshoe lanes: a clay pit with a stake at each end
		var lx: float = -track.half_width - 5.2 - lane * 3.4
		for z in [-5.6, 5.6]:
			_part("wall").box(Vector3(1.75, 0.12, 1.95), Vector3(lx, 0.045, z), Color(0.62, 0.48, 0.32) * 1.07)
			_part("wall").box(Vector3(1.25, 0.14, 1.45), Vector3(lx, 0.045, z), Color(0.40, 0.33, 0.27) * 1.07)
			_part().box(Vector3(0.03, 0.38, 0.03), Vector3(lx, 0.25, z), steel)
			_shadows.shadow_rect(Vector3(lx, -0.012, z), Vector2(1.75, 1.95), 0.2)
