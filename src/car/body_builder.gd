class_name BodyBuilder
extends RefCounted

## Procedural sculpted 3D polycarbonate RC body shell & 5-spoke wheel builder.
## Generates smooth lofted cross-section meshes (SurfaceTool) with clearcoat Lexan paint,
## flush sloped windows, wheel-arch flares aligned to active S/M/L wheelbase,
## shell-specific headlights/grilles/wings, and 5-spoke alloy rims.

const BODY_ORDER: Array[String] = [
	"mini_cooper",
	"swift_hatch",
	"roadster_coupe",
	"civic_fastback",
	"touring_fwd"
]

const BODY_LABELS := {
	"mini_cooper": "Classic Mini Cooper (M-Chassis Icon)",
	"swift_hatch": "Hot Hatch Sport (Swift / Yaris Style)",
	"roadster_coupe": "Classic Roadster Coupe (Low-CG Aero)",
	"civic_fastback": "90s FWD Fastback (CR-X / Civic Style)",
	"touring_fwd": "1:10 FWD Touring (TCR Aero Hatch)"
}

const PAINT_ORDER: Array[String] = [
	"tamiya_blue",
	"rally_red",
	"champ_white",
	"fluoro_yellow",
	"racing_green",
	"gulf_blue",
	"tangerine",
	"gunmetal"
]

const PAINT_COLORS := {
	"tamiya_blue": {"name": "Tamiya Racing Blue (PS-16)", "main": Color(0.08, 0.36, 0.86), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.94, 0.94, 0.96)},
	"rally_red": {"name": "Italian Red (PS-2)", "main": Color(0.86, 0.12, 0.14), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.95, 0.95, 0.95)},
	"champ_white": {"name": "Championship White (PS-1)", "main": Color(0.94, 0.94, 0.92), "accent": Color(0.86, 0.14, 0.14), "rim": Color(0.88, 0.16, 0.16)},
	"fluoro_yellow": {"name": "Fluorescent Yellow (PS-27)", "main": Color(0.95, 0.84, 0.08), "accent": Color(0.10, 0.12, 0.16), "rim": Color(0.14, 0.14, 0.16)},
	"racing_green": {"name": "British Racing Green (PS-9)", "main": Color(0.06, 0.34, 0.18), "accent": Color(0.96, 0.95, 0.88), "rim": Color(0.85, 0.72, 0.32)},
	"gulf_blue": {"name": "Heritage Powder Blue", "main": Color(0.32, 0.70, 0.92), "accent": Color(0.96, 0.44, 0.08), "rim": Color(0.96, 0.44, 0.08)},
	"tangerine": {"name": "Jägermeister Orange (PS-7)", "main": Color(0.95, 0.36, 0.06), "accent": Color(0.12, 0.12, 0.14), "rim": Color(0.94, 0.94, 0.95)},
	"gunmetal": {"name": "Gunmetal Metallic (PS-23)", "main": Color(0.24, 0.27, 0.32), "accent": Color(0.20, 0.88, 0.45), "rim": Color(0.20, 0.88, 0.45)}
}


static func build_body_shell(parent: Node3D, cfg: ChassisConfig) -> Dictionary:
	## Builds the sculpted 3D shell into `parent` and returns {brake_mat: StandardMaterial3D}.
	var wb: float = cfg.get_wheelbase_m()
	var tw: float = cfg.get_overall_width_m()
	var a_front: float = cfg.get_front_axle_dist_m()
	var b_rear: float = cfg.get_rear_axle_dist_m()
	var cg_h: float = cfg.get_cg_height_m()
	var ride_h: float = 0.5 * (cfg.ride_height_front_mm + cfg.ride_height_rear_mm) * 0.001

	var floor_y: float = -(cg_h - ride_h)
	var body_center_z: float = 0.5 * (b_rear - a_front)
	var style: String = cfg.body_style
	if not BODY_LABELS.has(style):
		style = "swift_hatch"

	var paint_info: Dictionary = PAINT_COLORS.get(cfg.body_color_id, PAINT_COLORS["rally_red"])
	var main_col: Color = paint_info["main"]
	var accent_col: Color = paint_info["accent"]

	# Glossy polycarbonate (Lexan) clearcoat paint material
	var paint_mat := StandardMaterial3D.new()
	paint_mat.albedo_color = main_col
	paint_mat.metallic = 0.28
	paint_mat.roughness = 0.18
	paint_mat.clearcoat_enabled = true
	paint_mat.clearcoat = 0.90
	paint_mat.clearcoat_roughness = 0.08
	paint_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var accent_mat := StandardMaterial3D.new()
	accent_mat.albedo_color = accent_col
	accent_mat.metallic = 0.15
	accent_mat.roughness = 0.22
	accent_mat.clearcoat_enabled = true
	accent_mat.clearcoat = 0.80
	accent_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.06, 0.09, 0.14)
	glass_mat.metallic = 0.55
	glass_mat.roughness = 0.08
	glass_mat.clearcoat_enabled = true
	glass_mat.clearcoat = 1.0
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.09, 0.09, 0.11)
	trim_mat.roughness = 0.65

	var chrome_mat := StandardMaterial3D.new()
	chrome_mat.albedo_color = Color(0.90, 0.92, 0.95)
	chrome_mat.metallic = 0.85
	chrome_mat.roughness = 0.18

	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.98, 0.88)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.96, 0.80)
	head_mat.emission_energy_multiplier = 2.0

	var brake_mat := StandardMaterial3D.new()
	brake_mat.albedo_color = Color(0.90, 0.10, 0.10)
	brake_mat.emission_enabled = true
	brake_mat.emission = Color(0.98, 0.12, 0.10)
	brake_mat.emission_energy_multiplier = 0.6

	# Length overhang & width proportional to chassis wheelbase & track
	var total_len: float = wb + (0.095 if style == "mini_cooper" else (0.122 if style == "touring_fwd" else 0.112))
	# The shell has no wheel openings, so it sits just inside the tire faces
	var half_w: float = tw * 0.5 - 0.004
	var base_y: float = floor_y + 0.008

	# 1. Lower Chassis Tub / Undertray (dark fiberglass/carbon look)
	var tub := _make_box(Vector3(tw * 0.66, 0.012, total_len * 0.92), Vector3(0.0, floor_y + 0.007, body_center_z), trim_mat)
	parent.add_child(tub)

	# 2. Sculpted Lofted Polycarbonate Shell
	var profile: Dictionary = _get_shell_profile(style)
	var slices: Array = profile["slices"]
	var body_mesh := _build_lofted_shell(slices, total_len, half_w, base_y, body_center_z)
	var body_inst := MeshInstance3D.new()
	body_inst.mesh = body_mesh
	body_inst.material_override = paint_mat
	parent.add_child(body_inst)

	# 3. Flush Sloped Windows (Windshield, Rear Glass, Side Windows) built directly from cabin slices
	var win_mesh := _build_window_meshes(slices, profile["win_front_idx"], profile["win_rear_idx"], total_len, half_w, base_y, body_center_z)
	var win_inst := MeshInstance3D.new()
	win_inst.mesh = win_mesh
	win_inst.material_override = glass_mat
	parent.add_child(win_inst)

	# 4. Racing Livery Stripes & Contrast Roof (gives unmistakable front/rear orientation from the stand!)
	var roof_s0: Dictionary = slices[profile["roof_start_idx"]]
	var roof_s1: Dictionary = slices[profile["roof_end_idx"]]
	var rz0: float = body_center_z + float(roof_s0["z"]) * total_len
	var rz1: float = body_center_z + float(roof_s1["z"]) * total_len
	var roof_y: float = base_y + max(float(roof_s0["yr"]), float(roof_s1["yr"])) + 0.0018
	var roof_w: float = min(float(roof_s0["wr"]), float(roof_s1["wr"])) * half_w * 1.85
	var roof_len: float = abs(rz1 - rz0) * 0.92

	if style == "mini_cooper":
		# Classic Mini full contrasting roof + twin bonnet racing stripes!
		parent.add_child(_make_box(Vector3(roof_w, 0.004, roof_len), Vector3(0.0, roof_y, 0.5 * (rz0 + rz1)), accent_mat))
		for sx in [-0.022, 0.022]:
			parent.add_child(_make_box(Vector3(0.015, 0.003, total_len * 0.24), Vector3(sx, base_y + float(slices[2]["yr"]) + 0.002, body_center_z - total_len * 0.34), accent_mat))
	else:
		# Sport twin center racing stripe along hood & roof
		var hood_s: Dictionary = slices[2]
		var hood_y: float = base_y + float(hood_s["yr"]) + 0.0025
		for sx in [-0.014, 0.014]:
			parent.add_child(_make_box(Vector3(0.012, 0.003, total_len * 0.25), Vector3(sx, hood_y, body_center_z - total_len * 0.33), accent_mat))
			parent.add_child(_make_box(Vector3(0.012, 0.003, roof_len * 0.94), Vector3(sx, roof_y, 0.5 * (rz0 + rz1)), accent_mat))

	# 5. Wheel-Arch Fender Flares (aligned dynamically to exact active S/M/L wheelbase!)
	var t_rad_f: float = cfg.get_tire_radius_m(true)
	var t_rad_r: float = cfg.get_tire_radius_m(false)
	var arch_xs: Array[float] = [-half_w + 0.002, half_w - 0.002]
	for ax_idx in range(2):
		var az: float = -a_front if ax_idx == 0 else b_rear
		var tr: float = t_rad_f if ax_idx == 0 else t_rad_r
		var arch_y: float = floor_y + tr * 1.15
		for side_x in arch_xs:
			# Subtle black fender lip flare framing each wheel arch
			var flare := _make_box(Vector3(0.008, 0.009, tr * 2.15), Vector3(side_x, arch_y + tr * 0.42, az), trim_mat)
			parent.add_child(flare)

	# 6. Front Splitter, Grille & Shell-Specific Headlights
	var nose_z: float = body_center_z - total_len * 0.50
	var tail_z: float = body_center_z + total_len * 0.50
	var nose_belt_y: float = base_y + float(slices[1]["yb"])
	var tail_belt_y: float = base_y + float(slices[slices.size() - 2]["yb"])

	# Front aero splitter (deeper on Swift & Touring TCR)
	var split_d: float = 0.022 if (style == "touring_fwd" or style == "swift_hatch") else 0.010
	parent.add_child(_make_box(Vector3(half_w * 1.88, 0.005, split_d), Vector3(0.0, base_y + 0.002, nose_z - split_d * 0.25), trim_mat))

	# Front Grille
	var grille_w: float = half_w * (0.78 if style == "mini_cooper" else 1.05)
	var grille_h: float = 0.018 if style == "mini_cooper" else 0.015
	var grille_mat: Material = chrome_mat if style == "mini_cooper" else trim_mat
	parent.add_child(_make_box(Vector3(grille_w, grille_h, 0.008), Vector3(0.0, base_y + 0.017, nose_z - 0.002), grille_mat))

	# Headlights (Round chrome-ring lamps for Mini & Roadster; aggressive swept lamps for Hatch/Fastback/TCR)
	var round_lamps: bool = (style == "mini_cooper" or style == "roadster_coupe")
	for side in [-1.0, 1.0]:
		var lx: float = side * half_w * 0.66
		if round_lamps:
			var bezel := MeshInstance3D.new()
			var bc := CylinderMesh.new()
			bc.top_radius = 0.012
			bc.bottom_radius = 0.012
			bc.height = 0.008
			bc.radial_segments = 16
			bezel.mesh = bc
			bezel.rotation.x = PI * 0.5
			bezel.position = Vector3(lx, nose_belt_y - 0.003, nose_z + 0.001)
			bezel.material_override = chrome_mat
			parent.add_child(bezel)

			var lens := MeshInstance3D.new()
			var lc := CylinderMesh.new()
			lc.top_radius = 0.0095
			lc.bottom_radius = 0.0095
			lc.height = 0.009
			lc.radial_segments = 16
			lens.mesh = lc
			lens.rotation.x = PI * 0.5
			lens.position = Vector3(lx, nose_belt_y - 0.003, nose_z - 0.001)
			lens.material_override = head_mat
			parent.add_child(lens)
		else:
			var hl := _make_box(Vector3(0.030, 0.011, 0.010), Vector3(lx, nose_belt_y - 0.002, nose_z + 0.002), head_mat)
			hl.rotation.y = side * -0.18
			parent.add_child(hl)

		# Rear Taillights
		var tl := _make_box(Vector3(0.032, 0.012, 0.008), Vector3(side * half_w * 0.64, tail_belt_y - 0.002, tail_z - 0.001), brake_mat)
		parent.add_child(tl)

	# 7. Side Mirrors (mounted near A-pillar)
	var mirror_z: float = body_center_z + float(slices[profile["win_front_idx"]]["z"]) * total_len + 0.015
	var mirror_y: float = base_y + float(slices[profile["win_front_idx"]]["yb"]) + 0.008
	for side in [-1.0, 1.0]:
		var mir := _make_box(Vector3(0.014, 0.009, 0.012), Vector3(side * (half_w + 0.005), mirror_y, mirror_z), accent_mat)
		parent.add_child(mir)

	# 8. Rear Diffuser + Shell-Specific Wing / Spoiler with Endplates
	parent.add_child(_make_box(Vector3(half_w * 1.45, 0.010, 0.014), Vector3(0.0, base_y + 0.005, tail_z - 0.002), trim_mat))
	_add_rear_wing(parent, style, half_w, base_y, roof_y, tail_belt_y, tail_z, trim_mat, accent_mat)

	# 9. Tiny Authentic RC Body Post Pins (4 chrome pins on hood & rear!)
	var pin_f_y: float = base_y + float(slices[2]["yr"]) + 0.006
	var pin_r_y: float = base_y + float(slices[slices.size() - 3]["yr"]) + 0.006
	for side in [-1.0, 1.0]:
		parent.add_child(_make_box(Vector3(0.003, 0.010, 0.003), Vector3(side * 0.032, pin_f_y, -a_front + 0.008), chrome_mat))
		parent.add_child(_make_box(Vector3(0.003, 0.010, 0.003), Vector3(side * 0.032, pin_r_y, b_rear - 0.006), chrome_mat))

	return {"brake_mat": brake_mat}


static func build_wheel_mesh(parent: Node3D, cfg: ChassisConfig, is_front: bool) -> void:
	## Builds a detailed RC tire + recessed 5-spoke alloy wheel sized to 60D / 55D / 63mm.
	var t_rad: float = cfg.get_tire_radius_m(is_front)
	var t_wid: float = cfg.get_tire_width_m(is_front)
	var is_60d: bool = t_rad > 0.0285
	var paint_info: Dictionary = PAINT_COLORS.get(cfg.body_color_id, PAINT_COLORS["rally_red"])
	var rim_col: Color = paint_info["rim"]

	var tire_mat := StandardMaterial3D.new()
	tire_mat.albedo_color = Color(0.08, 0.08, 0.09)
	tire_mat.roughness = 0.86

	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = rim_col
	rim_mat.metallic = 0.35
	rim_mat.roughness = 0.25

	var hub_mat := StandardMaterial3D.new()
	hub_mat.albedo_color = Color(0.14, 0.14, 0.16)
	hub_mat.metallic = 0.6
	hub_mat.roughness = 0.3

	# Main rubber tread cylinder
	var tire := MeshInstance3D.new()
	var tcyl := CylinderMesh.new()
	tcyl.top_radius = t_rad
	tcyl.bottom_radius = t_rad
	tcyl.height = t_wid * 0.88
	tcyl.radial_segments = 28
	tire.mesh = tcyl
	tire.rotation.z = PI * 0.5
	tire.material_override = tire_mat
	parent.add_child(tire)

	# Slightly chamfered tire sidewalls (gives rounded real-rubber shoulder profile)
	for sx in [-1.0, 1.0]:
		var sw := MeshInstance3D.new()
		var swc := CylinderMesh.new()
		swc.top_radius = t_rad * (0.94 if sx > 0.0 else 1.0)
		swc.bottom_radius = t_rad * (1.0 if sx > 0.0 else 0.94)
		swc.height = t_wid * 0.12
		swc.radial_segments = 24
		sw.mesh = swc
		sw.rotation.z = PI * 0.5
		sw.position.x = sx * t_wid * 0.48
		sw.material_override = tire_mat
		parent.add_child(sw)

	# Outer rim barrel (smaller wheel ratio on tall-sidewall 60D, larger wheel on low-profile 55D/63mm)
	var rim_rad: float = t_rad * (0.64 if is_60d else 0.77)
	var barrel := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = rim_rad
	bc.bottom_radius = rim_rad
	bc.height = t_wid * 0.96
	bc.radial_segments = 24
	barrel.mesh = bc
	barrel.rotation.z = PI * 0.5
	barrel.material_override = hub_mat
	parent.add_child(barrel)

	# Colored outer rim lip ring
	var lip := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = rim_rad * 1.02
	lc.bottom_radius = rim_rad * 1.02
	lc.height = t_wid * 0.12
	lc.radial_segments = 24
	lip.mesh = lc
	lip.rotation.z = PI * 0.5
	lip.material_override = rim_mat
	# Place lip on both faces so FL/FR/RL/RR all look sharp from outside
	var lip_r := lip.duplicate() as MeshInstance3D
	lip.position.x = -t_wid * 0.46
	lip_r.position.x = t_wid * 0.46
	parent.add_child(lip)
	parent.add_child(lip_r)

	# 5-Spoke Alloy Star (visible wheel spin & diff action!)
	for k in range(5):
		var ang: float = float(k) * TAU / 5.0
		var spoke := MeshInstance3D.new()
		var sb := BoxMesh.new()
		sb.size = Vector3(t_wid + 0.002, rim_rad * 0.95, 0.0038)
		spoke.mesh = sb
		spoke.position = Vector3(0.0, cos(ang) * rim_rad * 0.44, sin(ang) * rim_rad * 0.44)
		spoke.rotation.x = ang
		spoke.material_override = rim_mat
		parent.add_child(spoke)

	# Center Lock Nut
	var nut := MeshInstance3D.new()
	var nc := CylinderMesh.new()
	nc.top_radius = rim_rad * 0.24
	nc.bottom_radius = rim_rad * 0.24
	nc.height = t_wid + 0.004
	nc.radial_segments = 12
	nut.mesh = nc
	nut.rotation.z = PI * 0.5
	nut.material_override = hub_mat
	parent.add_child(nut)


static func _add_rear_wing(
	parent: Node3D,
	style: String,
	half_w: float,
	base_y: float,
	roof_y: float,
	tail_belt_y: float,
	tail_z: float,
	trim_mat: Material,
	accent_mat: Material
) -> void:
	if style == "mini_cooper":
		# Classic subtle roof-edge hatchback lip spoiler
		parent.add_child(_make_box(Vector3(half_w * 1.48, 0.006, 0.022), Vector3(0.0, roof_y + 0.002, tail_z - 0.016), accent_mat))
		return

	var is_roof_wing: bool = (style == "swift_hatch" or style == "civic_fastback")
	var wing_y: float = (roof_y + 0.008) if is_roof_wing else (tail_belt_y + 0.032)
	var wing_z: float = tail_z - (0.014 if is_roof_wing else 0.010)
	var wing_w: float = half_w * (1.76 if style == "touring_fwd" else 1.66)
	var chord: float = 0.034 if style == "touring_fwd" else 0.026

	# Main airfoil blade
	var blade := _make_box(Vector3(wing_w, 0.005, chord), Vector3(0.0, wing_y, wing_z), trim_mat)
	blade.rotation.x = deg_to_rad(11.0)
	parent.add_child(blade)

	# Side endplates & solid wing mounting uprights down to the hatch/trunk deck
	for side in [-1.0, 1.0]:
		parent.add_child(_make_box(Vector3(0.004, 0.020, chord * 1.25), Vector3(side * wing_w * 0.5, wing_y + 0.002, wing_z), accent_mat))
		var strut_h: float = max(wing_y - (tail_belt_y - 0.004), 0.012)
		parent.add_child(_make_box(Vector3(0.004, strut_h, 0.012), Vector3(side * wing_w * 0.28, wing_y - strut_h * 0.5, wing_z - 0.004), trim_mat))


static func _get_shell_profile(style: String) -> Dictionary:
	## Cross-section slices from nose (z=-0.50) to tail (z=+0.50).
	## Each slice: {z, yb (belt height), yr (roof/hood height), wb (bottom w frac), wm (belt w frac), wr (top w frac)}
	if style == "mini_cooper":
		return {
			"win_front_idx": 3, "win_rear_idx": 6,
			"roof_start_idx": 4, "roof_end_idx": 5,
			"slices": [
				{"z": -0.50, "yb": 0.026, "yr": 0.030, "wb": 0.74, "wm": 0.80, "wr": 0.68},
				{"z": -0.45, "yb": 0.044, "yr": 0.050, "wb": 0.90, "wm": 0.98, "wr": 0.84},
				{"z": -0.24, "yb": 0.048, "yr": 0.056, "wb": 0.95, "wm": 1.00, "wr": 0.88},
				{"z": -0.18, "yb": 0.052, "yr": 0.060, "wb": 0.96, "wm": 1.00, "wr": 0.86}, # cowl
				{"z": -0.06, "yb": 0.054, "yr": 0.104, "wb": 0.96, "wm": 1.00, "wr": 0.74}, # roof front
				{"z":  0.34, "yb": 0.054, "yr": 0.102, "wb": 0.96, "wm": 1.00, "wr": 0.74}, # roof rear
				{"z":  0.46, "yb": 0.050, "yr": 0.056, "wb": 0.92, "wm": 0.96, "wr": 0.84}, # rear hatch sill
				{"z":  0.50, "yb": 0.028, "yr": 0.034, "wb": 0.78, "wm": 0.84, "wr": 0.72}
			]
		}
	elif style == "roadster_coupe":
		return {
			"win_front_idx": 3, "win_rear_idx": 6,
			"roof_start_idx": 4, "roof_end_idx": 5,
			"slices": [
				{"z": -0.50, "yb": 0.018, "yr": 0.022, "wb": 0.72, "wm": 0.78, "wr": 0.64},
				{"z": -0.42, "yb": 0.036, "yr": 0.041, "wb": 0.90, "wm": 0.98, "wr": 0.84},
				{"z": -0.18, "yb": 0.044, "yr": 0.049, "wb": 0.95, "wm": 1.00, "wr": 0.88},
				{"z": -0.08, "yb": 0.046, "yr": 0.052, "wb": 0.95, "wm": 1.00, "wr": 0.84}, # long hood cowl
				{"z":  0.08, "yb": 0.048, "yr": 0.086, "wb": 0.95, "wm": 1.00, "wr": 0.68}, # low sleek roof
				{"z":  0.24, "yb": 0.048, "yr": 0.082, "wb": 0.94, "wm": 0.99, "wr": 0.66}, # fastback drop
				{"z":  0.42, "yb": 0.046, "yr": 0.050, "wb": 0.90, "wm": 0.95, "wr": 0.80}, # rear deck
				{"z":  0.50, "yb": 0.026, "yr": 0.032, "wb": 0.74, "wm": 0.80, "wr": 0.68}
			]
		}
	elif style == "civic_fastback":
		return {
			"win_front_idx": 3, "win_rear_idx": 6,
			"roof_start_idx": 4, "roof_end_idx": 5,
			"slices": [
				{"z": -0.50, "yb": 0.019, "yr": 0.023, "wb": 0.76, "wm": 0.82, "wr": 0.70},
				{"z": -0.43, "yb": 0.038, "yr": 0.042, "wb": 0.92, "wm": 0.99, "wr": 0.86},
				{"z": -0.22, "yb": 0.045, "yr": 0.050, "wb": 0.95, "wm": 1.00, "wr": 0.88},
				{"z": -0.15, "yb": 0.048, "yr": 0.054, "wb": 0.96, "wm": 1.00, "wr": 0.86},
				{"z":  0.02, "yb": 0.050, "yr": 0.090, "wb": 0.96, "wm": 1.00, "wr": 0.72},
				{"z":  0.22, "yb": 0.052, "yr": 0.088, "wb": 0.96, "wm": 1.00, "wr": 0.72},
				{"z":  0.47, "yb": 0.054, "yr": 0.060, "wb": 0.92, "wm": 0.96, "wr": 0.84}, # Kammback hatch
				{"z":  0.50, "yb": 0.028, "yr": 0.034, "wb": 0.78, "wm": 0.84, "wr": 0.74}
			]
		}
	elif style == "touring_fwd":
		return {
			"win_front_idx": 3, "win_rear_idx": 6,
			"roof_start_idx": 4, "roof_end_idx": 5,
			"slices": [
				{"z": -0.50, "yb": 0.020, "yr": 0.024, "wb": 0.80, "wm": 0.86, "wr": 0.72},
				{"z": -0.43, "yb": 0.038, "yr": 0.043, "wb": 0.95, "wm": 1.02, "wr": 0.88},
				{"z": -0.22, "yb": 0.044, "yr": 0.050, "wb": 0.98, "wm": 1.02, "wr": 0.90},
				{"z": -0.14, "yb": 0.046, "yr": 0.052, "wb": 0.98, "wm": 1.02, "wr": 0.88},
				{"z":  0.03, "yb": 0.048, "yr": 0.086, "wb": 0.98, "wm": 1.02, "wr": 0.74},
				{"z":  0.24, "yb": 0.050, "yr": 0.085, "wb": 0.98, "wm": 1.02, "wr": 0.74},
				{"z":  0.45, "yb": 0.052, "yr": 0.058, "wb": 0.94, "wm": 0.98, "wr": 0.86},
				{"z":  0.50, "yb": 0.026, "yr": 0.032, "wb": 0.80, "wm": 0.86, "wr": 0.74}
			]
		}
	else:
		# swift_hatch (M-07 Hot Hatch Sport)
		return {
			"win_front_idx": 3, "win_rear_idx": 6,
			"roof_start_idx": 4, "roof_end_idx": 5,
			"slices": [
				{"z": -0.50, "yb": 0.022, "yr": 0.026, "wb": 0.76, "wm": 0.84, "wr": 0.70},
				{"z": -0.44, "yb": 0.042, "yr": 0.047, "wb": 0.92, "wm": 1.00, "wr": 0.86},
				{"z": -0.24, "yb": 0.048, "yr": 0.054, "wb": 0.95, "wm": 1.00, "wr": 0.88},
				{"z": -0.17, "yb": 0.050, "yr": 0.058, "wb": 0.96, "wm": 1.00, "wr": 0.86},
				{"z": -0.02, "yb": 0.052, "yr": 0.096, "wb": 0.96, "wm": 1.00, "wr": 0.74},
				{"z":  0.30, "yb": 0.054, "yr": 0.094, "wb": 0.96, "wm": 1.00, "wr": 0.74},
				{"z":  0.46, "yb": 0.052, "yr": 0.058, "wb": 0.92, "wm": 0.97, "wr": 0.84},
				{"z":  0.50, "yb": 0.028, "yr": 0.034, "wb": 0.78, "wm": 0.84, "wr": 0.72}
			]
		}


static func _slice_ring(s: Dictionary, total_len: float, half_w: float, base_y: float, center_z: float) -> Array[Vector3]:
	var z: float = center_z + float(s["z"]) * total_len
	var yb: float = base_y + float(s["yb"])
	var yr: float = base_y + float(s["yr"])
	var wb: float = float(s["wb"]) * half_w
	var wm: float = float(s["wm"]) * half_w
	var wr: float = float(s["wr"]) * half_w
	var crown: float = 0.0045
	return [
		Vector3(-wb, base_y, z),         # 0: Left sill
		Vector3(-wm, yb, z),             # 1: Left beltline
		Vector3(-wr, yr - crown, z),     # 2: Left roof/hood corner
		Vector3(0.0, yr, z),             # 3: Center top crown
		Vector3(wr, yr - crown, z),      # 4: Right roof/hood corner
		Vector3(wm, yb, z),              # 5: Right beltline
		Vector3(wb, base_y, z)           # 6: Right sill
	]


static func _build_lofted_shell(slices: Array, total_len: float, half_w: float, base_y: float, center_z: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rings: Array = []
	for s in slices:
		rings.append(_slice_ring(s, total_len, half_w, base_y, center_z))

	# Stitch loft quads between consecutive cross-section rings
	for i in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for j in range(r0.size() - 1):
			_add_quad(st, r0[j], r0[j + 1], r1[j + 1], r1[j])

	# Front nose cap
	var rf: Array = rings[0]
	var fc := Vector3(0.0, base_y + 0.014, rf[0].z - 0.002)
	for j in range(rf.size() - 1):
		_add_tri(st, fc, rf[j + 1], rf[j])

	# Rear tail cap
	var rr: Array = rings[rings.size() - 1]
	var rc := Vector3(0.0, base_y + 0.016, rr[0].z + 0.002)
	for j in range(rr.size() - 1):
		_add_tri(st, rc, rr[j], rr[j + 1])

	st.generate_normals()
	return st.commit()


static func _build_window_meshes(
	slices: Array,
	front_idx: int,
	rear_idx: int,
	total_len: float,
	half_w: float,
	base_y: float,
	center_z: float
) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rf0: Array = _slice_ring(slices[front_idx], total_len, half_w, base_y, center_z)
	var rf1: Array = _slice_ring(slices[front_idx + 1], total_len, half_w, base_y, center_z)
	var rr0: Array = _slice_ring(slices[rear_idx - 1], total_len, half_w, base_y, center_z)
	var rr1: Array = _slice_ring(slices[rear_idx], total_len, half_w, base_y, center_z)

	# 1. Crowned Front Windshield (follows 3-point crown rf[2]-rf[3]-rf[4] cleanly with zero body poke-through!)
	var wf_off := Vector3(0.0, 0.0022, -0.0022)
	var wf_bl: Vector3 = rf0[2].lerp(rf0[3], 0.14) + wf_off
	var wf_bc: Vector3 = rf0[3] + wf_off
	var wf_br: Vector3 = rf0[4].lerp(rf0[3], 0.14) + wf_off
	var wf_tl: Vector3 = rf1[2].lerp(rf1[3], 0.14) + wf_off
	var wf_tc: Vector3 = rf1[3] + wf_off
	var wf_tr: Vector3 = rf1[4].lerp(rf1[3], 0.14) + wf_off
	_add_quad(st, wf_bl, wf_tl, wf_tc, wf_bc)
	_add_quad(st, wf_bc, wf_tc, wf_tr, wf_br)

	# 2. Crowned Rear Hatch / Fastback Glass (follows 3-point crown rr[2]-rr[3]-rr[4])
	var wr_off := Vector3(0.0, 0.0022, 0.0022)
	var wr_tl: Vector3 = rr0[2].lerp(rr0[3], 0.16) + wr_off
	var wr_tc: Vector3 = rr0[3] + wr_off
	var wr_tr: Vector3 = rr0[4].lerp(rr0[3], 0.16) + wr_off
	var wr_bl: Vector3 = rr1[2].lerp(rr1[3], 0.16) + wr_off
	var wr_bc: Vector3 = rr1[3] + wr_off
	var wr_br: Vector3 = rr1[4].lerp(rr1[3], 0.16) + wr_off
	_add_quad(st, wr_tl, wr_bl, wr_bc, wr_tc)
	_add_quad(st, wr_tc, wr_bc, wr_br, wr_tr)

	# 3. Left & Right Tumblehome Side Windows (following cabin slope cleanly)
	for side_is_left in [true, false]:
		var bi: int = 1 if side_is_left else 5
		var ti: int = 2 if side_is_left else 4
		var nx: float = -0.0022 if side_is_left else 0.0022
		var p_fb: Vector3 = rf0[bi].lerp(rf1[bi], 0.35) + Vector3(nx, 0.004, 0.0)
		var p_ft: Vector3 = rf1[ti] + Vector3(nx, -0.003, 0.008)
		var p_rt: Vector3 = rr0[ti] + Vector3(nx, -0.003, -0.008)
		var p_rb: Vector3 = rr0[bi].lerp(rr1[bi], 0.45) + Vector3(nx, 0.004, 0.0)
		if side_is_left:
			_add_quad(st, p_fb, p_ft, p_rt, p_rb)
		else:
			_add_quad(st, p_rb, p_rt, p_ft, p_fb)

	st.generate_normals()
	return st.commit()


static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_add_tri(st, a, b, c)
	_add_tri(st, a, c, d)


static func _add_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(b)
	st.add_vertex(c)


static func _make_box(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = sz
	m.mesh = b
	m.position = pos
	m.material_override = mat
	return m
