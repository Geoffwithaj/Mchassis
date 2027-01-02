class_name BodyBuilder
extends RefCounted

## Builds the RC body shell and wheels.
## Each shell is a mesh and three textures made by tools/car_bake from its shape in BodySpecs (real-car dimensions).
## They are stretched here to the chassis; body_baked.gdshader paints them and cuts the wheel openings.

# Bodies replaced by the ones above, for setups saved earlier
const BODY_ALIASES := {"swift_hatch": "vw_golf", "roadster_coupe": "mazda_miata", "civic_fastback": "honda_crx"}

const PAINT_ORDER: Array[String] = [
	"tamiya_blue",
	"rally_red",
	"champ_white",
	"fluoro_yellow",
	"racing_green",
	"gulf_blue",
	"tangerine",
	"gunmetal",
	"deep_blue",
	"turquoise",
	"purple"
]

const PAINT_COLORS := {
	"tamiya_blue": {"name": "Tamiya Racing Blue (PS-16)", "main": Color(0.08, 0.36, 0.86), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.94, 0.94, 0.96)},
	"rally_red": {"name": "Italian Red (PS-2)", "main": Color(0.86, 0.12, 0.14), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.95, 0.95, 0.95)},
	"champ_white": {"name": "Championship White (PS-1)", "main": Color(0.94, 0.94, 0.92), "accent": Color(0.86, 0.14, 0.14), "rim": Color(0.88, 0.16, 0.16)},
	"fluoro_yellow": {"name": "Fluorescent Yellow (PS-27)", "main": Color(0.95, 0.84, 0.08), "accent": Color(0.10, 0.12, 0.16), "rim": Color(0.94, 0.94, 0.95)},
	"racing_green": {"name": "British Racing Green (PS-9)", "main": Color(0.06, 0.34, 0.18), "accent": Color(0.96, 0.95, 0.88), "rim": Color(0.85, 0.72, 0.32)},
	"gulf_blue": {"name": "Heritage Powder Blue", "main": Color(0.32, 0.70, 0.92), "accent": Color(0.96, 0.44, 0.08), "rim": Color(0.96, 0.44, 0.08)},
	"tangerine": {"name": "Orange (PS-7)", "main": Color(0.95, 0.36, 0.06), "accent": Color(0.12, 0.12, 0.14), "rim": Color(0.94, 0.94, 0.95)},
	"gunmetal": {"name": "Gunmetal Metallic (PS-23)", "main": Color(0.24, 0.27, 0.32), "accent": Color(0.20, 0.88, 0.45), "rim": Color(0.72, 0.74, 0.78)},
	"deep_blue": {"name": "Deep Rally Blue, gold wheels", "main": Color(0.03, 0.16, 0.58), "accent": Color(0.93, 0.94, 0.96), "rim": Color(0.83, 0.62, 0.20)},
	"turquoise": {"name": "Turquoise, cream roof", "main": Color(0.24, 0.66, 0.68), "accent": Color(0.95, 0.92, 0.82), "rim": Color(0.90, 0.88, 0.80)},
	"navy": {"name": "Navy Blue (PS-4)", "main": Color(0.05, 0.12, 0.36), "accent": Color(0.93, 0.93, 0.94), "rim": Color(0.90, 0.91, 0.93)},
	"pastel_blue": {"name": "Pastel Blue, cream sides", "main": Color(0.22, 0.55, 0.74), "accent": Color(0.93, 0.89, 0.74), "rim": Color(0.93, 0.89, 0.76)},
	"purple": {"name": "Purple Metallic (PS-18)", "main": Color(0.26, 0.10, 0.50), "accent": Color(0.93, 0.93, 0.96), "rim": Color(0.88, 0.89, 0.92)}
}

# Paint each body starts in, so that no two in a class look alike
const USUAL_PAINT := {
	"mini_cooper": "rally_red", "alpine_a110": "tamiya_blue", "renault_5_turbo": "tangerine", "nissan_s15": "purple",
	"honda_crx": "rally_red", "mazda_miata": "fluoro_yellow", "alfa_giulia_gta": "champ_white", "mini_cooper_s": "deep_blue", "ford_rs200": "champ_white", "swift_sport": "gulf_blue",
	"vw_golf": "rally_red", "ford_escort_mk2": "racing_green", "porsche_911": "gulf_blue", "toyota_gr_yaris": "fluoro_yellow", "honda_s2000": "gunmetal", "fiat_131_abarth": "deep_blue", "vw_karmann_ghia": "navy", "vw_beetle": "pastel_blue", "vw_type2_t1": "turquoise",
	"touring_fwd": "champ_white", "tc_sedan": "tamiya_blue", "tc_coupe": "gunmetal",
	"gt_911_gt3": "tangerine", "gt_mustang": "deep_blue", "gt_corvette": "fluoro_yellow", "gt_r35": "gunmetal",
	"rally_wrx": "deep_blue", "rally_stratos": "rally_red", "rally_rs200": "champ_white", "rally_delta": "fluoro_yellow", "rally_impreza": "gunmetal", "rally_quattro": "tangerine", "rally_i20": "gulf_blue",
	"f1_modern": "rally_red", "f1_2000s": "champ_white", "f1_1990s": "fluoro_yellow"
}

const BAKED := "res://src/car/baked/%s_%s"
const BAKED_SHADER: Shader = preload("res://src/car/body_baked.gdshader")

static var _mesh_cache: Dictionary = {} # Last shell built, so setup changes that keep its shape are free


## Current id for a body, or the default if it is unknown.
static func resolve_body(id: String) -> String:
	id = BODY_ALIASES.get(id, id)
	return id if BodySpecs.has(id) else "ford_rs200"


## Paint colours for a PAINT_COLORS id, or for any custom colour given as "#rrggbb", with its own trim colour if given.
static func get_paint(id: String, trim_color: String = "") -> Dictionary:
	if not id.begins_with("#"):
		return PAINT_COLORS.get(id, PAINT_COLORS["rally_red"])
	var main := Color.from_string(id, Color.WHITE)
	var trim: Color = Color(0.10, 0.12, 0.16) if main.get_luminance() > 0.45 else Color(0.96, 0.96, 0.98)
	if trim_color.begins_with("#"):
		trim = Color.from_string(trim_color, trim)
	return {"name": "Custom", "main": main, "accent": trim, "rim": Color(0.94, 0.94, 0.95)}


## Name with the chassis wheelbase the body is sold for, e.g. "Ford RS200 (225mm)".
static func get_body_label(id: String) -> String:
	if BodySpecs.get_kind(id) == "formula":
		return BodySpecs.get_display_name(id)
	return "%s (%dmm)" % [BodySpecs.get_display_name(id), int(BodySpecs.get_fit_mm(id))]


## Builds the shell into `parent`. Returns {shell: MeshInstance3D, material: ShaderMaterial}.
static func build_body_shell(parent: Node3D, cfg: ChassisConfig) -> Dictionary:
	var style: String = resolve_body(cfg.body_style)
	var spec: Dictionary = BodySpecs.get_spec(style)
	var map := ShellMap.new(spec, cfg)
	var paint: Dictionary = get_paint(cfg.body_color_id, cfg.body_trim_color)
	var open_wheel: bool = BodySpecs.get_kind(style) == "formula"

	var baked: ArrayMesh = load(BAKED % [style, "shell.res"])
	var key: Array = [style, map.to_key()]
	if _mesh_cache.get("key") != key:
		_mesh_cache = {"key": key, "mesh": _fit_baked(baked, map)}

	# Shell space does not depend on the CG, so moving weight around only moves this node
	var body := Node3D.new()
	body.position = Vector3(0.0, -cfg.get_cg_height_m(), -cfg.get_front_axle_dist_m())
	parent.add_child(body)
	var shell := MeshInstance3D.new()
	shell.mesh = _mesh_cache["mesh"]
	var mat := ShaderMaterial.new()
	mat.shader = BAKED_SHADER
	for part in ["color", "finish", "relief"]:
		mat.set_shader_parameter(part + "_map", load(BAKED % [style, part + ".png"]))
	for part in [["paint", paint["main"]], ["accent", paint["accent"]]]:
		mat.set_shader_parameter(part[0], Vector3(part[1].r, part[1].g, part[1].b))
	mat.set_shader_parameter("plate", baked.get_meta("plate"))
	mat.set_shader_parameter("arches", Vector4(0.0, map.wb, -1.0 if open_wheel else map.arch_radius, map.axle_y))
	if not open_wheel:
		var mid: float = map.wheelbase * 0.45
		mat.set_shader_parameter("cabin", Vector4(map.z(lerp(float(spec["front_glass"][0]), float(spec["front_glass"][1]), 0.35)), map.z(spec["rear_glass"][0]), map.y(map.curve("belt", mid, 60.0) + 40.0), map.y(map.curve("top", mid, 28.0) - 90.0)))
		mat.set_shader_parameter("half_width", map.curve("width", mid, 90.0) * map.kx)
	shell.material_override = mat
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(shell)
	if open_wheel:
		FormulaBody.build(body, cfg, paint)
	else:
		_add_parts(body, spec, map, paint)
	return {"shell": shell, "material": mat}


## Stretches a baked right half to the chassis and mirrors it.
static func _fit_baked(source: ArrayMesh, map: ShellMap) -> ArrayMesh:
	var arrays: Array = source.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var half: int = verts.size()
	for i in range(half):
		var p: Vector3 = verts[i]
		verts[i] = Vector3(p.x * map.kx, p.y * map.k, map.z(p.z))
	var flip := Transform3D(Basis.from_scale(Vector3(-1.0, 1.0, 1.0)), Vector3.ZERO)
	verts.append_array(flip * verts)
	normals.append_array(flip * normals)
	uv.append_array(uv)
	var count: int = indices.size()
	for i in range(0, count, 3):
		indices.append_array([indices[i] + half, indices[i + 2] + half, indices[i + 1] + half])
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = normals
	out[Mesh.ARRAY_TEX_UV] = uv
	out[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	return mesh


## Converts real-car millimetres to shell space (metres, origin on the ground under the front axle), stretching between the axles to the chassis wheelbase.
class ShellMap:
	var spec: Dictionary
	var k: float
	var kx: float
	var wheelbase: float
	var wb: float
	var arch_radius: float
	var axle_y: float
	var flare: float
	var nose: float
	var tail: float

	func _init(s: Dictionary, cfg: ChassisConfig) -> void:
		spec = s
		wb = cfg.get_wheelbase_m()
		if s.get("kind") == "formula": # Baked at ten times model size, and not widened to cover the wheels
			k = 0.0001
			kx = k
			wheelbase = 2640.0
			return
		k = 0.001 / float(s["scale"])
		wheelbase = s["wheelbase"]
		var tire_r: float = max(cfg.get_tire_radius_m(true), cfg.get_tire_radius_m(false))
		arch_radius = tire_r + 0.0035
		axle_y = tire_r
		flare = s["flare"]
		# The flares just cover the tires
		var widest: float = 0.0
		for p in s["width"]:
			widest = max(widest, float(p[1]))
		kx = (cfg.get_overall_width_m() * 0.5 + 0.001 - flare) / widest
		nose = s["top"][0][0]
		tail = s["top"][-1][0]

	func to_key() -> Array:
		return [k, kx, wb, arch_radius]

	func z(real: float) -> float:
		if real < 0.0:
			return real * k
		if real > wheelbase:
			return wb + (real - wheelbase) * k
		return real / wheelbase * wb

	func y(real: float) -> float:
		return real * k

	func at(x_real: float, y_real: float, z_real: float) -> Vector3:
		return Vector3(x_real * kx, y(y_real), z(z_real))

	## Curve value at z, with its corners rounded over +-soft millimetres.
	func curve(name: String, zr: float, soft: float) -> float:
		var pts: Array = spec[name]
		var sum: float = 0.0
		for i in range(-2, 3):
			sum += BodySpecs.height(pts, zr + float(i) * 0.5 * soft)
		return sum * 0.2


## How far the outer corners of the nose (0) or tail (1) are swept back, in real-car millimetres.
static func _corner_sweep(spec: Dictionary, end: int) -> float:
	return min(float(spec.get("corners", [150, 120])[end]), (0.85 - float(spec["bow"][end]) / 350.0) * 250.0)


## Everything standing proud of the shell: mirrors, wings, lamp pods, cockpit, body posts.
static func _add_parts(parent: Node3D, spec: Dictionary, map: ShellMap, paint: Dictionary) -> void:
	var paint_mat := _make_material(paint["main"], 0.22, 0.12)
	paint_mat.clearcoat_enabled = true
	paint_mat.clearcoat = 1.0
	var accent_mat := _make_material(paint["accent"], 0.25, 0.1)
	var trim_mat := _make_material(Color(0.03, 0.03, 0.035), 0.6, 0.0)
	var chrome_mat := _make_material(Color(0.82, 0.84, 0.87), 0.16, 0.85)
	var lamp_mat := _make_material(Color(0.95, 0.96, 0.92), 0.08, 0.0)
	lamp_mat.emission_enabled = true
	var dish_mat := _make_material(Color(0.72, 0.75, 0.80), 0.12, 0.6)
	lamp_mat.emission = Color(1.0, 0.96, 0.85)
	lamp_mat.emission_energy_multiplier = 0.4

	# Chassis tub, seen through the wheel openings
	parent.add_child(_make_box(Vector3(0.088, 0.018, map.wb + 0.030), Vector3(0.0, 0.017, map.wb * 0.5), trim_mat))

	var mats := {"paint": paint_mat, "accent": accent_mat, "trim": trim_mat, "chrome": chrome_mat}
	for p in spec["parts"]:
		var mat: Material = mats[p[-1]]
		match p[0]:
			"mirrors": # z, y
				_add_mirrors(parent, map, p[1], p[2], mat)
			"blade": # z, y, half width, chord, tilt in degrees
				_add_blade(parent, map, p[1], p[2], p[3], p[4], p[5], mat)
			"ends": # x, y, z of a box on each side, then its size in model mm
				for side in ([-1.0, 1.0] if p[1] > 0 else [0.0]):
					parent.add_child(_make_box(Vector3(p[4], p[5], p[6]) * 0.001, map.at(side * p[1], p[2], p[3]), mat))
			"lamp": # x, y, z, radius
				for side in ([-1.0, 1.0] if p[1] > 0 else [0.0]):
					_add_lamp(parent, map.at(side * p[1], p[2], p[3]), p[4] * map.k, mat, dish_mat, lamp_mat, 0.55 if p[-1] == "paint" else 0.0)
	if spec.has("open"):
		_add_cockpit(parent, map, spec["open"], trim_mat, paint_mat, chrome_mat, accent_mat)

	# Body posts with clips
	for zr in [-30.0, map.wheelbase + 60.0]:
		var deck: float = map.curve("top", zr, 28.0)
		for side in [-1.0, 1.0]:
			var post := MeshInstance3D.new()
			var pc := CylinderMesh.new()
			pc.top_radius = 0.0016
			pc.bottom_radius = 0.0016
			pc.height = 0.012
			pc.radial_segments = 8
			pc.rings = 1
			post.mesh = pc
			post.position = map.at(side * 330.0, deck, zr) + Vector3(0.0, 0.003, 0.0)
			post.material_override = trim_mat
			parent.add_child(post)
			parent.add_child(_make_box(Vector3(0.0008, 0.0008, 0.011), post.position + Vector3(side * 0.0018, 0.0015, 0.003), chrome_mat))


static func _make_material(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func _add_mirrors(parent: Node3D, map: ShellMap, zr: float, yr: float, mat: Material) -> void:
	var x: float = map.curve("width", zr, 90.0) * 0.965 # Shoulder
	var face_mat := _make_material(Color(0.42, 0.46, 0.50), 0.08, 0.9)
	for side in [-1.0, 1.0]:
		var at: Vector3 = map.at(side * x, yr, zr) + Vector3(side * 0.0045, 0.0005, 0.0)
		var pod := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 1.0
		sm.height = 2.0
		sm.radial_segments = 14
		sm.rings = 8
		# A rounded box: flat at the back where the glass sits, rounded in front
		var a: Array = sm.get_mesh_arrays()
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		for i in range(verts.size()):
			var p: Vector3 = verts[i]
			var q := Vector3(signf(p.x) * pow(absf(p.x), 0.6), signf(p.y) * pow(absf(p.y), 0.6), minf(p.z, 0.35))
			normals[i] = (Vector3(p.x, p.y, p.z * 1.6) if p.z < 0.35 else Vector3.BACK).normalized()
			verts[i] = q * Vector3(0.0068, 0.0043, 0.0062)
		a[Mesh.ARRAY_VERTEX] = verts
		a[Mesh.ARRAY_NORMAL] = normals
		pod.mesh = ArrayMesh.new()
		pod.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		pod.position = at
		pod.rotation.y = -side * 0.12
		pod.material_override = mat
		parent.add_child(pod)
		parent.add_child(_make_box(Vector3(0.0106, 0.0062, 0.0004), at + Vector3(0.0, 0.0, 0.0023), face_mat))
		parent.add_child(_make_box(Vector3(0.005, 0.0016, 0.004), at + Vector3(-side * 0.006, -0.0026, 0.0), mat))


## Wing or lip spoiler: a thin aerofoil across the car.
static func _add_blade(parent: Node3D, map: ShellMap, zr: float, yr: float, half_x: float, chord: float, tilt_deg: float, mat: Material) -> void:
	# Thickness and camber along the chord, as shares of it
	const PROFILE := [[0.0, 0.0, 0.0], [0.03, 0.022, 0.018], [0.10, 0.046, 0.030], [0.25, 0.066, 0.046], [0.45, 0.066, 0.055], [0.70, 0.044, 0.045], [0.92, 0.016, 0.018], [1.0, 0.004, 0.0]]
	var outline := PackedVector2Array() # Round the wing: over the top to the back, then underneath to the front
	for i in range(PROFILE.size()):
		outline.append(Vector2(PROFILE[i][0] - 0.5, PROFILE[i][1] * 0.55 - PROFILE[i][2]))
	for i in range(PROFILE.size() - 2, 0, -1):
		outline.append(Vector2(PROFILE[i][0] - 0.5, -PROFILE[i][1] * 0.55 - PROFILE[i][2]))
	var size: float = chord * map.k
	var thick: float = maxf(size, 0.016) # A small lip still has some body
	var half: float = half_x * map.kx
	var n: int = outline.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for side in [-1.0, 1.0]:
		for i in range(n):
			var p: Vector2 = outline[i]
			var along: Vector2 = outline[(i + 1) % n] - outline[posmod(i - 1, n)]
			verts.append(Vector3(side * half, p.y * thick, p.x * size))
			normals.append(Vector3(0.0, along.x * size, -along.y * thick).normalized() if i != PROFILE.size() - 1 else Vector3.UP)
	for i in range(n):
		var j: int = (i + 1) % n
		indices.append_array([i, i + n, j, j, i + n, j + n])
	for side in range(2): # Closed tips
		var first: int = verts.size()
		for i in range(n):
			verts.append(verts[side * n + i])
			normals.append(Vector3(side * 2.0 - 1.0, 0.0, 0.0))
		for i in range(1, n - 1):
			indices.append_array([first, first + i, first + i + 1])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var m := MeshInstance3D.new()
	m.mesh = ArrayMesh.new()
	m.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.material_override = mat
	m.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-tilt_deg)), map.at(0.0, yr, zr))
	parent.add_child(m)


## Round lamp: housing, chrome dish and a bright bulb. Lamps in the paint colour lie back in the fender, the rest stand on the bumper.
static func _add_lamp(parent: Node3D, pos: Vector3, radius: float, shell_mat: Material, dish_mat: Material, bulb_mat: Material, lean: float) -> void:
	var turn := Basis(Vector3.RIGHT, -PI * 0.5 + lean)
	for part in [[1.0, 1.0, 0.0100, 0.0, shell_mat], [0.88, 0.84, 0.0010, 0.0052, dish_mat], [0.42, 0.34, 0.0006, 0.0060, bulb_mat]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = radius * part[1]
		c.bottom_radius = radius * part[0]
		c.height = part[2]
		c.radial_segments = 20
		c.rings = 1
		m.mesh = c
		m.transform = Transform3D(turn, pos + turn.y * float(part[3]))
		m.material_override = part[4]
		parent.add_child(m)


## Open two-seater cabin: windscreen, seats, driver and roll hoop.
static func _add_cockpit(parent: Node3D, map: ShellMap, screen_line: Array, trim_mat: Material, paint_mat: Material, chrome_mat: Material, helmet_mat: Material) -> void:
	var screen_mat := _make_material(Color(0.10, 0.14, 0.17, 0.45), 0.05, 0.2)
	screen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var z0: float = screen_line[0]
	var y0: float = screen_line[2]
	var visor_mat := _make_material(Color(0.02, 0.03, 0.04), 0.05, 0.35)

	# Curved windscreen: [from, to] across the car and up the screen for the glass and its frame
	for part in [[-1.0, 1.0, 0.0, 0.94, screen_mat], [-1.0, -0.93, 0.0, 1.0, paint_mat], [0.93, 1.0, 0.0, 1.0, paint_mat], [-1.0, 1.0, 0.92, 1.0, paint_mat]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n: int = 10
		var prev_low := Vector3.ZERO
		var prev_high := Vector3.ZERO
		for i in range(n + 1):
			var u: float = lerp(float(part[0]), float(part[1]), float(i) / float(n))
			var low: Vector3 = map.at(u * 700.0, y0, z0 + 150.0 * u * u)
			var high: Vector3 = map.at(u * 570.0, screen_line[3], screen_line[1] + 110.0 * u * u)
			var p_low: Vector3 = low.lerp(high, part[2])
			var p_high: Vector3 = low.lerp(high, part[3])
			if i > 0:
				_add_quad(st, prev_low, prev_high, p_high, p_low)
			prev_low = p_low
			prev_high = p_high
		st.generate_normals()
		var screen := MeshInstance3D.new()
		screen.mesh = st.commit()
		screen.material_override = part[4]
		parent.add_child(screen)

	for side in [-1.0, 1.0]:
		var seat := _make_box(Vector3(0.036, 0.022, 0.009), map.at(side * 300.0, y0 + 80.0, z0 + 1020.0), trim_mat)
		seat.rotation.x = 0.2
		parent.add_child(seat)
		var hoop := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.0125
		tm.outer_radius = 0.0155
		tm.rings = 20
		tm.ring_segments = 8
		hoop.mesh = tm
		hoop.rotation.x = PI * 0.5
		hoop.position = map.at(side * 300.0, y0 + 130.0, z0 + 1150.0)
		hoop.material_override = chrome_mat
		parent.add_child(hoop)

	# Driver
	var helmet := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.0125
	hm.height = 0.026
	hm.radial_segments = 20
	hm.rings = 10
	helmet.mesh = hm
	helmet.position = map.at(-300.0, y0 + 210.0, z0 + 880.0)
	helmet.material_override = helmet_mat
	parent.add_child(helmet)
	parent.add_child(_make_box(Vector3(0.019, 0.007, 0.006), helmet.position + Vector3(0.0, 0.001, -0.0105), visor_mat))
	parent.add_child(_make_box(Vector3(0.034, 0.014, 0.016), map.at(-300.0, y0 + 50.0, z0 + 910.0), trim_mat))
	var wheel := MeshInstance3D.new()
	var wm := TorusMesh.new()
	wm.inner_radius = 0.0115
	wm.outer_radius = 0.0135
	wm.rings = 20
	wm.ring_segments = 6
	wheel.mesh = wm
	wheel.rotation.x = deg_to_rad(65.0)
	wheel.position = map.at(-300.0, y0 + 80.0, z0 + 510.0)
	wheel.material_override = trim_mat
	parent.add_child(wheel)


## Rim designs: spokes, half width at the hub, half width at the rim (fractions of the rim radius)
const RIMS := {
	"minilite": [8, 0.13, 0.10],
	"tri": [3, 0.30, 0.20],
	"five": [5, 0.20, 0.15],
	"seven": [7, 0.13, 0.13],
	"mesh": [16, 0.05, 0.045],
	"cross": [4, 0.26, 0.22],
	"ten": [10, 0.06, 0.05],
	"steel": [14, 0.10, 0.20]
}


## Tire and rim, turning about X. The finished face looks towards `side` (-1 left, 1 right).
static func build_wheel_mesh(parent: Node3D, cfg: ChassisConfig, is_front: bool, side: float) -> void:
	var t_rad: float = cfg.get_tire_radius_m(is_front)
	var hw: float = cfg.get_tire_width_m(is_front) * 0.5 * side # Outward
	var paint: Dictionary = get_paint(cfg.body_color_id, cfg.body_trim_color)
	var tire_mat := _make_material(Color(0.115, 0.115, 0.12), 0.68, 0.0)
	tire_mat.set_meta("dirt", 1.0)
	var wall_mat := _make_material(Color(0.15, 0.15, 0.155), 0.55, 0.0)
	wall_mat.set_meta("dirt", 0.9)
	var rim_mat := _make_material(paint["rim"], 0.30, 0.0)
	var well_mat := _make_material((paint["rim"] as Color).darkened(0.72), 0.6, 0.0)
	well_mat.set_meta("shade", 0.6)
	var dark_mat := _make_material(Color(0.06, 0.06, 0.065), 0.6, 0.0)
	dark_mat.set_meta("shade", 0.5)
	var nut_mat := _make_material(Color(0.50, 0.55, 0.64), 0.2, 0.9)

	# Taller sidewall on 60D than on low-profile tires
	var rim: float = t_rad * (0.68 if t_rad > 0.0285 else 0.78)
	var blocks: bool = cfg.front_tire_data.get("no_prep", false)
	var tread: float = t_rad - (0.0022 if blocks else 0.0)
	var wall: float = tread - rim
	# One rounded carcass from bead to bead, bulging a little past the rim
	var carcass: Array = [[-0.80, rim], [-0.95, rim + wall * 0.16], [-1.02, rim + wall * 0.42], [-1.0, rim + wall * 0.68], [-0.92, tread - wall * 0.09], [-0.80, tread - 0.0003], [0.0, tread], [0.80, tread - 0.0003], [0.92, tread - wall * 0.09], [1.0, rim + wall * 0.68], [1.02, rim + wall * 0.42], [0.95, rim + wall * 0.16], [0.80, rim]]
	_add_lathe(parent, carcass.map(func(p): return [p[0] * hw, p[1]]), tire_mat, 36)
	_add_lathe(parent, [[hw * 1.012, rim + wall * 0.62], [hw * 1.05, rim + wall * 0.57], [hw * 1.05, rim + wall * 0.53], [hw * 1.015, rim + wall * 0.48]], wall_mat, 36) # Raised ring on the sidewall
	if blocks:
		_add_tread_blocks(parent, absf(hw), tread, t_rad, wall_mat)
	_add_lathe(parent, [[-hw * 0.55, 0.0], [-hw * 0.55, rim]], dark_mat, 24)

	# Barrel and rolled lip
	_add_lathe(parent, [[hw * 0.10, rim * 0.80], [hw * 0.62, rim * 0.87], [hw * 0.80, rim * 0.90]], well_mat)
	_add_lathe(parent, [[hw * 0.80, rim * 0.90], [hw * 0.96, rim * 0.925], [hw * 1.0, rim * 0.95], [hw * 0.99, rim * 0.985], [hw * 0.90, rim * 1.005]], rim_mat)
	_add_lathe(parent, [[hw * 0.10, 0.0], [hw * 0.10, rim * 0.80]], dark_mat, 24)
	var design: Array = RIMS[BodySpecs.get_spec(resolve_body(cfg.body_style))["rim"]]
	var spokes := SurfaceTool.new()
	var walls := SurfaceTool.new()
	spokes.begin(Mesh.PRIMITIVE_TRIANGLES)
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(design[0]):
		var ang: float = TAU * float(i) / float(design[0])
		var out := Vector3(0.0, cos(ang), sin(ang))
		var across := Vector3(0.0, -sin(ang), cos(ang)) * side
		# Stations from hub to rim: radius, half width, height of the face. Dished towards the hub, with bevelled edges
		var rows: Array = []
		for st in [[0.12, design[1], 0.80], [0.50, lerp(float(design[1]), float(design[2]), 0.55), 0.78], [0.92, design[2], 0.90]]:
			var mid: Vector3 = out * rim * float(st[0])
			var w: float = rim * float(st[1])
			var bevel: float = minf(w * 0.38, rim * 0.035)
			var up := Vector3(hw * float(st[2]), 0.0, 0.0)
			var low := Vector3(hw * (float(st[2]) - 0.10), 0.0, 0.0)
			var deep := Vector3(hw * 0.30, 0.0, 0.0)
			rows.append([mid - across * w + deep, mid - across * w + low, mid - across * (w - bevel) + up, mid + across * (w - bevel) + up, mid + across * w + low, mid + across * w + deep])
		for k in range(2):
			for q in range(5):
				_add_quad(walls if q in [0, 4] else spokes, rows[k][q], rows[k][q + 1], rows[k + 1][q + 1], rows[k + 1][q])
	for part in [[spokes, rim_mat], [walls, _shaded(rim_mat, 0.62)]]:
		part[0].generate_normals()
		var m := MeshInstance3D.new()
		m.mesh = part[0].commit()
		m.material_override = part[1]
		parent.add_child(m)
	_add_lathe(parent, [[hw * 0.4, rim * 0.29], [hw * 0.80, rim * 0.27], [hw * 0.86, rim * 0.24], [hw * 0.86, rim * 0.17], [hw * 0.74, rim * 0.16], [hw * 0.74, 0.0]], rim_mat, 20)
	_add_lathe(parent, [[hw * 0.74, 0.0036], [hw * 0.98, 0.0036], [hw * 1.03, 0.0031], [hw * 1.03, 0.0017]], nut_mat, 6)
	_add_lathe(parent, [[hw * 0.95, 0.0017], [hw * 1.10, 0.0016], [hw * 1.10, 0.0]], dark_mat, 8) # End of the axle


static func _shaded(mat: StandardMaterial3D, shade: float) -> StandardMaterial3D:
	var out: StandardMaterial3D = mat.duplicate()
	out.set_meta("shade", shade)
	return out


## Rows of rubber blocks round a dirt tire, each row set half a step on from the last.
static func _add_tread_blocks(parent: Node3D, half_w: float, inner: float, outer: float, mat: Material) -> void:
	const PER_ROW := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(4):
		var x: float = half_w * (-0.75 + 0.5 * row)
		var hx: float = half_w * (0.21 if row in [0, 3] else 0.18)
		for i in range(PER_ROW):
			var mid: float = TAU * (i + 0.5 * (row % 2)) / PER_ROW
			var c: Array[Vector3] = []
			for r in [inner * 0.99, outer]:
				var half_a: float = TAU / PER_ROW * (0.33 if r == outer else 0.37)
				for k in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
					var a: float = mid + k[1] * half_a
					var drop: float = 0.0008 if r == outer and absf(x + k[0] * hx) > half_w * 0.8 else 0.0
					c.append(Vector3(x + k[0] * hx, cos(a) * (r - drop), sin(a) * (r - drop)))
			_add_quad(st, c[7], c[6], c[5], c[4])
			for k in range(4):
				var n: int = (k + 1) % 4
				_add_quad(st, c[k + 4], c[n + 4], c[n], c[k])
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	parent.add_child(m)


## Revolves [x, radius] points around the X axis, with a hard edge between segments that turn sharply.
static func _add_lathe(parent: Node3D, profile: Array, mat: Material, segments: int = 32) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for i in range(profile.size() - 1):
		var p0 := Vector2(profile[i][0], profile[i][1])
		var p1 := Vector2(profile[i + 1][0], profile[i + 1][1])
		var n: Vector2 = Vector2(p0.y - p1.y, p1.x - p0.x).normalized()
		if n.y < -0.001 or (abs(n.y) <= 0.001 and signf(n.x) != signf(p0.x)):
			n = -n
		var n0: Vector2 = n
		var n1: Vector2 = n
		if i > 0:
			n0 = _soften(n, Vector2(profile[i - 1][0], profile[i - 1][1]), p0)
		if i < profile.size() - 2:
			n1 = _soften(n, p1, Vector2(profile[i + 2][0], profile[i + 2][1]))
		var first: int = verts.size()
		for k in range(segments + 1):
			var ang: float = TAU * float(k) / float(segments)
			var radial := Vector3(0.0, cos(ang), sin(ang))
			verts.append(Vector3(p0.x, 0.0, 0.0) + radial * p0.y)
			normals.append(Vector3(n0.x, 0.0, 0.0) + radial * n0.y)
			verts.append(Vector3(p1.x, 0.0, 0.0) + radial * p1.y)
			normals.append(Vector3(n1.x, 0.0, 0.0) + radial * n1.y)
		for k in range(segments):
			var a: int = first + k * 2
			# Clockwise seen from the side the normal points to
			var facing: float = (verts[a + 1] - verts[a]).cross(verts[a + 2] - verts[a]).dot(normals[a] + normals[a + 1])
			if is_zero_approx(facing):
				facing = (verts[a + 1] - verts[a + 2]).cross(verts[a + 3] - verts[a + 2]).dot(normals[a] + normals[a + 1])
			indices.append_array([a, a + 2, a + 1, a + 1, a + 2, a + 3] if facing > 0.0 else [a, a + 1, a + 2, a + 1, a + 3, a + 2])
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	parent.add_child(m)


## Averages a segment's normal with its neighbour's unless the corner between them is sharp.
static func _soften(n: Vector2, q0: Vector2, q1: Vector2) -> Vector2:
	var other: Vector2 = Vector2(q0.y - q1.y, q1.x - q0.x).normalized()
	if other.dot(n) < 0.0:
		other = -other
	return (n + other).normalized() if other.dot(n) > 0.6 else n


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
