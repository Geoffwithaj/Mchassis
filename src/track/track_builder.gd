class_name TrackBuilder
extends Node3D

## Builds the 3D circuit and venue from TrackData, so the pipes on screen sit exactly where the 500 Hz
## solver collides with them. Lighting is baked into the vertices and parts are merged per texture,
## which keeps the whole venue to about a dozen draw calls. Textures come from tools/make_track_textures.py.

const TEXTURES := "res://assets/track/%s.png"
const VENUE_SHADER := preload("res://src/render/venue.gdshader")
const SURFACE_SHADER := preload("res://src/render/surface.gdshader")
const SHADOW_SHADER := preload("res://src/render/soft_shadow.gdshader")

const WALL_H := 4.6
const TUBE_ROWS: Array = [-7.5, -2.5, 2.2, 6.4]
const HALL_TUBE_ROWS: Array = [-11.0, -5.5, 0.0, 5.5, 11.0]
const PIPE_H := 0.085
const PIPE_TILE := 1.5  # Metres of pipe in the pipe texture
const CURB_TILE := 0.8  # Four red and four white blocks

var _track_root: Node3D
var _ceiling_node: Node3D
var _parts: Dictionary = {} # Texture name ("" for plain paint) -> VenueMesh
var _ceiling_parts: Dictionary = {}
var _shadows: VenueMesh
var _tubes: Array = []
var _car_shadow: MeshInstance3D


## On hilly tracks a soft shadow stays on the ground below the car, which is what shows that it is in the air.
func place_car_shadow(track: TrackData, state: VehicleState) -> void:
	if _car_shadow == null:
		return
	var at: Vector3 = state.render_position
	var basis := Basis(state.render_orientation)
	var ground: float = track.get_drawn_height(Vector2(at.x, at.z))
	var n: Vector3 = track.ground_normal
	var ahead: Vector3 = (-basis.z - n * n.dot(-basis.z)).normalized()
	var spread: float = 1.0 + clamp((at.y - ground - 0.05) * 1.5, 0.0, 0.5)
	_car_shadow.global_transform = Transform3D(Basis(ahead.cross(n) * spread, n, -ahead * spread), Vector3(at.x, ground, at.z) + n * 0.008)


func set_ceiling_visible(vis: bool) -> void:
	if _ceiling_node != null:
		_ceiling_node.visible = vis


func build_track(track: TrackData, surface_data: Dictionary) -> void:
	if _track_root != null:
		_track_root.queue_free()
	_ceiling_node = null
	_track_root = Node3D.new()
	_track_root.name = "TrackGeometry"
	add_child(_track_root)
	_parts.clear()
	_ceiling_parts.clear()
	_tubes = TUBE_ROWS if track.has_club_props else ([] if track.has_grass or track.has_relief else HALL_TUBE_ROWS)
	_shadows = VenueMesh.new()

	var stripe: Color = _color(surface_data.get("stripe_color", [0.92, 0.92, 0.94]))
	_add_surface(track, surface_data)
	if track.has_relief and not track.has_walls_on_dirt:
		_add_fence(track)
		_add_crest_markers(track)
	else:
		_add_pipes(track, stripe)
		_add_posts(track)
	for outline in track.tarps:
		_part("tarp").polygon(outline, 0.006, Color.WHITE, 2.6)
	for disc in track.apex_discs:
		var r: float = disc["radius"]
		_part().cone(Vector3(disc["pos"].x, 0.0, disc["pos"].y), r, r * 0.72, disc["height"], Color(0.98, 0.48, 0.08), 24)
		_shadows.shadow_rect(Vector3(disc["pos"].x, 0.002, disc["pos"].y), Vector2(r, r) * 1.6, 0.12)
	for arrow in track.direction_arrows:
		_add_direction_arrow(arrow["pos"], arrow["dir"], stripe, 1.6 if track.has_walls_on_dirt else 1.0, track.get_drawn_height(arrow["pos"]))
	if track.timing_gates.size() > 0:
		_add_start_finish(track, not track.has_club_props and not track.has_relief)

	if track.has_club_props:
		_add_carcar_hall(track)
	else:
		if track.has_relief:
			_add_countryside(track, _color(surface_data.get("infield_color", [0.24, 0.33, 0.15])))
		elif not track.has_grass:
			_add_plain_hall(track)
		var apron := Vector2(track.half_width + 13.0, track.half_depth + 13.0)
		var grass: Color = _color(surface_data.get("infield_color", [0.16, 0.18, 0.22])) * 1.9
		var hole: Vector2 = -track.relief_origin # Hilly ground may dip below the apron, so it goes round it
		for r in ([Rect2(-apron, apron * 2.0)] if not track.has_relief else [Rect2(-apron.x, -apron.y, apron.x * 2.0, apron.y - hole.y), Rect2(-apron.x, hole.y, apron.x * 2.0, apron.y - hole.y),
				Rect2(-apron.x, -hole.y, apron.x - hole.x, hole.y * 2.0), Rect2(hole.x, -hole.y, apron.x - hole.x, hole.y * 2.0)]):
			_part("grime").quad(Vector3(r.position.x, -0.015, r.position.y), Vector3(r.size.x, 0, 0), Vector3(0, 0, r.size.y), Vector3.UP, grass, Rect2((r.position + apron) / 8.0, r.size / 8.0))
		var deck := Vector3(track.rostrum_pos.x, track.rostrum_pos.y - 1.4, track.rostrum_pos.z + 0.5)
		_part().box(Vector3(7.5, 0.2, 1.6), deck, Color(0.22, 0.25, 0.30))

	for key in _parts:
		_parts[key].commit(_track_root, _material(key))
	if _ceiling_node != null:
		for key in _ceiling_parts:
			_ceiling_parts[key].commit(_ceiling_node, _material(key))
	var shadow_mat := ShaderMaterial.new()
	shadow_mat.shader = SHADOW_SHADER
	_shadows.commit(_track_root, shadow_mat)
	_car_shadow = null
	if track.has_relief:
		var under := VenueMesh.new()
		under.shadow_rect(Vector3.ZERO, Vector2(0.16, 0.36), 0.05)
		_car_shadow = under.commit(_track_root, shadow_mat)
	_parts.clear()
	_ceiling_parts.clear()


func _part(texture: String = "", store: Dictionary = _parts) -> VenueMesh:
	if not store.has(texture):
		store[texture] = VenueMesh.new(_tubes)
	return store[texture]


func _material(texture: String) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = VENUE_SHADER
	if texture != "":
		mat.set_shader_parameter("tex", load(TEXTURES % texture))
	return mat


static func _color(a: Array) -> Color:
	return Color(a[0], a[1], a[2])


# --- Circuit ---

func _add_surface(track: TrackData, surface_data: Dictionary) -> void:
	var half := Vector2(track.half_width + 0.2, track.half_depth + 0.2)
	var mesh := VenueMesh.new(_tubes)
	if track.has_relief:
		mesh.terrain(track, _color(surface_data["surface_color"]), _color(surface_data["infield_color"]))
	elif track.has_grass:
		_add_lane(track, mesh, surface_data)
	elif track.lane_half_width > 0.0: # Bare floor shows either side of the carpet lane
		_part("floor").quad(Vector3(-half.x, -0.004, -half.y), Vector3(half.x * 2.0, 0, 0), Vector3(0, 0, half.y * 2.0), Vector3.UP, Color(0.62, 0.62, 0.60), Rect2(Vector2.ZERO, half / 4.0))
		mesh.ribbon(Array(track.centre_line), -track.lane_half_width, track.lane_half_width, 0.0, _color(surface_data.get("surface_color", [0.11, 0.12, 0.14])))
	else:
		mesh.quad(Vector3(-half.x, 0, -half.y), Vector3(half.x * 2.0, 0, 0), Vector3(0, 0, half.y * 2.0), Vector3.UP,
			_color(surface_data.get("surface_color", [0.11, 0.12, 0.14])).lerp(Color(0.115, 0.115, 0.115), 0.6 if track.has_club_props else 0.0), Rect2(-half, half * 2.0))
	var mat := ShaderMaterial.new()
	mat.shader = SURFACE_SHADER
	mat.set_shader_parameter("grain", load(TEXTURES % "carpet"))
	mat.set_shader_parameter("wear", load(TEXTURES % "grime"))
	if track.has_relief:
		mat.set_shader_parameter("grain_size", 1.3)
		mat.set_shader_parameter("wear_size", 5.0)
	elif surface_data.get("id", "") == "outdoor_asphalt":
		mat.set_shader_parameter("grain_size", 1.6)
	mesh.commit(_track_root, mat)


## Low boards round a dirt circuit, standing in the grass bank.
func _add_fence(track: TrackData) -> void:
	var edge: Array = _spaced(track.get_outer_perimeter_points(), true)
	for i in range(edge.size()):
		var a: Vector2 = edge[i]
		var b: Vector2 = edge[(i + 1) % edge.size()]
		var mid: Vector2 = (a + b) * 0.5
		var top: float = track.get_drawn_height(mid) + 0.11
		var paint := Color(0.62, 0.49, 0.33) if i % 2 == 0 else Color(0.55, 0.43, 0.29)
		_part().box(Vector3(0.05, top + 0.05, a.distance_to(b)), Vector3(mid.x, (top - 0.05) * 0.5, mid.y), paint, atan2(b.x - a.x, b.y - a.y))


## Thin marker poles beside each crest. Drawn only: they stand in the grass and nothing collides with them.
func _add_crest_markers(track: TrackData) -> void:
	for crest in track.crests:
		var left: float = crest[0]
		var i: int = 0
		while left > track.centre_line[i].distance_to(track.centre_line[i + 1]):
			left -= track.centre_line[i].distance_to(track.centre_line[i + 1])
			i += 1
		var across: Vector2 = (track.centre_line[i + 1] - track.centre_line[i]).normalized().orthogonal()
		for side in [-1.0, 1.0]:
			var p: Vector2 = track.centre_line[i] + across * side * (track.lane_half_width + 0.75)
			var foot: float = track.get_drawn_height(p)
			for k in range(4):
				_part().box(Vector3(0.035, 0.12, 0.035), Vector3(p.x, foot + 0.06 + k * 0.12, p.y), Color(0.90, 0.20, 0.12) if k % 2 == 1 else Color(0.94, 0.94, 0.92))


## Bushes and trees in the grass outside the boards. Seeded, so they stay put.
func _add_countryside(track: TrackData, grass: Color) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for _i in range(70):
		var p := Vector2(rng.randf_range(-1.0, 1.0) * (track.half_width + 11.0), rng.randf_range(-1.0, 0.7) * (track.half_depth + 11.0))
		if track.get_edge_distance(p) > -1.6 or (p.y > 0.0 and absf(p.x) < track.half_width + 1.6):
			continue
		var at := Vector3(p.x, -0.02, p.y)
		var leaf: Color = grass.lerp(Color(0.13, 0.27, 0.12), rng.randf()) * rng.randf_range(0.85, 1.15)
		if rng.randf() < 0.5:
			var tall: float = rng.randf_range(1.8, 3.6)
			_part().cone(at, 0.10, 0.07, tall * 0.3, Color(0.32, 0.23, 0.15), 6)
			_part().cone(at + Vector3(0, tall * 0.22, 0), tall * 0.26, tall * 0.13, tall * 0.42, leaf, 8)
			_part().cone(at + Vector3(0, tall * 0.52, 0), tall * 0.20, 0.01, tall * 0.48, leaf * 1.06, 8)
		else:
			var wide: float = rng.randf_range(0.25, 0.6)
			_part().cone(at, wide, wide * 0.45, wide * 0.8, leaf, 8)
			_part().cone(at + Vector3(0, wide * 0.8, 0), wide * 0.45, 0.02, wide * 0.2, leaf, 8)


## Asphalt with white edge lines and kerbs, laid over the grass.
func _add_lane(track: TrackData, mesh: VenueMesh, surface_data: Dictionary) -> void:
	var line: Array = Array(track.centre_line)
	var w: float = track.lane_half_width
	mesh.ribbon(line, -w, w, 0.0, _color(surface_data.get("surface_color", [0.22, 0.23, 0.24])))
	for way in [-1.0, 1.0]:
		_part().ribbon(line, way * (w - 0.09), way * (w - 0.02), 0.003, Color(0.86, 0.86, 0.84))
		_part().ribbon(line, way * w, way * (w + TrackData.KERB_WIDTH), 0.004, Color(0.80, 0.14, 0.12),
			track.kerbs[0 if way < 0.0 else 1], Color(0.92, 0.92, 0.90))


## Plain walls round the carpet, clear of the drivers' stand.
func _add_plain_hall(track: TrackData) -> void:
	var x: float = track.half_width + 2.0
	var z0: float = -track.half_depth - 2.0
	var z1: float = track.half_depth + 5.0
	var cream := Color(0.80, 0.80, 0.77)
	var up := Vector3(0, WALL_H, 0)
	_part("wall").quad(Vector3(-x, 0, z0), Vector3(x * 2.0, 0, 0), up, Vector3.BACK, cream, Rect2(0, 0, x / 3.5, 0.65))
	_part("wall").quad(Vector3(-x, 0, z1), Vector3(x * 2.0, 0, 0), up, Vector3.FORWARD, cream, Rect2(0, 0, x / 3.5, 0.65))
	for way in [-1.0, 1.0]:
		_part("wall").quad(Vector3(x * way, 0, z0), Vector3(0, 0, z1 - z0), up, Vector3(-way, 0, 0), cream, Rect2(0, 0, (z1 - z0) / 7.0, 0.65))


func _add_pipes(track: TrackData, stripe: Color) -> void:
	var w: float = TrackData.BARRIER_HALF_WIDTH
	var profile: Array = [[-w, 0.0], [-w, PIPE_H * 0.62], [-w * 0.55, PIPE_H], [w * 0.55, PIPE_H], [w, PIPE_H * 0.62], [w, 0.0]]
	var ground: TrackData = track if track.has_relief else null
	var step: float = 2.0 if ground == null else 0.5
	for strip in track.barrier_strips.slice(0, track.barrier_strips.size() - track.posts.size()): # The posts come last
		var is_curb: bool = strip in track.curb_strips
		var pts: Array = _spaced(strip, false, step)
		_part("curb" if is_curb else "pipe").sweep(pts, false, profile, Color.WHITE if is_curb else stripe, CURB_TILE if is_curb else PIPE_TILE, ground)
		_shadows.shadow_line(pts, false, w, 0.10, 0.002)
	var edge: Array = _spaced(track.get_outer_perimeter_points(), true)
	_part("pipe").sweep(edge, true, profile, stripe, PIPE_TILE)
	_shadows.shadow_line(edge, true, w, 0.10, 0.002)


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


## Slalom posts: two old tires with a coloured cap. Red ones are passed on the far side, blue ones on the near side.
func _add_posts(track: TrackData) -> void:
	for i in range(track.posts.size()):
		var p: Vector2 = track.posts[i]
		var side: float = signf(track.timing_gates.filter(func(g): return g.has("wrong"))[i]["b"].y - p.y)
		var paint := Color(0.90, 0.14, 0.10) if side < 0.0 else Color(0.12, 0.36, 0.92)
		var r: float = TrackData.POST_RADIUS + TrackData.BARRIER_HALF_WIDTH
		for k in range(2):
			_part().cone(Vector3(p.x, 0.055 * k, p.y), r * 0.86, r, 0.027, Color(0.09, 0.09, 0.10), 16)
			_part().cone(Vector3(p.x, 0.055 * k + 0.027, p.y), r, r * 0.86, 0.028, Color(0.12, 0.12, 0.13), 16)
		_part().cone(Vector3(p.x, 0.11, p.y), r * 0.8, r * 0.62, 0.05, paint, 16)
		_shadows.shadow_rect(Vector3(p.x, 0.003, p.y), Vector2(r, r) * 1.5, 0.12)
		# Which side to pass, painted on the ground in the post's colour
		_add_direction_arrow(p + Vector2(0.12, side * 0.85), track.timing_gates.filter(func(g): return g.has("wrong"))[i]["forward"], paint, 1.3)


func _add_direction_arrow(pos: Vector2, dir: Vector2, color: Color, size: float = 1.0, y: float = 0.0) -> void:
	# Two flat strips of tape, dulled into the surface instead of blended
	var angle: float = atan2(dir.x, dir.y)
	var basis := Basis(Vector3.UP, angle)
	for side in [-1.0, 1.0]:
		var at: Vector3 = Vector3(pos.x, y + 0.002 * size, pos.y) + basis * Vector3(side * 0.13, 0.0, -0.04) * size
		if size > 1.0: # Painted on dirt
			_part().box(Vector3(0.07, 0.003, 0.42) * size, at, color, angle + side * -0.65)
		else:
			_part("grime").box(Vector3(0.05, 0.002, 0.42), at, color.darkened(0.25), angle + side * -0.65)


func _add_start_finish(track: TrackData, with_gantry: bool) -> void:
	var gate: Dictionary = track.timing_gates[0]
	var a: Vector2 = gate["a"]
	var b: Vector2 = gate["b"]
	var mid: Vector2 = (a + b) * 0.5
	var length: float = a.distance_to(b)
	var angle: float = atan2(b.x - a.x, b.y - a.y)
	var basis := Basis(Vector3.UP, angle)
	var red := Color(0.86, 0.16, 0.13)

	# Checkered tape over the timing loop
	var rows: int = roundi(length / 0.14)
	for i in range(rows):
		for k in range(2):
			var white: bool = (i + k) % 2 == 0
			var at: Vector3 = Vector3(mid.x, 0.002, mid.y) + basis * Vector3((k - 0.5) * 0.14, 0.0, (i + 0.5) / rows * length - length * 0.5)
			at.y += track.get_drawn_height(Vector2(at.x, at.z))
			_part().box(Vector3(0.14, 0.002, length / rows), at, Color(0.90, 0.90, 0.88) if white else Color(0.07, 0.07, 0.08), angle)

	if with_gantry:
		for pt in [a, b]:
			_part().box(Vector3(0.10, 0.72, 0.10), Vector3(pt.x, 0.36, pt.y), red)
		_part().box(Vector3(0.12, 0.12, length + 0.12), Vector3(mid.x, 0.77, mid.y), Color(0.14, 0.16, 0.20), angle)
	else:
		for pt in [a, b]: # Low markers keep the view from the stand clear
			_part().box(Vector3(0.13, 0.13, 0.13), Vector3(pt.x, 0.065 + track.get_drawn_height(pt), pt.y), red, angle)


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
	var brown := Color(0.55, 0.41, 0.29)
	var across := Vector3(w, 0, 0)
	var deep := Vector3(0, 0, d)

	_part("floor").quad(Vector3(left_x, -0.015, far_z), across, deep, Vector3.UP, Color.WHITE, Rect2(0, 0, w / 8.0, d / 8.0))

	# Far wall: wainscot, lounge windows, plain wall above
	_part("wall").quad(Vector3(left_x, 0, far_z), across, Vector3(0, 1.2, 0), Vector3.BACK, brown * 1.07, Rect2(0, 0, w / 5.0, 0.25))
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
	_part("wall").quad(Vector3(left_x, 0, near_z), across, Vector3(0, 1.4, 0), Vector3.FORWARD, brown * 1.07, Rect2(0, 0, w / 5.0, 0.28))
	_part("mural").quad(Vector3(left_x, 1.4, near_z), across, Vector3(0, WALL_H - 1.4, 0), Vector3.FORWARD, Color.WHITE, Rect2(2, 1, -2, -1))

	_add_stand(track)
	_add_pits(track)
	_add_horseshoe_wing(track, far_z + d * 0.5, d)

	# Orange cones along the stand side
	for i in range(-4, 5):
		var at := Vector3(i * 2.7, 0.0, track.half_depth + 0.42)
		if absf(at.x - track.rostrum_pos.x) > 3.2:
			_part().box(Vector3(0.27, 0.03, 0.27), at + Vector3(0, 0.0, 0), Color(0.90, 0.30, 0.06))
			_part().cone(at, 0.10, 0.025, 0.46, Color(1.0, 0.36, 0.07))
			_shadows.shadow_rect(at + Vector3(0, -0.012, 0), Vector2(0.24, 0.24), 0.14)

	# Ceiling, hidden for the overhead camera
	_ceiling_node = Node3D.new()
	_ceiling_node.name = "HallCeiling"
	_track_root.add_child(_ceiling_node)
	_part("ceiling", _ceiling_parts).quad(Vector3(left_x, WALL_H, far_z), across, deep, Vector3.DOWN, Color.WHITE, Rect2(0, 0, w / 3.0, d / 3.0))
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
	var sx: float = track.rostrum_pos.x
	var sz: float = track.rostrum_pos.z + 0.45
	_part("wall").box(Vector3(5.8, 0.14, 1.55), Vector3(sx, 1.32, sz), wood * 1.07)
	for y in [2.28, 1.84]:
		_part().box(Vector3(5.8, 0.07, 0.05), Vector3(sx, y, sz - 0.74), orange)
	for px in [-2.87, -0.96, 0.96, 2.87]:
		_part().box(Vector3(0.09, 2.32, 0.09), Vector3(sx + px, 1.16, sz - 0.74), orange)
		_part().box(Vector3(0.09, 1.25, 0.09), Vector3(sx + px, 0.62, sz + 0.70), orange)
	for side in [-1.0, 1.0]: # Steps at both ends
		for k in range(5):
			_part().box(Vector3(0.30, 0.05, 1.1), Vector3(sx + side * (3.05 + k * 0.28), 1.12 - k * 0.24, sz + 0.1), wood)
		_part().box(Vector3(0.06, 1.0, 0.06), Vector3(sx + side * 4.25, 0.5, sz - 0.45), wood)
	for k in range(2): # Banners, facing the track
		_part("signs").quad(Vector3(sx + 0.12 + (k - 1) * 2.05, 0.46, sz - 0.80), Vector3(1.85, 0, 0), Vector3(0, 0.78, 0), Vector3.FORWARD, Color.WHITE, Rect2(0.5 + k * 0.5, 1.0, -0.5, -0.414))
	_shadows.shadow_rect(Vector3(sx, -0.012, sz + 0.1), Vector2(5.6, 1.5), 0.5)


## Folding tables with the usual clutter. Seeded, so the pits look the same every time.
func _add_pits(track: TrackData) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tops: Array = [Color(0.90, 0.90, 0.88), Color(0.90, 0.90, 0.88), Color(0.62, 0.63, 0.65), Color(0.44, 0.33, 0.25)]
	var gear: Array = [Color(0.80, 0.14, 0.12), Color(0.13, 0.30, 0.66), Color(0.10, 0.10, 0.12), Color(0.17, 0.18, 0.21), Color(0.95, 0.80, 0.12),
		Color(0.20, 0.72, 0.30), Color(0.95, 0.45, 0.10), Color(0.86, 0.87, 0.88), Color(0.45, 0.22, 0.60), Color(0.60, 0.45, 0.28)]
	var steel := Color(0.36, 0.37, 0.39)
	var places: Array = []
	for i in range(-6, 6): # Two rows ahead of the stand and a few down the left side
		places.append([Vector3(i * 2.25 + 1.1, 0, -track.half_depth - 1.2), 0.0])
		if i % 3 != 0:
			places.append([Vector3(i * 2.25 + 0.6, 0, -track.half_depth - 3.3), 0.0])
	for z in [-3.4, -1.0, 1.4]:
		places.append([Vector3(-track.half_width - 2.4, 0, z), PI * 0.5])

	for place in places:
		var o: Vector3 = place[0]
		var yaw: float = place[1] + rng.randf_range(-0.05, 0.05)
		var b := Basis(Vector3.UP, yaw)
		_part().box(Vector3(1.83, 0.04, 0.76), o + Vector3(0, 0.73, 0), tops[rng.randi() % tops.size()], yaw)
		for lx in [-0.72, 0.72]:
			for lz in [-0.30, 0.30]:
				_part().box(Vector3(0.03, 0.71, 0.03), o + b * Vector3(lx, 0.355, lz), steel, yaw)
		_shadows.shadow_rect(o + Vector3(0, -0.012, 0), Vector2(1.5, 0.5) if place[1] == 0.0 else Vector2(0.5, 1.5), 0.45, 0.8)
		for _i in range(rng.randi_range(4, 8)): # Toolboxes, chargers, tire bags, cars
			var size := Vector3(rng.randf_range(0.10, 0.42), rng.randf_range(0.04, 0.24), rng.randf_range(0.10, 0.30))
			var at := Vector3(rng.randf_range(-0.72, 0.72), 0.75 + size.y * 0.5, rng.randf_range(-0.22, 0.22))
			_part().box(size, o + b * at, gear[rng.randi() % gear.size()], yaw + rng.randf_range(-0.4, 0.4))
		if rng.randf() < 0.8:
			_add_chair(o + b * Vector3(rng.randf_range(-0.5, 0.5), 0, -0.78), yaw + rng.randf_range(-0.5, 0.5), rng.randf() < 0.3)
		if rng.randf() < 0.6: # Bag or bin on the floor
			var s := Vector3(rng.randf_range(0.3, 0.5), rng.randf_range(0.25, 0.5), 0.32)
			_part().box(s, o + b * Vector3(rng.randf_range(-0.6, 0.6), s.y * 0.5, 0.1), gear[rng.randi() % 5], yaw)


func _add_chair(o: Vector3, yaw: float, orange: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	var seat := Color(0.86, 0.36, 0.12) if orange else Color(0.50, 0.45, 0.38)
	_part().box(Vector3(0.42, 0.03, 0.40), o + Vector3(0, 0.44, 0), seat, yaw)
	_part().box(Vector3(0.42, 0.24, 0.03), o + b * Vector3(0, 0.76, -0.20), seat, yaw)
	for lx in [-0.20, 0.20]:
		_part().box(Vector3(0.025, 0.88, 0.025), o + b * Vector3(lx, 0.44, -0.20), Color(0.40, 0.38, 0.35), yaw)
		_part().box(Vector3(0.025, 0.44, 0.025), o + b * Vector3(lx, 0.22, 0.18), Color(0.40, 0.38, 0.35), yaw)
	_shadows.shadow_rect(o + Vector3(0, -0.012, 0), Vector2(0.3, 0.3), 0.2, 0.7)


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
