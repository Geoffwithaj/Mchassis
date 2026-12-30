class_name TrackBuilder
extends Node3D

## Procedurally builds the 3D RC carpet / asphalt circuit visuals directly from TrackData
## so visuals and 500 Hz collision barriers match to the millimeter.

var _track_root: Node3D
var _ceiling_node: Node3D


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

	var surf_arr: Array = surface_data.get("surface_color", [0.11, 0.12, 0.14])
	var stripe_arr: Array = surface_data.get("stripe_color", [0.92, 0.92, 0.94])
	var infield_arr: Array = surface_data.get("infield_color", [0.16, 0.18, 0.22])
	var roughness: float = float(surface_data.get("roughness", 0.92))

	var surf_col := Color(float(surf_arr[0]), float(surf_arr[1]), float(surf_arr[2]))
	var stripe_col := Color(float(stripe_arr[0]), float(stripe_arr[1]), float(stripe_arr[2]))
	var surround_col := Color(float(infield_arr[0]), float(infield_arr[1]), float(infield_arr[2]))

	# 1. Surrounding venue floor (concrete hall floor for CARCAR, or gym/grass apron for other tracks)
	var apron := MeshInstance3D.new()
	var apron_mesh := PlaneMesh.new()
	if track.has_club_props:
		apron_mesh.size = Vector2(64.0, 28.0)
		apron.position = Vector3(-11.0, -0.015, 0.0)
	else:
		apron_mesh.size = Vector2(track.half_width * 2.0 + 26.0, track.half_depth * 2.0 + 26.0)
		apron.position = Vector3(0.0, -0.015, 0.0)
	apron.mesh = apron_mesh
	var apron_mat := StandardMaterial3D.new()
	apron_mat.albedo_color = Color(0.54, 0.55, 0.54) if track.has_club_props else surround_col
	apron_mat.roughness = 0.92
	apron.material_override = apron_mat
	_track_root.add_child(apron)

	# 2. Main racing surface (carpet / asphalt) with subtle grid texture for speed sense
	var surface_node := MeshInstance3D.new()
	var surf_mesh := PlaneMesh.new()
	surf_mesh.size = Vector2(track.half_width * 2.0 + 0.4, track.half_depth * 2.0 + 0.4)
	surface_node.mesh = surf_mesh
	surface_node.position = Vector3(0.0, 0.0, 0.0)
	var surf_mat := StandardMaterial3D.new()
	surf_mat.albedo_color = surf_col
	surf_mat.roughness = roughness
	surf_mat.albedo_texture = _create_surface_texture(surf_col, surface_data.get("id", ""))
	surf_mat.uv1_scale = Vector3(track.half_width * 1.6, track.half_depth * 1.6, 1.0)
	surface_node.material_override = surf_mat
	_track_root.add_child(surface_node)

	# 3. PVC / Click-Track Divider Barriers + White/Yellow Reflective Top Cap
	var barrier_mat := StandardMaterial3D.new()
	barrier_mat.albedo_color = Color(0.92, 0.92, 0.94) if surface_data.get("id", "") == "crc_black_carpet" else Color(0.14, 0.15, 0.18)
	barrier_mat.roughness = 0.55

	var cap_mat := StandardMaterial3D.new()
	cap_mat.albedo_color = stripe_col
	cap_mat.roughness = 0.45

	for strip in track.barrier_strips:
		if not strip in track.curb_strips:
			for i in range(strip.size() - 1):
				_add_barrier_segment(strip[i], strip[i + 1], barrier_mat, cap_mat)
	var perimeter: Array[Vector2] = track.get_outer_perimeter_points()
	for i in range(perimeter.size()):
		_add_barrier_segment(perimeter[i], perimeter[(i + 1) % perimeter.size()], barrier_mat, cap_mat)

	var curb_red := StandardMaterial3D.new()
	curb_red.albedo_color = Color(0.78, 0.10, 0.10)
	curb_red.roughness = 0.5
	for strip in track.curb_strips:
		_add_striped_curb(strip, curb_red, barrier_mat)

	var tarp_mat := StandardMaterial3D.new()
	tarp_mat.albedo_color = Color(0.13, 0.68, 0.76)
	tarp_mat.roughness = 0.6
	for outline in track.tarps:
		_add_tarp(outline, tarp_mat)

	# 4. Bright Orange / Yellow Circular Apex Discs (Curbs)
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color(0.98, 0.48, 0.08)
	disc_mat.roughness = 0.35

	for disc in track.apex_discs:
		var dp: Vector2 = disc["pos"]
		var r: float = float(disc["radius"])
		var h: float = float(disc["height"])
		var m := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = r * 0.72
		cyl.bottom_radius = r
		cyl.height = h
		cyl.radial_segments = 24
		m.mesh = cyl
		m.position = Vector3(dp.x, h * 0.5, dp.y)
		m.material_override = disc_mat
		_track_root.add_child(m)

	# 5. Start/Finish Timing Loop Line & Optional Overhead Gantry
	if track.timing_gates.size() > 0:
		_add_start_finish_gate(track.timing_gates[0], not track.has_club_props)

	# 6. Painted Directional Chevrons on Track
	var arrow_mat := StandardMaterial3D.new()
	arrow_mat.albedo_color = Color(stripe_col.r, stripe_col.g, stripe_col.b, 0.55)
	arrow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	arrow_mat.roughness = 0.85
	for arrow in track.direction_arrows:
		_add_direction_arrow(arrow["pos"], arrow["dir"], arrow_mat)

	# 7. Driver's Stand (Rostrum) & Full Indoor Venue Building for CARCAR Calgary
	if track.has_club_props:
		_add_carcar_building(track)
	else:
		_add_drivers_stand(track.rostrum_pos)

	MeshBatcher.merge_children(_track_root, _ceiling_node)
	if _ceiling_node != null:
		MeshBatcher.merge_children(_ceiling_node)


func _add_carcar_building(track: TrackData) -> void:
	## True-to-scale CARCAR Calgary / Calgary Horseshoe Club indoor hall (28x11m carpet):
	##   +X (Right from stand) : Off-white wall, red exit door, AB/Horseshoe/CA crests + LiveRC timing TV
	##   -Z (Far pit side)     : Pit tables, interior white-framed lounge windows & blue doors
	##   -X (Left from stand)  : Hanging Canadian provincial flags, divider fence, concrete horseshoe club wing
	##   +Z (Behind stand)     : Brown wainscot, Rocky Mountains mural, 5.8m orange stand right at carpet edge
	##   +Y (Ceiling)          : Dark speckled acoustic ceiling with bright fluorescent tube strip banks
	var wall_h: float = 4.6
	var right_x: float = track.half_width + 0.7       # Off-white wall right beside the carpet
	var left_x: float = -track.half_width - 21.0      # Open horseshoe club wing on left
	var far_z: float = -track.half_depth - 4.8        # Behind pit tables + lounge windows
	var near_z: float = track.half_depth + 2.9        # Tight behind the orange driver's stand
	var hall_w: float = right_x - left_x
	var hall_d: float = near_z - far_z
	var hall_cx: float = 0.5 * (right_x + left_x)
	var hall_cz: float = 0.5 * (near_z + far_z)

	var cream_wall := StandardMaterial3D.new()
	cream_wall.albedo_color = Color(0.86, 0.85, 0.81)
	cream_wall.roughness = 0.90

	var concrete_wall := StandardMaterial3D.new()
	concrete_wall.albedo_color = Color(0.70, 0.71, 0.70)
	concrete_wall.roughness = 0.92

	var brown_wainscot := StandardMaterial3D.new()
	brown_wainscot.albedo_color = Color(0.46, 0.35, 0.25)
	brown_wainscot.roughness = 0.88

	var blue_door_mat := StandardMaterial3D.new()
	blue_door_mat.albedo_color = Color(0.24, 0.34, 0.56)
	blue_door_mat.roughness = 0.65

	var window_glass := StandardMaterial3D.new()
	window_glass.albedo_color = Color(0.58, 0.64, 0.68)
	window_glass.metallic = 0.2
	window_glass.roughness = 0.15

	var white_frame := StandardMaterial3D.new()
	white_frame.albedo_color = Color(0.95, 0.95, 0.96)
	white_frame.roughness = 0.4

	# --- A. RIGHT WALL (+X, off-white wall with red door, crests, LiveRC TV & HUDY banner) ---
	_add_box(Vector3(0.3, wall_h, hall_d), Vector3(right_x, wall_h * 0.5, hall_cz), cream_wall)
	var door_mat := StandardMaterial3D.new()
	door_mat.albedo_color = Color(0.76, 0.14, 0.14)
	door_mat.roughness = 0.55
	_add_box(Vector3(0.08, 2.15, 0.95), Vector3(right_x - 0.16, 1.075, near_z - 2.0), door_mat)
	# Wall crests (Alberta blue, Horseshoe emblem, Canada red)
	var ab_mat := StandardMaterial3D.new()
	ab_mat.albedo_color = Color(0.10, 0.28, 0.68)
	var ca_mat := StandardMaterial3D.new()
	ca_mat.albedo_color = Color(0.82, 0.12, 0.14)
	var hs_mat := StandardMaterial3D.new()
	hs_mat.albedo_color = Color(0.72, 0.66, 0.54)
	_add_box(Vector3(0.04, 1.15, 0.68), Vector3(right_x - 0.16, 2.85, -1.6), ca_mat)
	_add_box(Vector3(0.04, 1.20, 0.82), Vector3(right_x - 0.16, 2.85, -2.55), hs_mat)
	_add_box(Vector3(0.04, 1.15, 0.68), Vector3(right_x - 0.16, 2.85, -3.5), ab_mat)
	# Wall-mounted LiveRC timing TV screen (visible in Photo 3!)
	var tv_frame := StandardMaterial3D.new()
	tv_frame.albedo_color = Color(0.08, 0.08, 0.10)
	var tv_screen := StandardMaterial3D.new()
	tv_screen.albedo_color = Color(0.86, 0.93, 0.98)
	tv_screen.emission_enabled = true
	tv_screen.emission = Color(0.78, 0.88, 0.98)
	tv_screen.emission_energy_multiplier = 0.85
	_add_box(Vector3(0.08, 1.15, 1.85), Vector3(right_x - 0.17, 2.95, 0.35), tv_frame)
	_add_box(Vector3(0.09, 1.00, 1.70), Vector3(right_x - 0.19, 2.95, 0.35), tv_screen)

	# --- B. FAR WALL (-Z, behind pit tables: brown wainscot + white-framed lounge windows & blue doors!) ---
	_add_box(Vector3(hall_w, wall_h, 0.3), Vector3(hall_cx, wall_h * 0.5, far_z), cream_wall)
	_add_box(Vector3(hall_w, 1.20, 0.34), Vector3(hall_cx, 0.60, far_z + 0.04), brown_wainscot)
	# Continuous white window band across the pit/lounge wall
	_add_box(Vector3(hall_w - 2.0, 1.45, 0.12), Vector3(hall_cx, 2.05, far_z + 0.16), white_frame)
	for wi in range(-16, 7):
		var wx: float = float(wi) * 1.95
		if wi % 5 == 0:
			# Blue lounge door
			_add_box(Vector3(1.05, 2.15, 0.16), Vector3(wx, 1.075, far_z + 0.18), blue_door_mat)
		else:
			# Interior window pane
			_add_box(Vector3(1.60, 1.18, 0.15), Vector3(wx, 2.05, far_z + 0.18), window_glass)

	# --- C. FAR-LEFT WALL (-X, outer wall of empty concrete horseshoe club) ---
	_add_box(Vector3(0.3, wall_h, hall_d), Vector3(left_x, wall_h * 0.5, hall_cz), concrete_wall)

	# --- D. NEAR WALL (+Z, behind the orange driver's stand — Rocky Mountains mural!) ---
	_add_box(Vector3(hall_w, 1.40, 0.3), Vector3(hall_cx, 0.70, near_z), brown_wainscot)
	var mural_mat := StandardMaterial3D.new()
	mural_mat.albedo_texture = _create_mountain_mural_texture()
	mural_mat.roughness = 0.85
	var mural_h: float = wall_h - 1.40
	var mural_mesh := QuadMesh.new()
	mural_mesh.size = Vector2(hall_w, mural_h)
	var mural := MeshInstance3D.new()
	mural.mesh = mural_mesh
	mural.position = Vector3(hall_cx, 1.40 + mural_h * 0.5, near_z - 0.16)
	mural.rotation.y = PI  # Face -Z into the hall
	mural.material_override = mural_mat
	_track_root.add_child(mural)

	# --- E. ORANGE TWO-TIER DRIVER'S STAND (5.8m wide, right at the near carpet edge!) ---
	var orange_mat := StandardMaterial3D.new()
	orange_mat.albedo_color = Color(0.92, 0.34, 0.10)
	orange_mat.roughness = 0.55
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.58, 0.50, 0.36)
	wood_mat.roughness = 0.82
	var yellow_banner := StandardMaterial3D.new()
	yellow_banner.albedo_color = Color(0.96, 0.82, 0.12)
	var blue_banner := StandardMaterial3D.new()
	blue_banner.albedo_color = Color(0.14, 0.42, 0.76)

	var sx: float = track.rostrum_pos.x
	var sz: float = track.rostrum_pos.z + 0.45
	_add_box(Vector3(5.8, 0.16, 1.55), Vector3(sx, 1.32, sz), wood_mat)        # Plywood deck
	_add_box(Vector3(5.8, 0.07, 0.07), Vector3(sx, 2.28, sz - 0.74), orange_mat) # Top orange rail
	_add_box(Vector3(5.8, 0.05, 0.05), Vector3(sx, 1.82, sz - 0.74), orange_mat) # Mid rail
	for px in [-2.85, -0.95, 0.95, 2.85]:
		_add_box(Vector3(0.09, 2.32, 0.09), Vector3(sx + px, 1.16, sz - 0.74), orange_mat)
	# Front banners (PM Hobbycraft yellow + blue banner)
	_add_box(Vector3(1.8, 0.82, 0.04), Vector3(sx + 1.05, 0.85, sz - 0.78), yellow_banner)
	_add_box(Vector3(1.8, 0.76, 0.04), Vector3(sx - 1.05, 0.85, sz - 0.78), blue_banner)

	# --- F. PIT TABLES, CHAIRS & RUNNER MAT ALONG FAR SIDE (-Z) ---
	var table_top_mat := StandardMaterial3D.new()
	table_top_mat.albedo_color = Color(0.86, 0.87, 0.89)
	table_top_mat.roughness = 0.62
	var table_dark := StandardMaterial3D.new()
	table_dark.albedo_color = Color(0.22, 0.23, 0.26)
	table_dark.roughness = 0.72
	var pit_mat_green := StandardMaterial3D.new()
	pit_mat_green.albedo_color = Color(0.24, 0.42, 0.34)
	pit_mat_green.roughness = 0.92

	_add_box(Vector3(track.half_width * 2.0 + 0.8, 0.01, 3.8), Vector3(0.0, -0.008, -track.half_depth - 2.1), pit_mat_green)

	var table_z: float = -track.half_depth - 1.25
	for i in range(-5, 6):
		var tx: float = float(i) * 2.45
		_add_box(Vector3(1.90, 0.06, 0.74), Vector3(tx, 0.74, table_z), table_top_mat)
		for lx in [-0.82, 0.82]:
			_add_box(Vector3(0.06, 0.72, 0.58), Vector3(tx + lx, 0.36, table_z), table_dark)
		_add_box(Vector3(0.44, 0.44, 0.44), Vector3(tx + 0.15, 0.22, table_z - 0.78), table_dark)

	# --- G. EMPTY CONCRETE HORSESHOE CLUB ARENA ON THE LEFT (-X) + HANGING PROVINCIAL FLAGS ---
	var fence_x: float = -track.half_width - 1.3
	var fence_post_mat := StandardMaterial3D.new()
	fence_post_mat.albedo_color = Color(0.35, 0.37, 0.40)
	fence_post_mat.metallic = 0.3
	_add_box(Vector3(0.05, 0.05, hall_d - 2.0), Vector3(fence_x, 1.02, hall_cz), fence_post_mat)
	_add_box(Vector3(0.05, 0.05, hall_d - 2.0), Vector3(fence_x, 0.52, hall_cz), fence_post_mat)
	for fz in range(-8, 9, 4):
		_add_box(Vector3(0.07, 1.10, 0.07), Vector3(fence_x, 0.55, float(fz)), fence_post_mat)
	_add_box(Vector3(0.05, 0.70, 2.0), Vector3(fence_x + 0.05, 0.60, 2.2), blue_banner)

	# Hanging row of colorful Canadian provincial flags along the horseshoe club side (from Photos 1 & 2!)
	var flag_cols: Array[Color] = [
		Color(0.84, 0.14, 0.16), Color(0.14, 0.32, 0.72), Color(0.95, 0.76, 0.12),
		Color(0.10, 0.52, 0.28), Color(0.86, 0.18, 0.18), Color(0.16, 0.36, 0.78),
		Color(0.92, 0.92, 0.94), Color(0.85, 0.14, 0.16)
	]
	for fi in range(flag_cols.size()):
		var fm := StandardMaterial3D.new()
		fm.albedo_color = flag_cols[fi]
		fm.roughness = 0.8
		_add_box(Vector3(0.03, 0.95, 0.65), Vector3(fence_x - 0.15, wall_h - 0.95, -5.8 + float(fi) * 1.15), fm)

	# Concrete horseshoe lanes & clay pit boxes in the empty left hall
	var clay_mat := StandardMaterial3D.new()
	clay_mat.albedo_color = Color(0.44, 0.38, 0.32)
	clay_mat.roughness = 0.96
	var lane_line_mat := StandardMaterial3D.new()
	lane_line_mat.albedo_color = Color(0.76, 0.77, 0.75)
	lane_line_mat.roughness = 0.85
	for lane_idx in range(5):
		var lx: float = -track.half_width - 4.2 - float(lane_idx) * 3.6
		_add_box(Vector3(1.8, 0.015, 11.2), Vector3(lx, -0.005, 0.0), lane_line_mat)
		for pz in [-5.6, 5.6]:
			_add_box(Vector3(1.55, 0.10, 1.75), Vector3(lx, 0.035, pz), wood_mat)
			_add_box(Vector3(1.35, 0.11, 1.55), Vector3(lx, 0.04, pz), clay_mat)
			_add_box(Vector3(0.04, 0.34, 0.04), Vector3(lx, 0.21, pz), fence_post_mat)

	for pz in [-9.0, 7.2]:
		_add_box(Vector3(0.38, wall_h, 0.38), Vector3(fence_x - 0.25, wall_h * 0.5, pz), concrete_wall)

	# --- H. ORANGE MARSHAL CONES ALONG NEAR STAND WALL ---
	var cone_mat := StandardMaterial3D.new()
	cone_mat.albedo_color = Color(0.98, 0.38, 0.06)
	cone_mat.roughness = 0.45
	var cone_z: float = track.half_depth + 0.38
	for i in range(-4, 5):
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.035
		cm.bottom_radius = 0.12
		cm.height = 0.42
		cm.radial_segments = 12
		cone.mesh = cm
		cone.position = Vector3(float(i) * 2.7, 0.21, cone_z)
		cone.material_override = cone_mat
		_track_root.add_child(cone)

	# --- I. ENCLOSED CEILING + FLUORESCENT TUBE LIGHT BANKS (auto-hidden in Overhead Cam) ---
	_ceiling_node = Node3D.new()
	_ceiling_node.name = "HallCeiling"
	_track_root.add_child(_ceiling_node)

	var ceil_mat := StandardMaterial3D.new()
	ceil_mat.albedo_color = Color(0.24, 0.24, 0.25)
	ceil_mat.roughness = 0.95
	var ceil_box := MeshInstance3D.new()
	var cbm := BoxMesh.new()
	cbm.size = Vector3(hall_w + 0.4, 0.22, hall_d + 0.4)
	ceil_box.mesh = cbm
	ceil_box.position = Vector3(hall_cx, wall_h + 0.11, hall_cz)
	ceil_box.material_override = ceil_mat
	_ceiling_node.add_child(ceil_box)

	var tube_mat := StandardMaterial3D.new()
	tube_mat.albedo_color = Color(1.0, 0.99, 0.96)
	tube_mat.emission_enabled = true
	tube_mat.emission = Color(1.0, 0.98, 0.94)
	tube_mat.emission_energy_multiplier = 2.6

	for lz in [-7.5, -2.5, 2.2, 6.4]:
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(hall_w - 2.4, 0.08, 0.30)
		strip.mesh = sm
		strip.position = Vector3(hall_cx, wall_h - 0.05, lz)
		strip.material_override = tube_mat
		_ceiling_node.add_child(strip)


func _add_box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.position = pos
	m.material_override = mat
	_track_root.add_child(m)
	return m


func _create_mountain_mural_texture() -> ImageTexture:
	## Procedurally paints the iconic blue-sky, snow-capped Rocky Mountains mural behind the stand!
	var w: int = 512
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for x in range(w):
		var nx: float = float(x) / float(w)
		# Multi-harmonic jagged Rocky Mountain ridgeline + green forested foothills
		var peak_h: float = 0.42 + 0.24 * abs(sin(nx * PI * 5.0 + 0.4)) + 0.14 * abs(sin(nx * PI * 13.0 + 1.2)) + 0.06 * sin(nx * PI * 27.0)
		var tree_h: float = 0.18 + 0.08 * sin(nx * PI * 7.0) + 0.04 * sin(nx * PI * 19.0)
		for y in range(h):
			var ny: float = 1.0 - float(y) / float(h) # 0 = bottom, 1 = top
			var col: Color
			if ny < tree_h:
				# Green pine foothills
				var shade: float = 0.85 + 0.15 * sin(nx * 90.0 + ny * 25.0)
				col = Color(0.18 * shade, 0.42 * shade, 0.22 * shade)
			elif ny < peak_h:
				# Grey rocky slopes with bright snow ridges on top faces
				var snow_line: float = peak_h - 0.11 - 0.05 * sin(nx * 35.0)
				var ridge_lit: float = 0.5 + 0.5 * cos(nx * PI * 13.0 + 0.9)
				if ny > snow_line or (ny > tree_h + 0.08 and ridge_lit > 0.62):
					col = Color(0.86, 0.90, 0.94)
				else:
					col = Color(0.42, 0.46, 0.52)
			else:
				# Bright painted mural sky gradient with soft white clouds
				var sky_t: float = clamp((ny - peak_h) / max(1.0 - peak_h, 0.1), 0.0, 1.0)
				col = Color(0.32, 0.60, 0.88).lerp(Color(0.18, 0.44, 0.78), sky_t)
				var cloud: float = sin(nx * PI * 9.0 + ny * 5.0) * sin(nx * PI * 4.0)
				if cloud > 0.45:
					col = col.lerp(Color(0.95, 0.97, 1.0), clamp((cloud - 0.45) * 1.4, 0.0, 0.85))
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


func _add_barrier_segment(a: Vector2, b: Vector2, mat: Material, cap_mat: Material) -> void:
	var diff: Vector2 = b - a
	var length: float = diff.length()
	if length < 0.02:
		return
	var mid: Vector2 = (a + b) * 0.5
	var angle: float = atan2(diff.x, diff.y)

	var body := MeshInstance3D.new()
	var box := BoxMesh.new()
	var bw: float = TrackData.BARRIER_HALF_WIDTH * 2.0
	var bh: float = 0.085
	box.size = Vector3(bw, bh, length + bw * 0.4)
	body.mesh = box
	body.position = Vector3(mid.x, bh * 0.5, mid.y)
	body.rotation.y = angle
	body.material_override = mat
	_track_root.add_child(body)

	# Subtle colored top strip so barriers pop cleanly from the driver's stand
	var cap := MeshInstance3D.new()
	var cbox := BoxMesh.new()
	cbox.size = Vector3(bw * 0.55, 0.012, length + bw * 0.35)
	cap.mesh = cbox
	cap.position = Vector3(mid.x, bh + 0.004, mid.y)
	cap.rotation.y = angle
	cap.material_override = cap_mat
	_track_root.add_child(cap)


## Curved barrier with alternating red and white blocks, like the club's corner curbing.
func _add_striped_curb(points: Array, red: Material, white: Material) -> void:
	const STRIPE := 0.1
	var is_red: bool = true
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var pieces: int = max(1, roundi(a.distance_to(b) / STRIPE))
		for k in range(pieces):
			var p0: Vector2 = a.lerp(b, float(k) / pieces)
			var p1: Vector2 = a.lerp(b, float(k + 1) / pieces)
			var mid: Vector2 = (p0 + p1) * 0.5
			var width: float = TrackData.BARRIER_HALF_WIDTH * 2.0
			var box := _add_box(Vector3(width, 0.085, p0.distance_to(p1) + 0.012), Vector3(mid.x, 0.0425, mid.y), red if is_red else white)
			box.rotation.y = atan2(p1.x - p0.x, p1.y - p0.y)
			is_red = not is_red


func _add_tarp(outline: PackedVector2Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for t in range(0, tris.size(), 3):
		var a: Vector2 = outline[tris[t]]
		var b: Vector2 = outline[tris[t + 1]]
		var c: Vector2 = outline[tris[t + 2]]
		if (b - a).cross(c - a) < 0.0: # Godot front faces are clockwise seen from above
			var swap: Vector2 = b
			b = c
			c = swap
		for p in [a, b, c]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, 0.006, p.y))
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	_track_root.add_child(m)


func _add_start_finish_gate(gate: Dictionary, with_gantry: bool = true) -> void:
	var a: Vector2 = gate["a"]
	var b: Vector2 = gate["b"]
	var diff: Vector2 = b - a
	var length: float = diff.length()
	var mid: Vector2 = (a + b) * 0.5
	var angle: float = atan2(diff.x, diff.y)

	# Checkered timing strip on carpet (flat MyLaps timing loop)
	var strip := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.28, 0.003, length)
	strip.mesh = sm
	strip.position = Vector3(mid.x, 0.0018, mid.y)
	strip.rotation.y = angle
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = _create_checker_texture()
	smat.uv1_scale = Vector3(1.0, length * 2.5, 1.0)
	smat.roughness = 0.6
	strip.material_override = smat
	_track_root.add_child(strip)

	var pylon_mat := StandardMaterial3D.new()
	pylon_mat.albedo_color = Color(0.92, 0.20, 0.16)
	pylon_mat.roughness = 0.4

	if with_gantry:
		var bridge_mat := StandardMaterial3D.new()
		bridge_mat.albedo_color = Color(0.14, 0.16, 0.20)
		bridge_mat.roughness = 0.45

		var pylon_h: float = 0.72
		for pt in [a, b]:
			var pylon := MeshInstance3D.new()
			var pm := BoxMesh.new()
			pm.size = Vector3(0.10, pylon_h, 0.10)
			pylon.mesh = pm
			pylon.position = Vector3(pt.x, pylon_h * 0.5, pt.y)
			pylon.material_override = pylon_mat
			_track_root.add_child(pylon)

		var bridge := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.12, 0.12, length + 0.12)
		bridge.mesh = bm
		bridge.position = Vector3(mid.x, pylon_h + 0.05, mid.y)
		bridge.rotation.y = angle
		bridge.material_override = bridge_mat
		_track_root.add_child(bridge)
	else:
		# Low-profile red timing loop markers on barriers (keeps driver's-stand sightline clear)
		for pt in [a, b]:
			var marker := MeshInstance3D.new()
			var mm := BoxMesh.new()
			mm.size = Vector3(0.14, 0.14, 0.14)
			marker.mesh = mm
			marker.position = Vector3(pt.x, 0.07, pt.y)
			marker.material_override = pylon_mat
			_track_root.add_child(marker)


func _add_direction_arrow(pos: Vector2, dir: Vector2, mat: Material) -> void:
	var d: Vector2 = dir.normalized()
	var angle: float = atan2(d.x, d.y)
	var root := Node3D.new()
	root.position = Vector3(pos.x, 0.003, pos.y)
	root.rotation.y = angle

	for side in [-1.0, 1.0]:
		var arm := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.11, 0.003, 0.55)
		arm.mesh = bm
		arm.position = Vector3(side * 0.18, 0.0, -0.05)
		arm.rotation.y = side * -0.65
		arm.material_override = mat
		root.add_child(arm)

	_track_root.add_child(root)


func _add_drivers_stand(rostrum_pos: Vector3) -> void:
	var stand_mat := StandardMaterial3D.new()
	stand_mat.albedo_color = Color(0.22, 0.25, 0.30)
	stand_mat.roughness = 0.8

	var deck := MeshInstance3D.new()
	var dm := BoxMesh.new()
	dm.size = Vector3(7.5, 0.2, 1.6)
	deck.mesh = dm
	deck.position = Vector3(rostrum_pos.x, rostrum_pos.y - 1.4, rostrum_pos.z + 0.5)
	deck.material_override = stand_mat
	_track_root.add_child(deck)


func _create_surface_texture(base_col: Color, surface_id: String) -> ImageTexture:
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGB8)
	var is_carpet: bool = surface_id != "outdoor_asphalt"
	for y in range(sz):
		for x in range(sz):
			# Deterministic pseudo-noise for carpet weave or asphalt grain (helps speed perception!)
			var h: int = (x * 374761393 + y * 668265263) ^ (x * y * 1274126177)
			var n: float = float(h & 255) / 255.0 - 0.5
			var delta: float = n * (0.045 if is_carpet else 0.075)
			if is_carpet and (y % 8 == 0):
				delta += 0.015 # subtle carpet roll seam weave
			var c := Color(
				clamp(base_col.r + delta, 0.02, 1.0),
				clamp(base_col.g + delta, 0.02, 1.0),
				clamp(base_col.b + delta, 0.02, 1.0)
			)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _create_checker_texture() -> ImageTexture:
	var img := Image.create(16, 16, false, Image.FORMAT_RGB8)
	for y in range(16):
		for x in range(16):
			var dark: bool = ((x / 8) + (y / 8)) % 2 == 0
			img.set_pixel(x, y, Color(0.08, 0.08, 0.09) if dark else Color(0.95, 0.95, 0.96))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
