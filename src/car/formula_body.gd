class_name FormulaBody
extends RefCounted

## Open-wheel 1:10 formula cars: body, wings, floor, suspension and driver.
## All measurements are model millimetres. Z runs back from the front axle; once a row steps back in Z, it and the rest are measured
## from the rear axle instead, so one body suits every chassis wheelbase.
##   hull   [z, bottom, top, half width, squareness] rings from nose tip to tail
##   pod    [z, bottom, top, inner x, outer x] rings of the sidepods
##   front_wing [z, y, half span, chord, end plate height]
##   rear_wing  [z from rear axle, y, half span, chord, end plate height]

const RING := 20 # Points around a hull ring

const ALL := {
	"f1_modern": {"name": "F1 Hybrid Era (halo)", "kind": "formula", "fits": 264, "rim": "ten", "halo": true, "helmet_z": 122,
		"hull": [[-88, 17, 23, 5, 0.3], [-80, 15, 28, 9, 0.4], [-30, 16, 40, 13, 0.6], [30, 12, 52, 19, 0.7], [80, 8, 60, 25, 0.7], [100, 8, 60, 28, 0.7], [134, 8, 62, 29, 0.6], [146, 8, 92, 26, 0.0], [165, 8, 92, 25, 0.0], [-55, 8, 70, 19, 0.1], [0, 10, 48, 11, 0.2], [32, 14, 32, 6, 0.3]],
		"pod": [[92, 22, 50, 20, 60], [100, 14, 53, 20, 68], [150, 10, 50, 20, 66], [-60, 9, 38, 16, 46], [-22, 9, 24, 8, 22]],
		"front_wing": [-82, 13, 86, 34, 20], "rear_wing": [40, 84, 47, 32, 44]},
	"f1_2000s": {"name": "F1 V10 Era (high nose)", "kind": "formula", "fits": 270, "rim": "seven", "halo": false, "helmet_z": 128,
		"hull": [[-92, 30, 37, 8, 0.4], [-82, 28, 41, 11, 0.5], [-30, 24, 48, 14, 0.7], [30, 14, 54, 18, 0.7], [80, 8, 58, 23, 0.7], [105, 8, 58, 26, 0.7], [140, 8, 62, 27, 0.5], [152, 8, 90, 22, 0.0], [172, 8, 90, 20, 0.0], [-50, 8, 64, 16, 0.1], [0, 10, 42, 10, 0.2], [30, 14, 30, 6, 0.3]],
		"pod": [[104, 18, 48, 20, 58], [112, 11, 52, 20, 65], [160, 9, 48, 20, 62], [-55, 9, 32, 14, 40], [-18, 9, 22, 8, 18]],
		"front_wing": [-80, 14, 72, 32, 22], "rear_wing": [38, 82, 47, 34, 46]},
	"f1_1990s": {"name": "F1 V8 Era (low nose)", "kind": "formula", "fits": 260, "rim": "mesh", "halo": false, "helmet_z": 122,
		"hull": [[-90, 12, 18, 9, 0.4], [-78, 11, 23, 13, 0.5], [-30, 10, 36, 17, 0.6], [30, 8, 47, 21, 0.7], [80, 8, 53, 26, 0.7], [100, 8, 53, 28, 0.7], [136, 8, 56, 28, 0.5], [148, 8, 84, 22, 0.0], [168, 8, 84, 21, 0.0], [-50, 8, 60, 19, 0.2], [0, 10, 40, 12, 0.3], [28, 14, 30, 8, 0.3]],
		"pod": [[84, 14, 44, 20, 60], [92, 9, 47, 20, 67], [150, 8, 45, 20, 66], [-60, 8, 34, 16, 50], [-22, 8, 24, 10, 26]],
		"front_wing": [-82, 12, 76, 36, 18], "rear_wing": [42, 76, 47, 38, 48]}
}


static func build(parent: Node3D, cfg: ChassisConfig, paint: Dictionary) -> void:
	var spec: Dictionary = ALL[BodyBuilder.resolve_body(cfg.body_style)]
	var wb: float = cfg.wheelbase_mm
	var axle_y: float = cfg.get_tire_radius_m(true) * 1000.0
	var half_track: float = cfg.track_width_mm * 0.5
	var root := Node3D.new()
	root.position = Vector3(0.0, -cfg.get_cg_height_m(), -cfg.get_front_axle_dist_m())
	parent.add_child(root)

	var body_mat := BodyBuilder._make_material(paint["main"], 0.22, 0.12)
	body_mat.clearcoat_enabled = true
	body_mat.clearcoat = 1.0
	var accent_mat := BodyBuilder._make_material(paint["accent"], 0.25, 0.1)
	var trim_mat := BodyBuilder._make_material(Color(0.03, 0.03, 0.035), 0.55, 0.0)
	var metal_mat := BodyBuilder._make_material(Color(0.55, 0.57, 0.62), 0.3, 0.8)
	var light_mat := BodyBuilder._make_material(Color(0.7, 0.03, 0.03), 0.3, 0.0)
	light_mat.emission_enabled = true
	light_mat.emission = Color(1.0, 0.05, 0.03)

	# Hull and sidepods
	var rings: Array[PackedVector3Array] = []
	for r in _place(spec["hull"], wb):
		rings.append(_ring(r[0], 0.0, r[3], r[1], r[2], r[4]))
	_add_loft(root, rings, body_mat)
	for side in [-1.0, 1.0]:
		rings = []
		for r in _place(spec["pod"], wb):
			rings.append(_ring(r[0], side * 0.5 * (r[3] + r[4]), 0.5 * (r[4] - r[3]), r[1], r[2], 0.75))
		_add_loft(root, rings, accent_mat)
		# Radiator inlet
		var mouth: Array = spec["pod"][0]
		_box(root, Vector3((mouth[4] - mouth[3]) * 0.72, (mouth[2] - mouth[1]) * 0.66, 3.0), Vector3(side * 0.5 * (mouth[3] + mouth[4]), 0.5 * (mouth[1] + mouth[2]), mouth[0] - 0.5), trim_mat)

	# Chassis plate, rear pod and motor
	_box(root, Vector3(92.0, 2.5, wb - 85.0), Vector3(0.0, 5.5, wb * 0.5 + 15.0), trim_mat)
	_box(root, Vector3(60.0, 3.0, 62.0), Vector3(0.0, 8.0, wb - 8.0), trim_mat)
	_rod(root, Vector3(-half_track, axle_y, wb), Vector3(half_track, axle_y, wb), 3.2, metal_mat)

	# Front suspension
	for side in [-1.0, 1.0]:
		for y in [-9.0, 9.0]:
			for z in [-14.0, 16.0]:
				_rod(root, Vector3(side * 13.0, 24.0 + y * 0.8, z), Vector3(side * (half_track - 13.0), axle_y + y, 0.0), 1.1, trim_mat)

	# Front wing: main plane, flap and end plates
	var fw: Array = spec["front_wing"]
	_wing(root, Vector3(0.0, fw[1], fw[0]), fw[2], fw[3], 3.0, accent_mat)
	_wing(root, Vector3(0.0, fw[1] + 7.0, fw[0] + fw[3] * 0.42), fw[2], fw[3] * 0.45, 20.0, body_mat)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(1.6, fw[4], fw[3] * 1.35), Vector3(side * fw[2], fw[1] + fw[4] * 0.3, fw[0] + 4.0), accent_mat)
		var nose_y: float = spec["hull"][1][1] + 2.0
		if nose_y > fw[1] + 8.0: # High noses carry the wing on pylons
			_box(root, Vector3(1.6, nose_y - fw[1], 16.0), Vector3(side * 7.0, 0.5 * (nose_y + fw[1]), fw[0] + 4.0), body_mat)

	# Rear wing
	var rw: Array = spec["rear_wing"]
	var rz: float = wb + rw[0]
	_wing(root, Vector3(0.0, rw[1] - 4.0, rz), rw[2], rw[3], 8.0, accent_mat)
	_wing(root, Vector3(0.0, rw[1] + 4.0, rz + rw[3] * 0.45), rw[2], rw[3] * 0.5, 32.0, body_mat)
	for side in [-1.0, 1.0]:
		_box(root, Vector3(1.6, rw[4], rw[3] * 1.5), Vector3(side * rw[2], rw[1] - rw[4] * 0.32, rz + 2.0), trim_mat)
		_box(root, Vector3(2.0, rw[1] - 20.0, 12.0), Vector3(side * 8.0, 0.5 * (rw[1] + 16.0), rz - 4.0), trim_mat)
	_box(root, Vector3(9.0, 7.0, 3.0), Vector3(0.0, 24.0, wb + 34.0), light_mat)

	_add_cockpit(root, spec, body_mat, accent_mat, trim_mat)


static func _add_cockpit(root: Node3D, spec: Dictionary, body_mat: Material, accent_mat: Material, trim_mat: Material) -> void:
	var z: float = spec["helmet_z"]
	var rim_y: float = 0.0 # Top of the hull beside the driver
	for r in spec["hull"]:
		if r[0] > 0.0 and r[0] <= z:
			rim_y = max(rim_y, r[2])

	# Opening, helmet, visor
	_ball(root, Vector3(0.0, rim_y - 2.5, z - 8.0), Vector3(15.0, 4.0, 27.0), trim_mat)
	_ball(root, Vector3(0.0, rim_y + 9.0, z), Vector3(11.5, 13.0, 13.5), accent_mat)
	_ball(root, Vector3(0.0, rim_y + 10.0, z - 3.0), Vector3(10.6, 4.4, 12.2), trim_mat)
	for side in [-1.0, 1.0]:
		_ball(root, Vector3(side * 38.0, rim_y + 1.0, z - 44.0), Vector3(7.0, 4.0, 3.0), body_mat)
		_rod(root, Vector3(side * 20.0, rim_y - 6.0, z - 42.0), Vector3(side * 36.0, rim_y + 1.0, z - 44.0), 0.9, trim_mat)

	if spec["halo"]:
		var top_y: float = rim_y + 21.0
		var prev := Vector3.ZERO
		for i in range(13): # Hoop from one side of the headrest round the front to the other
			var a: float = PI * float(i) / 12.0
			var p := Vector3(cos(a) * 20.0, top_y - 6.0 * (1.0 - sin(a)), z + 14.0 - sin(a) * 46.0)
			if i > 0:
				_rod(root, prev, p, 2.2, trim_mat)
			prev = p
		_rod(root, Vector3(0.0, top_y, z - 32.0), Vector3(0.0, rim_y - 3.0, z - 44.0), 2.0, trim_mat)
		for side in [-1.0, 1.0]:
			_rod(root, Vector3(side * 20.0, top_y - 6.0, z + 14.0), Vector3(side * 22.0, rim_y - 3.0, z + 24.0), 2.2, trim_mat)


## Rows with their Z measured from the front axle. Rows after the first drop in Z are given from the rear axle.
static func _place(rows: Array, wb: float) -> Array:
	var out: Array = []
	var offset: float = 0.0
	for i in range(rows.size()):
		if i > 0 and rows[i][0] < rows[i - 1][0]:
			offset = wb
		var row: Array = rows[i].duplicate()
		row[0] += offset
		out.append(row)
	return out


## Closed ring from superellipse: squareness 0 is an ellipse, 1 close to a box.
static func _ring(z: float, cx: float, half_w: float, bottom: float, top: float, square: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var e: float = lerp(1.0, 0.45, square)
	for i in range(RING):
		var a: float = TAU * float(i) / float(RING)
		var x: float = signf(cos(a)) * pow(absf(cos(a)), e)
		var y: float = signf(sin(a)) * pow(absf(sin(a)), e)
		pts.append(Vector3(cx + x * half_w, 0.5 * (bottom + top) + y * 0.5 * (top - bottom), z))
	return pts


## Smooth skin through rings of equal size, closed at both ends.
static func _add_loft(root: Node3D, rings: Array[PackedVector3Array], mat: Material) -> void:
	var verts := PackedVector3Array()
	for ring in rings:
		verts.append_array(ring)
	var ends: Array[int] = [0, (rings.size() - 1) * RING]
	for first in ends:
		var centre := Vector3.ZERO
		for i in range(RING):
			centre += verts[first + i] / float(RING)
		verts.append(centre)
	var indices := PackedInt32Array()
	for r in range(rings.size() - 1):
		for i in range(RING):
			var a: int = r * RING + i
			var b: int = r * RING + (i + 1) % RING
			indices.append_array([a, b, a + RING, b, b + RING, a + RING])
	for i in range(RING):
		var j: int = (i + 1) % RING
		indices.append_array([ends[0] + i, verts.size() - 2, ends[0] + j, ends[1] + i, ends[1] + j, verts.size() - 1])
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	for t in range(0, indices.size(), 3):
		var n: Vector3 = (verts[indices[t + 2]] - verts[indices[t]]).cross(verts[indices[t + 1]] - verts[indices[t]])
		for k in range(3):
			normals[indices[t + k]] += n
	for i in range(verts.size()):
		normals[i] = normals[i].normalized()
		verts[i] *= 0.001
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_add_mesh(root, mesh, Transform3D.IDENTITY, mat)


static func _add_mesh(root: Node3D, mesh: Mesh, xform: Transform3D, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.transform = xform
	m.material_override = mat
	root.add_child(m)


static func _box(root: Node3D, size_mm: Vector3, pos_mm: Vector3, mat: Material) -> void:
	root.add_child(BodyBuilder._make_box(size_mm * 0.001, pos_mm * 0.001, mat))


static func _ball(root: Node3D, pos_mm: Vector3, radii_mm: Vector3, mat: Material) -> void:
	var s := SphereMesh.new()
	s.radius = 0.001
	s.height = 0.002
	s.radial_segments = 20
	s.rings = 10
	_add_mesh(root, s, Transform3D(Basis.from_scale(radii_mm), pos_mm * 0.001), mat)


static func _rod(root: Node3D, from_mm: Vector3, to_mm: Vector3, radius_mm: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = radius_mm * 0.001
	c.bottom_radius = radius_mm * 0.001
	c.height = from_mm.distance_to(to_mm) * 0.001
	c.radial_segments = 8
	c.rings = 1
	var up: Vector3 = (to_mm - from_mm).normalized()
	_add_mesh(root, c, Transform3D(Basis(Quaternion(Vector3.UP, up)), (from_mm + to_mm) * 0.0005), mat)


## Thin aerofoil across the car, tilted nose down.
static func _wing(root: Node3D, pos_mm: Vector3, half_span: float, chord: float, tilt_deg: float, mat: Material) -> void:
	var c := CylinderMesh.new()
	c.top_radius = 0.5
	c.bottom_radius = 0.5
	c.height = 1.0
	c.radial_segments = 16
	c.rings = 1
	var flat := Basis(Vector3(0.0, 0.0028, 0.0), Vector3(half_span * 0.002, 0.0, 0.0), Vector3(0.0, 0.0, -chord * 0.001))
	_add_mesh(root, c, Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-tilt_deg)) * flat, pos_mm * 0.001), mat)
