class_name FormulaBody
extends RefCounted

## Open-wheel 1:10 formula cars. The hull with its sidepods, floor and driver is baked by tools/car_bake/formula.py;
## this adds what stands clear of it: wings, suspension, mirrors and halo.
## All measurements are model millimetres. Z runs back from the front axle, or from the rear axle where it says so.
##   front / rear  wing elements, each a row of sections from the centre out: [x, y, leading edge z, chord, tilt, thickness]. Rear z is from the rear axle
##   front_end / rear_end  [x, outline [z, y]] of the end plates, their corners rounded
##   pylons        [x, top y, bottom y, z, chord] carrying the front wing under a high nose
##   vanes         [x, outline [z, y]] of the plates ahead of the sidepods
##   mirror        [x, y, z]      arms  heights of the front wishbones at the hull [upper, lower, half width]

const ALL := {
	"f1_modern": {"name": "F1 Hybrid Era (halo)", "kind": "formula", "fits": 264, "rim": "ten",
		"front": [
			[[0, 14, -87, 13, 4, 2.4], [22, 14, -85, 13, 4, 2.4], [55, 13, -79, 12, 6, 2.0], [80, 14, -73, 11, 5, 1.6], [86, 17, -70, 11, 4, 1.4], [88, 24, -67, 12, 0, 1.2]],
			[[9, 16.5, -77, 11, 14, 1.8], [30, 17, -74, 11, 15, 1.8], [58, 16, -68.5, 10, 13, 1.6], [87, 17, -62, 9, 9, 1.3]],
			[[10, 20, -68, 10, 24, 1.6], [30, 20.5, -65, 10, 25, 1.6], [58, 19, -60, 9, 21, 1.4], [87, 19, -54, 8, 14, 1.2]],
			[[11, 24.5, -59.5, 9, 33, 1.4], [30, 25, -57, 9, 34, 1.4], [58, 22.5, -53, 8, 28, 1.3], [87, 21, -47, 8, 18, 1.1]]],
		"front_end": [88, [[-72, 11], [-70, 22], [-58, 33], [-38, 34], [-37, 10]]],
		"rear": [
			[[0, 81, 17, 25, 6, 2.6], [30, 82, 18, 25, 6, 2.6], [40, 81, 18.5, 26, 5, 2.4], [45.5, 76, 19, 28, 3, 2.0], [47, 67, 18, 32, 0, 1.6], [47, 45, 14, 36, 0, 1.6], [44, 33, 14, 30, 0, 1.4]],
			[[0, 88, 39, 14, 34, 1.8], [28, 88.5, 39, 14, 34, 1.8], [40, 88, 39.5, 13.5, 32, 1.6], [45, 86, 40.5, 12, 26, 1.5], [46.6, 82, 42, 10, 14, 1.4]],
			[[0, 43, 22, 16, 14, 2.0], [44, 44, 22, 16, 14, 1.8]]],
		"rear_end": [], "pylons": [], "vanes": [[33, [[86, 9], [82, 20], [92, 26], [104, 9]]], [48, [[96, 8], [94, 16], [103, 20], [112, 8]]]],
		"mirror": [38, 67, 86], "arms": [42, 21, 14], "halo": [79, 141, 91, 73]},
	"f1_2000s": {"name": "F1 V10 Era (high nose)", "kind": "formula", "fits": 270, "rim": "seven",
		"front": [
			[[0, 11, -86, 20, 3, 3.0], [18, 11, -86, 20, 3, 3.0], [30, 14, -84, 19, 5, 2.6], [74, 14, -80, 18, 5, 2.2]],
			[[0, 16, -70, 14, 13, 2.2], [18, 16, -70, 14, 13, 2.2], [32, 19, -69, 15, 20, 2.2], [74, 18, -66, 13, 18, 1.8]],
			[[26, 24.5, -58, 13, 34, 1.8], [74, 23, -57, 12, 30, 1.5]]],
		"front_end": [75, [[-84, 7], [-84, 24], [-62, 35], [-44, 36], [-43, 7]]],
		"rear": [
			[[0, 80, 16, 24, 6, 2.8], [47, 80, 16, 24, 6, 2.6]],
			[[0, 86.5, 36, 13, 28, 2.0], [47, 86.5, 36, 13, 28, 1.8]],
			[[0, 93, 45, 10, 46, 1.6], [47, 93, 45, 10, 46, 1.5]],
			[[0, 44, 20, 16, 16, 2.2], [47, 44, 20, 16, 16, 2.0]]],
		"rear_end": [48, [[12, 98], [56, 99], [57, 60], [50, 36], [16, 34], [11, 60]]],
		"pylons": [[8, 32, 13, -76, 16]], "vanes": [[37, [[62, 9], [56, 30], [66, 38], [96, 36], [98, 9]]], [57, [[96, 8], [92, 24], [100, 28], [112, 8]]]],
		"mirror": [36, 63, 88], "arms": [47, 27, 15], "halo": []},
	"f1_1990s": {"name": "F1 V8 Era (low nose)", "kind": "formula", "fits": 260, "rim": "mesh",
		"front": [
			[[0, 13, -84, 24, 3, 3.6], [76, 13, -80, 23, 3, 3.0]],
			[[12, 19, -62, 17, 20, 2.4], [40, 19, -61, 17, 22, 2.4], [76, 18.5, -60, 16, 20, 2.0]]],
		"front_end": [77, [[-86, 7], [-86, 25], [-60, 31], [-42, 31], [-42, 7]]],
		"rear": [
			[[0, 74, 14, 28, 6, 3.4], [48, 74, 14, 28, 6, 3.2]],
			[[0, 82, 38, 16, 32, 2.2], [48, 82, 38, 16, 32, 2.0]],
			[[0, 40, 18, 18, 14, 2.4], [48, 40, 18, 18, 14, 2.2]]],
		"rear_end": [49, [[9, 92], [57, 92], [57, 38], [44, 31], [14, 31]]],
		"pylons": [], "vanes": [[40, [[52, 9], [50, 27], [72, 29], [74, 9]]]],
		"mirror": [38, 57, 82], "arms": [38, 17, 18], "halo": []}
}


static func build(root: Node3D, cfg: ChassisConfig, paint: Dictionary) -> void:
	var spec: Dictionary = ALL[BodyBuilder.resolve_body(cfg.body_style)]
	var wb: float = cfg.wheelbase_mm
	var axle_y: float = cfg.get_tire_radius_m(true) * 1000.0
	var half_track: float = cfg.track_width_mm * 0.5

	var paint_mat := BodyBuilder._make_material(paint["main"], 0.22, 0.0)
	var accent_mat := BodyBuilder._make_material(paint["accent"], 0.22, 0.0)
	var trim_mat := BodyBuilder._make_material(Color(0.03, 0.03, 0.035), 0.42, 0.0)
	var metal_mat := BodyBuilder._make_material(Color(0.55, 0.57, 0.62), 0.3, 0.8)

	# Wings. The main planes are bare, with colour on the flaps
	var front: Array = spec["front"]
	for i in range(front.size()):
		_wing(root, front[i], 0.0, trim_mat if i == 0 else (accent_mat if i == front.size() - 1 else paint_mat))
	_plates(root, spec["front_end"], 0.0, accent_mat)
	for p in spec["pylons"]:
		_wing(root, [[p[0], p[2], p[3], p[4], 0, 2.0], [p[0] - 1.0, 0.5 * (p[1] + p[2]), p[3] - 1.0, p[4], 0, 2.0], [p[0] - 2.0, p[1], p[3] - 5.0, p[4] + 6.0, 0, 2.4]], 0.0, paint_mat)
	var rear: Array = spec["rear"]
	for i in range(rear.size()):
		_wing(root, rear[i], wb, trim_mat if i in [0, rear.size() - 1] else accent_mat)
	_plates(root, spec["rear_end"], wb, paint_mat)
	var hang: Array = rear[0][0]
	_wing(root, [[4, 26, 12, 16, 0, 1.8], [4, 45, 16, 13, 0, 1.6], [4, hang[1], hang[2] + 3.0, 13, 0, 1.6]], wb, trim_mat)

	# Vanes ahead of the sidepods
	for v in spec["vanes"]:
		_plates(root, v, 0.0, trim_mat)

	# Front suspension: two wishbones and a pushrod each side. The rear axle is a solid one
	var arms: Array = spec["arms"]
	for side in [-1.0, 1.0]:
		var hub: float = half_track - 12.0
		for level in [[arms[0], axle_y + 9.5], [arms[1], axle_y - 9.5]]:
			for z in [-17.0, 21.0]:
				_strut(root, Vector3(side * (arms[2] - 3.0), level[0], z), Vector3(side * hub, level[1], signf(z) * 1.5), 4.6, 1.5, trim_mat)
		_strut(root, Vector3(side * (arms[2] - 3.0), arms[0] - 2.0, 6.0), Vector3(side * (hub - 4.0), axle_y - 7.0, 1.0), 3.4, 1.8, trim_mat)
		_strut(root, Vector3(side * hub, axle_y, 0.0), Vector3(side * (hub + 6.0), axle_y, 0.0), 21.0, 21.0, trim_mat)

		# Mirrors
		var m: Array = spec["mirror"]
		var at := Vector3(side * m[0], m[1], m[2])
		_strut(root, at + Vector3(side * -17.0, -7.0, 5.0), at, 5.0, 1.0, trim_mat)
		var pod: Array[PackedVector3Array] = []
		for r in [[-3.4, 0.35], [-2.6, 0.75], [-0.5, 1.0], [2.0, 0.98]]:
			pod.append(_ring(at + Vector3(0, 0, r[0]), Vector3(7.0 * r[1], 0, 0), Vector3(0, 3.6 * r[1], 0), 0.6))
		_loft(root, pod, accent_mat)
		_loft(root, [_ring(at + Vector3(0, 0, 2.0), Vector3(6.2, 0, 0), Vector3(0, 3.0, 0), 0.6), _ring(at + Vector3(0, 0, 2.2), Vector3(6.2, 0, 0), Vector3(0, 3.0, 0), 0.6)], metal_mat)
	_strut(root, Vector3(-half_track, axle_y, wb), Vector3(half_track, axle_y, wb), 6.4, 6.4, metal_mat)

	if not spec["halo"].is_empty(): # front, back, height, height of the mounts
		var h: Array = spec["halo"]
		var hoop: Array[Vector3] = [Vector3(21.5, h[3] - 4.0, h[1] + 5.0), Vector3(22.0, h[3] + 6.0, h[1] - 1.0), Vector3(21.5, h[2] - 3.0, h[1] - 16.0), Vector3(19.5, h[2] - 0.5, h[0] + 25.0), Vector3(13.0, h[2], h[0] + 8.0), Vector3(0.0, h[2] + 0.5, h[0])]
		for i in range(4, -1, -1):
			hoop.append(hoop[i] * Vector3(-1, 1, 1))
		_tube(root, hoop, 2.3, trim_mat)
		_strut(root, Vector3(0, h[2], h[0] + 0.5), Vector3(0, h[3] - 13.0, h[0] - 10.0), 6.0, 2.4, trim_mat)


## An aerofoil swept through its sections, on both sides of the car. The sections turn with the wing, so it can curl into an end plate.
static func _wing(root: Node3D, stations: Array, z0: float, mat: Material) -> void:
	var fine: Array = []
	var at: Array[float] = [0.0] # Way along the wing
	for i in range(1, stations.size()):
		at.append(at[-1] + Vector2(stations[i][0] - stations[i - 1][0], stations[i][1] - stations[i - 1][1]).length())
	for i in range(stations.size() - 1):
		var a: int = max(i - 1, 0)
		var b: int = min(i + 2, stations.size() - 1)
		var n: int = 4 if stations.size() > 3 else 2
		for j in range(n):
			var row: Array = []
			for k in range(6):
				row.append(cubic_interpolate_in_time(float(stations[i][k]), float(stations[i + 1][k]), float(stations[a][k]), float(stations[b][k]), float(j) / n, at[i + 1] - at[i], at[a] - at[i], at[b] - at[i]))
			fine.append(row)
	fine.append(stations[-1])
	var rings: Array[PackedVector3Array] = []
	for i in range(fine.size()):
		var s: Array = fine[i]
		var before: Array = fine[max(i - 1, 0)]
		var after: Array = fine[min(i + 1, fine.size() - 1)]
		var along := Vector2(after[0] - before[0], after[1] - before[1]).normalized()
		var up := Vector3(-along.y, along.x, 0.0)
		var tilt: float = deg_to_rad(s[4])
		var back: Vector3 = Vector3(0, 0, cos(tilt)) + up * sin(tilt)
		var out: Vector3 = up * cos(tilt) - Vector3(0, 0, sin(tilt))
		var ring := PackedVector3Array()
		for p in [[1.0, 0.0], [0.72, 0.3], [0.42, 0.52], [0.16, 0.45], [0.03, 0.2], [0.0, 0.0], [0.04, -0.22], [0.2, -0.42], [0.5, -0.36], [0.78, -0.16]]:
			ring.append(Vector3(s[0], s[1], z0 + s[2]) + back * p[0] * s[3] + out * p[1] * s[5])
		rings.append(ring)
	_loft(root, rings, mat)
	_loft(root, _mirrored(rings), mat)


static func _mirrored(rings: Array[PackedVector3Array]) -> Array[PackedVector3Array]:
	var out: Array[PackedVector3Array] = []
	for ring in rings:
		out.append(Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO) * ring)
	return out


## A thin upright plate on each side: [x, outline [z, y]].
static func _plates(root: Node3D, plate: Array, z0: float, mat: Material) -> void:
	if plate.is_empty():
		return
	var line := PackedVector2Array()
	for p in plate[1]:
		line.append(Vector2(p[0], p[1]))
	for i in range(2): # Round the corners
		var cut := PackedVector2Array()
		for j in range(line.size()):
			var a: Vector2 = line[j]
			var b: Vector2 = line[(j + 1) % line.size()]
			var k: float = min(0.3, 3.0 / a.distance_to(b)) if i == 0 else 0.25
			cut.append(a.lerp(b, k))
			cut.append(b.lerp(a, k))
		line = cut
	var faces: PackedInt32Array = Geometry2D.triangulate_polygon(line)
	for side in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for s in [-1.0, 1.0]:
			st.set_normal(Vector3(s, 0, 0))
			for i in faces:
				st.add_vertex(Vector3(side * plate[0] + s * 0.6, line[i].y, z0 + line[i].x) * 0.001)
		for i in range(line.size()):
			var a: Vector2 = line[i]
			var b: Vector2 = line[(i + 1) % line.size()]
			var out: Vector2 = (b - a).orthogonal().normalized()
			st.set_normal(Vector3(0, out.y, out.x))
			for q in [[a, -0.6], [b, -0.6], [a, 0.6], [b, -0.6], [b, 0.6], [a, 0.6]]:
				st.add_vertex(Vector3(side * plate[0] + q[1], q[0].y, z0 + q[0].x) * 0.001)
		_add_mesh(root, st.commit(), mat)


## A rounded ring round `centre` with half axes u and v. Squareness 0 is an ellipse, 1 close to a box.
static func _ring(centre: Vector3, u: Vector3, v: Vector3, square: float = 0.0, points: int = 12) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var e: float = lerp(1.0, 0.45, square)
	for i in range(points):
		var a: float = TAU * (float(i) + 0.5) / float(points)
		pts.append(centre + u * signf(cos(a)) * pow(absf(cos(a)), e) + v * signf(sin(a)) * pow(absf(sin(a)), e))
	return pts


## A straight bar, `chord` long front to back and `thick` across it.
static func _strut(root: Node3D, from: Vector3, to: Vector3, chord: float, thick: float, mat: Material) -> void:
	var along: Vector3 = (to - from).normalized()
	var u: Vector3 = (Vector3.BACK - along * along.z).normalized()
	var v: Vector3 = along.cross(u)
	var n: int = 14 if thick > 5.0 else 8
	_loft(root, [_ring(from, u * chord * 0.5, v * thick * 0.5, 0.0, n), _ring(to, u * chord * 0.5, v * thick * 0.5, 0.0, n)], mat)


static func _tube(root: Node3D, points: Array[Vector3], radius: float, mat: Material) -> void:
	var line := Curve3D.new()
	for i in range(points.size()):
		var turn: Vector3 = (points[min(i + 1, points.size() - 1)] - points[max(i - 1, 0)]) / 6.0
		line.add_point(points[i], -turn, turn)
	var rings: Array[PackedVector3Array] = []
	var count: int = 36
	var side := Vector3.UP
	for i in range(count + 1):
		var d: float = line.get_baked_length() * float(i) / count
		var along: Vector3 = (line.sample_baked(d + 0.5) - line.sample_baked(d - 0.5)).normalized()
		side = (side - along * side.dot(along)).normalized()
		rings.append(_ring(line.sample_baked(d), side * radius, along.cross(side) * radius, 0.0, 8))
	_loft(root, rings, mat)


## Smooth skin through rings of equal size, closed at both ends by flat caps.
static func _loft(root: Node3D, rings: Array[PackedVector3Array], mat: Material) -> void:
	var count: int = rings[0].size()
	var verts := PackedVector3Array()
	var middle := Vector3.ZERO
	for ring in rings:
		verts.append_array(ring)
	var indices := PackedInt32Array()
	for r in range(rings.size() - 1):
		for i in range(count):
			var a: int = r * count + i
			var b: int = r * count + (i + 1) % count
			indices.append_array([a, b, a + count, b, b + count, a + count])
	for end in [0, rings.size() - 1]:
		var first: int = verts.size()
		verts.append_array(rings[end])
		for i in range(1, count - 1):
			indices.append_array([first, first + i + 1, first + i] if end == 0 else [first, first + i, first + i + 1])
	for v in verts:
		middle += v / float(verts.size())
	var volume: float = 0.0
	for t in range(0, indices.size(), 3):
		volume += (verts[indices[t]] - middle).dot((verts[indices[t + 1]] - middle).cross(verts[indices[t + 2]] - middle))
	if volume > 0.0: # Godot wants clockwise fronts
		indices.reverse()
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
	_add_mesh(root, mesh, mat)


static func _add_mesh(root: Node3D, mesh: Mesh, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = mat
	root.add_child(m)
