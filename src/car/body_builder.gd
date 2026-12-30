class_name BodyBuilder
extends RefCounted

## Builds the RC body shell and wheels.
## Shell shapes come from BodySpecs (real-car dimensions). One smooth mesh is lofted per body with flared
## wheel arches at the active wheelbase; body_shell.gdshader paints glass, lamps and panel gaps onto it.

const BODY_ORDER: Array[String] = ["mini_cooper", "honda_crx", "mazda_miata", "vw_golf", "ford_rs200", "touring_fwd"]

const BODY_LABELS := {
	"mini_cooper": "Classic Mini",
	"honda_crx": "Honda CR-X",
	"mazda_miata": "Mazda Miata (MX-5)",
	"vw_golf": "VW Golf GTI Mk2",
	"ford_rs200": "Ford RS200",
	"touring_fwd": "1:10 FWD Touring Hatch"
}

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
	"gunmetal"
]

const PAINT_COLORS := {
	"tamiya_blue": {"name": "Tamiya Racing Blue (PS-16)", "main": Color(0.08, 0.36, 0.86), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.94, 0.94, 0.96)},
	"rally_red": {"name": "Italian Red (PS-2)", "main": Color(0.86, 0.12, 0.14), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.95, 0.95, 0.95)},
	"champ_white": {"name": "Championship White (PS-1)", "main": Color(0.94, 0.94, 0.92), "accent": Color(0.86, 0.14, 0.14), "rim": Color(0.88, 0.16, 0.16)},
	"fluoro_yellow": {"name": "Fluorescent Yellow (PS-27)", "main": Color(0.95, 0.84, 0.08), "accent": Color(0.10, 0.12, 0.16), "rim": Color(0.94, 0.94, 0.95)},
	"racing_green": {"name": "British Racing Green (PS-9)", "main": Color(0.06, 0.34, 0.18), "accent": Color(0.96, 0.95, 0.88), "rim": Color(0.85, 0.72, 0.32)},
	"gulf_blue": {"name": "Heritage Powder Blue", "main": Color(0.32, 0.70, 0.92), "accent": Color(0.96, 0.44, 0.08), "rim": Color(0.96, 0.44, 0.08)},
	"tangerine": {"name": "Jägermeister Orange (PS-7)", "main": Color(0.95, 0.36, 0.06), "accent": Color(0.12, 0.12, 0.14), "rim": Color(0.94, 0.94, 0.95)},
	"gunmetal": {"name": "Gunmetal Metallic (PS-23)", "main": Color(0.24, 0.27, 0.32), "accent": Color(0.20, 0.88, 0.45), "rim": Color(0.72, 0.74, 0.78)}
}

const SHELL_SHADER: Shader = preload("res://src/car/body_shell.gdshader")

# Points per half cross-section: lower side, cabin side, roof corner, roof / hood
const N_LOWER := 10
const N_CABIN := 6
const N_CORNER := 4
const N_TOP := 6
const N_CAP := 9

static var _mesh_cache: Dictionary = {} # Last shell built, so setup changes that keep its shape are free


## Current id for a body, or the first body if it is unknown.
static func resolve_body(id: String) -> String:
	id = BODY_ALIASES.get(id, id)
	return id if BODY_LABELS.has(id) else BODY_ORDER[0]


## Paint colours for a PAINT_COLORS id, or for any custom colour given as "#rrggbb".
static func get_paint(id: String) -> Dictionary:
	if not id.begins_with("#"):
		return PAINT_COLORS.get(id, PAINT_COLORS["rally_red"])
	var main := Color.from_string(id, Color.WHITE)
	var trim: Color = Color(0.10, 0.12, 0.16) if main.get_luminance() > 0.45 else Color(0.96, 0.96, 0.98)
	return {"name": "Custom", "main": main, "accent": trim, "rim": Color(0.94, 0.94, 0.95)}


## Name with the chassis wheelbase the body is sold for, e.g. "Ford RS200 (225mm)".
static func get_body_label(id: String) -> String:
	return "%s (%dmm)" % [BODY_LABELS[id], int(BodySpecs.ALL[id]["fits_mm"])]


## Builds the shell into `parent`. Returns {shell: MeshInstance3D, material: ShaderMaterial}.
static func build_body_shell(parent: Node3D, cfg: ChassisConfig) -> Dictionary:
	var style: String = resolve_body(cfg.body_style)
	var spec: Dictionary = BodySpecs.ALL[style]
	var map := ShellMap.new(spec, cfg)
	var paint: Dictionary = get_paint(cfg.body_color_id)

	var key: Array = [style, map.to_key()]
	if _mesh_cache.get("key") != key:
		_mesh_cache = {"key": key, "mesh": _build_shell_mesh(spec, map)}

	# Shell space does not depend on the CG, so moving weight around only moves this node
	var body := Node3D.new()
	body.position = Vector3(0.0, -cfg.get_cg_height_m(), -cfg.get_front_axle_dist_m())
	parent.add_child(body)

	var shell := MeshInstance3D.new()
	shell.mesh = _mesh_cache["mesh"]
	var mat: ShaderMaterial = _make_shell_material(spec, map, paint)
	shell.material_override = mat
	body.add_child(shell)

	_add_parts(body, style, map, paint)
	return {"shell": shell, "material": mat}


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
		k = 0.001 / float(s["scale"])
		wheelbase = s["wheelbase"]
		wb = cfg.get_wheelbase_m()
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
			sum += _linear(pts, zr + float(i) * 0.5 * soft)
		return sum * 0.2

	static func _linear(pts: Array, zr: float) -> float:
		if zr <= pts[0][0]:
			return pts[0][1]
		for i in range(1, pts.size()):
			if zr <= pts[i][0]:
				return lerp(float(pts[i - 1][1]), float(pts[i][1]), (zr - pts[i - 1][0]) / float(pts[i][0] - pts[i - 1][0]))
		return pts[-1][1]


## Half cross-section at z as [x, y, section position], from sill to centreline.
static func _section(map: ShellMap, zr: float) -> PackedVector3Array:
	var spec: Dictionary = map.spec
	var w: float = map.curve("width", zr, 90.0)
	var top: float = map.curve("top", zr, 28.0)
	var belt: float = map.curve("belt", zr, 60.0)
	var sill: float = spec["sill"]

	# Rounded nose and tail edges
	var edge_f: float = spec["round"][0]
	var edge_r: float = spec["round"][1]
	var cut: float = 0.0
	if zr - map.nose < edge_f:
		cut = edge_f * (1.0 - sqrt(max(0.0, 1.0 - pow(1.0 - (zr - map.nose) / edge_f, 2.0))))
	elif map.tail - zr < edge_r:
		cut = edge_r * (1.0 - sqrt(max(0.0, 1.0 - pow(1.0 - (map.tail - zr) / edge_r, 2.0))))
	w -= cut
	top -= cut
	belt -= cut
	sill += cut * 0.5

	var pts := PackedVector3Array()
	for i in range(N_LOWER):
		var u: float = float(i) / float(N_LOWER - 1)
		# Widest a little above the middle, tucking in towards the sill and shoulder
		var x: float = w * (1.0 - 0.055 * pow(1.0 - u, 2.5) - 0.035 * pow(u, 4.0))
		pts.append(Vector3(x, lerp(sill, belt, u), u * 0.999))
	var x_belt: float = pts[-1].x
	var crown: float = spec["crown"]
	var y_edge: float = max(top - crown, belt + 8.0)
	var h: float = y_edge - belt
	var x_edge: float = x_belt - float(spec["inset"]) * clamp(h / 160.0, 0.0, 1.0) - float(spec["tumble"]) * h
	var r: float = min(float(spec["corner"]), h * 0.8)
	var base := Vector2(x_belt - float(spec["inset"]) * clamp(h / 160.0, 0.0, 1.0), belt)
	var peak := Vector2(x_edge, y_edge)
	var up: Vector2 = (peak - base).normalized()
	var arc_start: Vector2 = peak - up * r
	var arc_end := Vector2(x_edge - r, y_edge + crown * (1.0 - pow((x_edge - r) / x_edge, 2.0)))
	for i in range(1, N_CABIN + 1):
		var u: float = float(i) / float(N_CABIN)
		var p: Vector2 = Vector2(x_belt, belt).lerp(arc_start, u) if u >= 1.0 else base.lerp(arc_start, u)
		pts.append(Vector3(p.x, p.y, 1.0 + u * 0.9))
	for i in range(1, N_CORNER + 1):
		var u: float = float(i) / float(N_CORNER)
		var p: Vector2 = arc_start.lerp(peak, u).lerp(peak.lerp(arc_end, u), u)
		pts.append(Vector3(p.x, p.y, 1.9 + u * 0.2))
	for i in range(1, N_TOP + 1):
		var x: float = lerp(arc_end.x, 0.0, float(i) / float(N_TOP))
		pts.append(Vector3(x, y_edge + crown * (1.0 - pow(x / x_edge, 2.0)), 2.1 + 0.9 * float(i) / float(N_TOP)))
	return pts


static func _ring_positions(map: ShellMap) -> Array[float]:
	var zs: Array[float] = []
	for f in [0.0, 0.04, 0.14, 0.3, 0.52, 0.78]:
		zs.append(map.nose + float(map.spec["round"][0]) * f)
	var z0: float = map.nose + float(map.spec["round"][0])
	var z1: float = map.tail - float(map.spec["round"][1])
	var n: int = int(ceil((z1 - z0) / 36.0))
	for i in range(n + 1):
		zs.append(lerp(z0, z1, float(i) / float(n)))
	for f in [0.78, 0.52, 0.3, 0.14, 0.04, 0.0]:
		zs.append(map.tail - float(map.spec["round"][1]) * f)
	return zs


static func _build_shell_mesh(spec: Dictionary, map: ShellMap) -> ArrayMesh:
	# Rings of [x, y, section] plus z. The nose and tail faces are extra rings shrinking to the sill centre.
	var rings: Array[PackedVector3Array] = []
	var ring_z: Array[float] = _ring_positions(map)
	for zr in ring_z:
		rings.append(_section(map, zr))
	var front: PackedVector3Array = rings[0]
	var back: PackedVector3Array = rings[-1]
	for i in range(1, N_CAP + 1):
		var f: float = 1.0 - float(i) / float(N_CAP)
		rings.push_front(_shrink(front, f))
		ring_z.push_front(map.nose)
		rings.append(_shrink(back, f))
		ring_z.append(map.tail)

	var half: int = front.size()
	var cols: int = half * 2 - 1
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var glass_f: Array = spec["front_glass"]
	for ri in range(rings.size()):
		var zr: float = ring_z[ri]
		var ring: PackedVector3Array = rings[ri]
		var width: float = map.curve("width", zr, 90.0)
		var nose_w: float = pow(clamp(1.0 - (zr - map.nose) / 700.0, 0.0, 1.0), 2.0) * float(spec["bow"][0])
		var tail_w: float = pow(clamp(1.0 - (map.tail - zr) / 700.0, 0.0, 1.0), 2.0) * float(spec["bow"][1])
		var screen_w: float = 0.0
		if glass_f[1] > glass_f[0]:
			var t: float = (zr - float(glass_f[0])) / float(glass_f[1] - glass_f[0])
			screen_w = clamp(1.0 - abs(t - 0.35) / 1.1, 0.0, 1.0) * float(spec["bow"][2])
		for c in range(cols):
			var p: Vector3 = ring[c if c < half else cols - 1 - c]
			var side: float = 1.0 if c < half else -1.0
			var bend: float = pow(p.x / width, 2.0)
			var zd: float = zr + bend * (nose_w - tail_w + screen_w * clamp(p.z - 1.0, 0.0, 1.0))
			var v := Vector3(p.x * map.kx, map.y(p.y), map.z(zd))
			if p.z < 1.0: # Flares swell out around the wheel openings
				var dz: float = min(abs(v.z), abs(v.z - map.wb))
				var d: float = Vector2(dz, max(v.y - map.axle_y, 0.0)).length() - map.arch_radius
				v.x += map.flare * (1.0 - smoothstep(0.0, 0.011, d)) * min(p.x / width, 1.0)
			v.x *= side
			verts.append(v)
			uv.append(Vector2(zr, p.y))
			uv2.append(Vector2(p.x * side, p.z))

	var indices := PackedInt32Array()
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for ri in range(rings.size() - 1):
		for c in range(cols - 1):
			var a: int = ri * cols + c
			for tri in [[a, a + cols, a + 1], [a + 1, a + cols, a + cols + 1]]:
				var n: Vector3 = (verts[tri[2]] - verts[tri[0]]).cross(verts[tri[1]] - verts[tri[0]])
				for i in tri:
					indices.append(i)
					normals[i] += n
	for i in range(normals.size()):
		normals[i] = normals[i].normalized()

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


static func _shrink(ring: PackedVector3Array, f: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in ring:
		out.append(Vector3(p.x * f, lerp(ring[0].y, p.y, f), p.z))
	return out


static func _make_shell_material(spec: Dictionary, map: ShellMap, paint: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHELL_SHADER
	mat.set_shader_parameter("paint", paint["main"])
	mat.set_shader_parameter("accent", paint["accent"])
	for id in ["window_a", "window_b"]:
		var pts := PackedVector2Array()
		for p in spec[id]:
			pts.append(Vector2(p[0], p[1]))
		mat.set_shader_parameter(id + "_count", pts.size())
		pts.resize(8)
		mat.set_shader_parameter(id, pts)

	# Glass runs to just inside the pillars
	var glass_len := Vector2.ZERO
	for i in range(2):
		var g: Array = spec["front_glass" if i == 0 else "rear_glass"]
		if g[0] == g[1]:
			continue
		var half_w: Array[float] = []
		for zr in g:
			half_w.append(_section(map, zr)[N_LOWER + N_CABIN + N_CORNER - 1].x - 12.0)
		mat.set_shader_parameter("front_glass" if i == 0 else "rear_glass", Vector4(g[0], g[1], half_w[0], half_w[1]))
		glass_len[i] = Vector2(g[1] - g[0], map.curve("top", g[1], 1.0) - map.curve("top", g[0], 1.0)).length()
	mat.set_shader_parameter("glass_len", glass_len)

	var boxes := PackedVector4Array()
	var kinds := PackedVector4Array()
	for d in spec["decals"]:
		boxes.append(Vector4(d[1], d[2], d[3], d[4]))
		kinds.append(Vector4(d[5], d[6], d[0], d[7]))
	mat.set_shader_parameter("decal_count", boxes.size())
	boxes.resize(30)
	kinds.resize(30)
	mat.set_shader_parameter("decal_box", boxes)
	mat.set_shader_parameter("decal_kind", kinds)
	var lines := PackedVector4Array()
	for l in spec["lines"]:
		lines.append(Vector4(l[0], l[1], l[2], l[3]))
	mat.set_shader_parameter("line_count", lines.size())
	lines.resize(12)
	mat.set_shader_parameter("lines", lines)

	mat.set_shader_parameter("stripes", _vec4(spec["stripes"]))
	mat.set_shader_parameter("side_band", _vec4(spec.get("side_band", [0, 0, 0, 0])))
	mat.set_shader_parameter("roof_zone", Vector2(spec["roof_zone"][0], spec["roof_zone"][1]))
	mat.set_shader_parameter("nose_tail", Vector2(map.nose + float(spec["round"][0]) * 1.1, map.tail - float(spec["round"][1]) * 1.1))
	mat.set_shader_parameter("arches", Vector4(0.0, map.wb, map.arch_radius, map.axle_y))
	mat.set_shader_parameter("arch_trim", spec["arch_trim"])
	return mat


static func _vec4(a: Array) -> Vector4:
	return Vector4(a[0], a[1], a[2], a[3])


## Everything standing proud of the shell: mirrors, wings, lamp pods, cockpit, body posts.
static func _add_parts(parent: Node3D, style: String, map: ShellMap, paint: Dictionary) -> void:
	var paint_mat := _make_material(paint["main"], 0.22, 0.12)
	paint_mat.clearcoat_enabled = true
	paint_mat.clearcoat = 1.0
	var accent_mat := _make_material(paint["accent"], 0.25, 0.1)
	var trim_mat := _make_material(Color(0.03, 0.03, 0.035), 0.6, 0.0)
	var chrome_mat := _make_material(Color(0.82, 0.84, 0.87), 0.16, 0.85)
	var lamp_mat := _make_material(Color(0.95, 0.96, 0.92), 0.08, 0.0)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.96, 0.85)
	lamp_mat.emission_energy_multiplier = 0.4

	# Chassis tub, seen through the wheel openings
	parent.add_child(_make_box(Vector3(0.088, 0.018, map.wb + 0.030), Vector3(0.0, 0.017, map.wb * 0.5), trim_mat))

	match style:
		"mini_cooper":
			_add_mirrors(parent, map, 620.0, 930.0, chrome_mat)
		"honda_crx":
			_add_mirrors(parent, map, 760.0, 930.0, paint_mat)
			_add_blade(parent, map, 2890.0, 1000.0, 660.0, 150.0, 4.0, paint_mat)
		"mazda_miata":
			_add_mirrors(parent, map, 800.0, 920.0, paint_mat)
			_add_cockpit(parent, map, trim_mat, paint_mat, chrome_mat, accent_mat)
		"vw_golf":
			_add_mirrors(parent, map, 720.0, 990.0, trim_mat)
			_add_blade(parent, map, 2800.0, 1352.0, 540.0, 130.0, 10.0, trim_mat)
		"ford_rs200":
			_add_mirrors(parent, map, 640.0, 960.0, trim_mat)
			# Roof scoop feeding the intercooler
			_add_wedge(parent, map, Vector3(300.0, 1290.0, 1230.0), Vector3(270.0, 1395.0, 1290.0), Vector3(230.0, 1190.0, 1840.0), paint_mat)
			parent.add_child(_make_box(Vector3(500.0 * map.kx, 62.0 * map.k, 0.0015), map.at(0.0, 1352.0, 1262.0), trim_mat))
			_add_blade(parent, map, 3080.0, 1210.0, 770.0, 250.0, 9.0, paint_mat)
			for side in [-1.0, 1.0]:
				parent.add_child(_make_box(Vector3(0.0035, 0.026, 0.026), map.at(side * 740.0, 1100.0, 3070.0), paint_mat))
			# Night-stage lamp pod
			for x in [-330.0, -115.0, 115.0, 330.0]:
				_add_lamp(parent, map.at(x, 765.0, -700.0), 0.0092, trim_mat, lamp_mat)
		"touring_fwd":
			_add_mirrors(parent, map, 780.0, 960.0, trim_mat)
			_add_blade(parent, map, 3290.0, 1240.0, 830.0, 240.0, 9.0, trim_mat)
			for side in [-1.0, 1.0]:
				parent.add_child(_make_box(Vector3(0.002, 0.020, 0.028), map.at(side * 830.0, 1230.0, 3290.0), accent_mat))
				parent.add_child(_make_box(Vector3(0.003, 0.028, 0.012), map.at(side * 420.0, 1100.0, 3270.0), trim_mat))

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
	var x: float = _section(map, zr)[N_LOWER - 1].x
	for side in [-1.0, 1.0]:
		var pod := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.0065
		sm.height = 0.0085
		sm.radial_segments = 14
		sm.rings = 7
		pod.mesh = sm
		pod.position = map.at(side * x, yr, zr) + Vector3(side * 0.004, 0.0, 0.0)
		pod.material_override = mat
		parent.add_child(pod)


## Wing or lip spoiler: a thin aerofoil across the car.
static func _add_blade(parent: Node3D, map: ShellMap, zr: float, yr: float, half_x: float, chord: float, tilt_deg: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new() # Flattened below into an aerofoil-like section
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 20
	m.mesh = c
	m.material_override = mat
	m.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-tilt_deg)) * Basis(Vector3(0.0, 0.0032, 0.0), Vector3(half_x * 2.0 * map.kx, 0.0, 0.0), Vector3(0.0, 0.0, -chord * map.k)), map.at(0.0, yr, zr))
	parent.add_child(m)


static func _add_lamp(parent: Node3D, pos: Vector3, radius: float, shell_mat: Material, lens_mat: Material) -> void:
	for part in [[radius, 0.010, 0.0, shell_mat], [radius * 0.86, 0.0100, -0.0008, lens_mat]]:
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[0]
		c.height = part[1]
		c.radial_segments = 20
		m.mesh = c
		m.rotation.x = PI * 0.5
		m.position = pos + Vector3(0.0, 0.0, part[2])
		m.material_override = part[3]
		parent.add_child(m)


## Tapered hump; each corner is (half width, y, z): front foot, front lip, rear end.
static func _add_wedge(parent: Node3D, map: ShellMap, foot: Vector3, lip: Vector3, rear: Vector3, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var l: Array[Vector3] = [map.at(-lip.x, lip.y, lip.z), map.at(lip.x, lip.y, lip.z), map.at(rear.x, rear.y, rear.z), map.at(-rear.x, rear.y, rear.z)]
	_add_quad(st, l[0], l[1], l[2], l[3])
	for side in [-1.0, 1.0]:
		var a: Vector3 = map.at(side * foot.x, foot.y, foot.z)
		var b: Vector3 = map.at(side * lip.x, lip.y, lip.z)
		var c: Vector3 = map.at(side * rear.x, rear.y, rear.z)
		if side > 0.0:
			_add_tri(st, a, c, b)
		else:
			_add_tri(st, a, b, c)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = mat
	parent.add_child(m)


## Open two-seater cabin: windscreen, seats, driver and roll hoop.
static func _add_cockpit(parent: Node3D, map: ShellMap, trim_mat: Material, paint_mat: Material, chrome_mat: Material, helmet_mat: Material) -> void:
	var screen_mat := _make_material(Color(0.10, 0.14, 0.17, 0.45), 0.05, 0.2)
	screen_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
			var low: Vector3 = map.at(u * 700.0, 850.0, 620.0 + 150.0 * u * u)
			var high: Vector3 = map.at(u * 570.0, 1185.0, 940.0 + 110.0 * u * u)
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
		var seat := _make_box(Vector3(0.036, 0.022, 0.009), map.at(side * 300.0, 930.0, 1640.0), trim_mat)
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
		hoop.position = map.at(side * 300.0, 980.0, 1770.0)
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
	helmet.position = map.at(-300.0, 1060.0, 1500.0)
	helmet.material_override = helmet_mat
	parent.add_child(helmet)
	parent.add_child(_make_box(Vector3(0.019, 0.007, 0.006), helmet.position + Vector3(0.0, 0.001, -0.0105), visor_mat))
	parent.add_child(_make_box(Vector3(0.034, 0.014, 0.016), map.at(-300.0, 900.0, 1530.0), trim_mat))
	var wheel := MeshInstance3D.new()
	var wm := TorusMesh.new()
	wm.inner_radius = 0.0115
	wm.outer_radius = 0.0135
	wm.rings = 20
	wm.ring_segments = 6
	wheel.mesh = wm
	wheel.rotation.x = deg_to_rad(65.0)
	wheel.position = map.at(-300.0, 930.0, 1130.0)
	wheel.material_override = trim_mat
	parent.add_child(wheel)


## Rim design per body: spokes, half width at the hub, half width at the rim (fractions of the rim radius)
const RIMS := {
	"mini_cooper": [8, 0.13, 0.10],
	"honda_crx": [3, 0.30, 0.20],
	"mazda_miata": [7, 0.13, 0.13],
	"vw_golf": [16, 0.05, 0.045],
	"ford_rs200": [4, 0.26, 0.22],
	"touring_fwd": [10, 0.06, 0.05]
}


## Tire and rim, turning about X. Both faces are finished, so one wheel fits either side.
static func build_wheel_mesh(parent: Node3D, cfg: ChassisConfig, is_front: bool) -> void:
	var t_rad: float = cfg.get_tire_radius_m(is_front)
	var half_w: float = cfg.get_tire_width_m(is_front) * 0.5
	var paint: Dictionary = get_paint(cfg.body_color_id)
	var tire_mat := _make_material(Color(0.035, 0.035, 0.038), 0.9, 0.0)
	var rim_mat := _make_material(paint["rim"], 0.28, 0.2)
	var dark_mat := _make_material(Color(0.05, 0.05, 0.055), 0.6, 0.1)
	var nut_mat := _make_material(Color(0.35, 0.37, 0.42), 0.3, 0.7)

	# Taller sidewall on 60D than on low-profile tires
	var rim: float = t_rad * (0.68 if t_rad > 0.0285 else 0.78)
	_add_lathe(parent, [[-half_w * 0.86, rim], [-half_w * 0.98, rim * 1.08], [-half_w, lerp(rim, t_rad, 0.55)], [-half_w * 0.9, t_rad * 0.965], [-half_w * 0.72, t_rad],
		[half_w * 0.72, t_rad], [half_w * 0.9, t_rad * 0.965], [half_w, lerp(rim, t_rad, 0.55)], [half_w * 0.98, rim * 1.08], [half_w * 0.86, rim]], tire_mat)
	_add_lathe(parent, [[-half_w * 0.35, 0.0], [-half_w * 0.35, rim]], dark_mat)
	_add_lathe(parent, [[half_w * 0.35, 0.0], [half_w * 0.35, rim]], dark_mat)

	var design: Array = RIMS[resolve_body(cfg.body_style)]
	for side in [-1.0, 1.0]:
		# Rolled lip and barrel
		_add_lathe(parent, [[side * half_w * 0.86, rim * 1.01], [side * half_w * 0.95, rim * 0.985], [side * half_w * 0.93, rim * 0.92], [side * half_w * 0.35, rim * 0.88]], rim_mat)
		var spokes := SurfaceTool.new()
		spokes.begin(Mesh.PRIMITIVE_TRIANGLES)
		var x_hub: float = side * half_w * 0.72
		var x_rim: float = side * half_w * 0.84
		for i in range(design[0]):
			var ang: float = TAU * float(i) / float(design[0])
			var out := Vector3(0.0, cos(ang), sin(ang))
			var across := Vector3(0.0, -sin(ang), cos(ang))
			var back := Vector3(-side * half_w * 0.22, 0.0, 0.0)
			var a: Vector3 = out * rim * 0.14 - across * rim * float(design[1]) + Vector3(x_hub, 0.0, 0.0)
			var b: Vector3 = out * rim * 0.14 + across * rim * float(design[1]) + Vector3(x_hub, 0.0, 0.0)
			var c: Vector3 = out * rim * 0.93 + across * rim * float(design[2]) + Vector3(x_rim, 0.0, 0.0)
			var d: Vector3 = out * rim * 0.93 - across * rim * float(design[2]) + Vector3(x_rim, 0.0, 0.0)
			for q in [[a, b, c, d], [a, d, d + back, a + back], [b + back, c + back, c, b]]:
				if side > 0.0:
					_add_quad(spokes, q[3], q[2], q[1], q[0])
				else:
					_add_quad(spokes, q[0], q[1], q[2], q[3])
		spokes.generate_normals()
		var m := MeshInstance3D.new()
		m.mesh = spokes.commit()
		m.material_override = rim_mat
		parent.add_child(m)
		_add_lathe(parent, [[side * half_w * 0.6, rim * 0.27], [side * half_w * 0.8, rim * 0.25], [side * half_w * 0.8, 0.0]], rim_mat)
		_add_lathe(parent, [[side * half_w * 0.8, rim * 0.13], [side * half_w * 1.0, rim * 0.12], [side * half_w * 1.0, 0.0]], nut_mat, 6)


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
