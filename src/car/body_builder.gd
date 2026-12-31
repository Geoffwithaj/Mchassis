class_name BodyBuilder
extends RefCounted

## Builds the RC body shell and wheels.
## Shell shapes come from BodySpecs (real-car dimensions). One smooth mesh is lofted per body with flared
## wheel arches at the active wheelbase; body_shell.gdshader paints glass, lamps and panel gaps onto it.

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
	"deep_blue"
]

const PAINT_COLORS := {
	"tamiya_blue": {"name": "Tamiya Racing Blue (PS-16)", "main": Color(0.08, 0.36, 0.86), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.94, 0.94, 0.96)},
	"rally_red": {"name": "Italian Red (PS-2)", "main": Color(0.86, 0.12, 0.14), "accent": Color(0.96, 0.96, 0.98), "rim": Color(0.95, 0.95, 0.95)},
	"champ_white": {"name": "Championship White (PS-1)", "main": Color(0.94, 0.94, 0.92), "accent": Color(0.86, 0.14, 0.14), "rim": Color(0.88, 0.16, 0.16)},
	"fluoro_yellow": {"name": "Fluorescent Yellow (PS-27)", "main": Color(0.95, 0.84, 0.08), "accent": Color(0.10, 0.12, 0.16), "rim": Color(0.94, 0.94, 0.95)},
	"racing_green": {"name": "British Racing Green (PS-9)", "main": Color(0.06, 0.34, 0.18), "accent": Color(0.96, 0.95, 0.88), "rim": Color(0.85, 0.72, 0.32)},
	"gulf_blue": {"name": "Heritage Powder Blue", "main": Color(0.32, 0.70, 0.92), "accent": Color(0.96, 0.44, 0.08), "rim": Color(0.96, 0.44, 0.08)},
	"tangerine": {"name": "Jägermeister Orange (PS-7)", "main": Color(0.95, 0.36, 0.06), "accent": Color(0.12, 0.12, 0.14), "rim": Color(0.94, 0.94, 0.95)},
	"gunmetal": {"name": "Gunmetal Metallic (PS-23)", "main": Color(0.24, 0.27, 0.32), "accent": Color(0.20, 0.88, 0.45), "rim": Color(0.72, 0.74, 0.78)},
	"deep_blue": {"name": "Deep Rally Blue, gold wheels", "main": Color(0.03, 0.16, 0.58), "accent": Color(0.93, 0.94, 0.96), "rim": Color(0.83, 0.62, 0.20)}
}

const BAKED := "res://src/car/baked/%s_%s"
const BAKED_SHADER: Shader = preload("res://src/car/body_baked.gdshader")
const SHELL_SHADER: Shader = preload("res://src/car/body_shell.gdshader")

# Points per half cross-section: lower side, cabin side, roof corner, roof / hood
const N_LOWER := 10
const N_CABIN := 6
const N_CORNER := 4
const N_TOP := 6
const N_CAP := 9

static var _mesh_cache: Dictionary = {} # Last shell built, so setup changes that keep its shape are free


## Current id for a body, or the default if it is unknown.
static func resolve_body(id: String) -> String:
	id = BODY_ALIASES.get(id, id)
	return id if BodySpecs.has(id) else "ford_rs200"


## Paint colours for a PAINT_COLORS id, or for any custom colour given as "#rrggbb".
static func get_paint(id: String) -> Dictionary:
	if not id.begins_with("#"):
		return PAINT_COLORS.get(id, PAINT_COLORS["rally_red"])
	var main := Color.from_string(id, Color.WHITE)
	var trim: Color = Color(0.10, 0.12, 0.16) if main.get_luminance() > 0.45 else Color(0.96, 0.96, 0.98)
	return {"name": "Custom", "main": main, "accent": trim, "rim": Color(0.94, 0.94, 0.95)}


## Name with the chassis wheelbase the body is sold for, e.g. "Ford RS200 (225mm)".
static func get_body_label(id: String) -> String:
	if BodySpecs.get_kind(id) == "formula":
		return BodySpecs.get_display_name(id)
	return "%s (%dmm)" % [BodySpecs.get_display_name(id), int(BodySpecs.get_fit_mm(id))]


## Builds the shell into `parent`. Returns {shell: MeshInstance3D, material: ShaderMaterial}, both null for formula cars.
static func build_body_shell(parent: Node3D, cfg: ChassisConfig) -> Dictionary:
	var style: String = resolve_body(cfg.body_style)
	if BodySpecs.get_kind(style) == "formula":
		FormulaBody.build(parent, cfg, get_paint(cfg.body_color_id))
		return {"shell": null, "material": null}
	var spec: Dictionary = BodySpecs.get_spec(style)
	var map := ShellMap.new(spec, cfg)
	var paint: Dictionary = get_paint(cfg.body_color_id)

	if ResourceLoader.exists(BAKED % [style, "shell.res"]):
		return _build_baked(parent, cfg, style, spec, map, paint)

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

	_add_parts(body, spec, map, paint)
	return {"shell": shell, "material": mat}


## A body made by tools/car_bake: a finer shell with its colours, relief and soft shading in textures.
static func _build_baked(parent: Node3D, cfg: ChassisConfig, style: String, spec: Dictionary, map: ShellMap, paint: Dictionary) -> Dictionary:
	var key: Array = [style, map.to_key()]
	if _mesh_cache.get("key") != key:
		_mesh_cache = {"key": key, "mesh": _fit_baked(load(BAKED % [style, "shell.res"]), map)}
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
	mat.set_shader_parameter("plate", load(BAKED % [style, "shell.res"]).get_meta("plate"))
	mat.set_shader_parameter("arches", Vector4(0.0, map.wb, map.arch_radius, map.axle_y))
	var mid: float = map.wheelbase * 0.45
	mat.set_shader_parameter("cabin", Vector4(map.z(lerp(float(spec["front_glass"][0]), float(spec["front_glass"][1]), 0.35)), map.z(spec["rear_glass"][0]), map.y(map.curve("belt", mid, 60.0) + 40.0), map.y(map.curve("top", mid, 28.0) - 90.0)))
	mat.set_shader_parameter("half_width", map.curve("width", mid, 90.0) * map.kx)
	shell.material_override = mat
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(shell)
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
			sum += BodySpecs.height(pts, zr + float(i) * 0.5 * soft)
		return sum * 0.2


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
	var n: int = int(ceil((z1 - z0) / 50.0))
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
		# The very corners turn in more sharply. The slope is limited, so that no ring overtakes the next
		var round_f: float = _corner_sweep(spec, 0) * pow(clamp(1.0 - (zr - map.nose) / 500.0, 0.0, 1.0), 2.0)
		var round_r: float = _corner_sweep(spec, 1) * pow(clamp(1.0 - (map.tail - zr) / 500.0, 0.0, 1.0), 2.0)
		var screen_w: float = 0.0
		if glass_f[1] > glass_f[0]:
			var t: float = (zr - float(glass_f[0])) / float(glass_f[1] - glass_f[0])
			screen_w = clamp(1.0 - abs(t - 0.35) / 1.1, 0.0, 1.0) * float(spec["bow"][2])
		for c in range(cols):
			var p: Vector3 = ring[c if c < half else cols - 1 - c]
			var side: float = 1.0 if c < half else -1.0
			var bend: float = pow(p.x / width, 2.0)
			var zd: float = zr + pow(bend, 4.0) * (round_f - round_r) + bend * (nose_w - tail_w + screen_w * clamp(p.z - 1.0, 0.0, 1.0))
			var v := Vector3(p.x * map.kx, map.y(p.y), map.z(zd))
			if p.z < 1.0: # Flares swell out around the wheel openings
				var dz: float = min(abs(v.z), abs(v.z - map.wb))
				var d: float = Vector2(dz, max(v.y - map.axle_y, 0.0)).length() - map.arch_radius
				v.x += map.flare * (1.0 - smoothstep(0.0, 0.011, d)) * min(p.x / width, 1.0)
			if spec.has("crest"): # Front fenders rising above the hood
				var crest: Array = spec["crest"]
				var reach: float = zd / float(crest[1] if zd < 0.0 else crest[2])
				var swell: float = pow(max(1.0 - reach * reach, 0.0), 2.0) * smoothstep(0.6, 1.0, p.z) * smoothstep(float(crest[3]), float(crest[4]), p.x)
				v.y += map.y(float(crest[0]) * swell)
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


## How far the outer corners of the nose (0) or tail (1) are swept back, in real-car millimetres.
static func _corner_sweep(spec: Dictionary, end: int) -> float:
	return min(float(spec.get("corners", [150, 120])[end]), (0.85 - float(spec["bow"][end]) / 350.0) * 250.0)


static func _shrink(ring: PackedVector3Array, f: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in ring:
		out.append(Vector3(p.x * f, lerp(ring[0].y, p.y, f), p.z))
	return out


static func _make_shell_material(spec: Dictionary, map: ShellMap, paint: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHELL_SHADER
	for part in [["paint", paint["main"]], ["accent", paint["accent"]]]: # As plain numbers: some renderers convert a Color, some do not
		mat.set_shader_parameter(part[0], Vector3(part[1].r, part[1].g, part[1].b))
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
	for d in spec["decals"] + _race_numbers(spec):
		boxes.append(Vector4(d[1], d[2], d[3], d[4]))
		kinds.append(Vector4(d[5], d[6], d[0], d[7]))
	mat.set_shader_parameter("race_number", 2 + absi(str(spec["name"]).hash()) % 97) # Made up, but always the same for a body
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
	var sill: float = spec["sill"]
	var ends: Array = spec.get("bumpers", [lerp(sill, float(spec["top"][0][1]), 0.55), lerp(sill, float(spec["top"][-1][1]), 0.42)])
	var door: Array = spec["lines"][0]
	mat.set_shader_parameter("creases", Vector3(ends[0], ends[1], lerp(sill, float(door[3]), 0.80)))
	mat.set_shader_parameter("arch_trim", spec["arch_trim"])
	return mat


## Number plates on the doors, and on the roof of the bigger closed cars, where the driver's stand sees them best.
static func _race_numbers(spec: Dictionary) -> Array:
	var out: Array = []
	var door: Array = spec["lines"]
	var on_door: bool = false
	for d in spec["decals"]:
		on_door = on_door or (d[0] == 3 and d[6] == 11)
	if not on_door:
		out.append([3, 0.5 * (door[0][0] + door[1][0]), lerp(float(door[0][1]), float(door[0][3]), 0.52), 170, 150, 26, 11, 0])
	var fg: Array = spec["front_glass"]
	var rg: Array = spec["rear_glass"]
	if spec.get("kind", "mini") != "mini" and not spec.has("open") and rg[1] > fg[1] + 500.0:
		out.append([2, 0, 0.5 * (fg[1] + rg[1]), 230, 205, 30, 11, 0])
	return out


static func _vec4(a: Array) -> Vector4:
	return Vector4(a[0], a[1], a[2], a[3])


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
			"wedge": # half width, y, z of the front foot, front lip and rear end
				_add_wedge(parent, map, Vector3(p[1], p[2], p[3]), Vector3(p[4], p[5], p[6]), Vector3(p[7], p[8], p[9]), mat)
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
	var x: float = _section(map, zr)[N_LOWER - 1].x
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
	var paint: Dictionary = get_paint(cfg.body_color_id)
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
