class_name VenueMesh
extends RefCounted

## Collects static geometry that shares one material into a single mesh, and lights it as it goes:
## each vertex colour is the paint colour times the light arriving there. See venue.gdshader.

const LIGHT_STEP := 1.6 # Large faces are split this often (m) so the light can vary across them

## Hall lighting: rows of ceiling tubes running along X. Empty means outdoors.
var tube_z: Array = []
var tube_y: float = 4.5

## Which strip of a picture sheet the next shapes take their material from, out of STRIPS. Below 0 the whole picture is used.
const STRIPS := 8
const MANY := 1500 # Triangles from which a mesh is worth cutting into tiles
var strip: int = -1
## Fewer faces for rounded and turned shapes, for things seen small.
var plain: bool = false

var _verts := PackedVector3Array()
var _uvs := PackedVector2Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _indices := PackedInt32Array()


func _init(tubes: Array = [], height: float = 4.5) -> void:
	tube_z = tubes
	tube_y = height


## Light at a point facing n, about 1 on the floor in the middle of the hall.
func light_at(p: Vector3, n: Vector3) -> float:
	if tube_z.is_empty():
		return 0.62 + 0.48 * max(n.dot(Vector3(0.32, 0.86, 0.40)), 0.0)
	var direct: float = 0.0
	for z in tube_z:
		var dy: float = max(tube_y - p.y, 0.05)
		var dz: float = z - p.z
		var d2: float = dy * dy + dz * dz + 0.3
		# A long tube also lights walls that face along it, from the side
		direct += (max(n.y * dy + n.z * dz, 0.0) + abs(n.x) * 0.55 * sqrt(d2)) / d2
	var bounce: float = 0.40 + 0.08 * n.y
	if absf(n.y) < 0.5: # Walls and table legs darken towards the floor, and walls under the ceiling
		bounce *= lerp(0.45, 1.0, smoothstep(0.0, 0.8, p.y))
		direct *= 1.0 - 0.75 * smoothstep(tube_y - 1.1, tube_y + 0.1, p.y)
	var l: float = bounce + 1.1 * direct
	return 1.42 * l / (1.0 + 0.42 * l) # Rolls off near the tubes, as an eye or camera would


## Rectangle from corner o along du and dv, facing n. uv runs from its position to its end across the face.
func quad(o: Vector3, du: Vector3, dv: Vector3, n: Vector3, color: Color, uv := Rect2(0, 0, 1, 1), glow: float = 0.0) -> void:
	var nu: int = clampi(ceili(du.length() / LIGHT_STEP), 1, 40)
	var nv: int = clampi(ceili(dv.length() / LIGHT_STEP), 1, 20)
	var first: int = _verts.size()
	for j in range(nv + 1):
		for i in range(nu + 1):
			var t := Vector2(float(i) / nu, float(j) / nv)
			_point(o + du * t.x + dv * t.y, n, color, uv.position + uv.size * t, glow)
	var flip: bool = du.cross(dv).dot(n) > 0.0 # Front faces are clockwise
	for j in range(nv):
		for i in range(nu):
			var a: int = first + j * (nu + 1) + i
			_tri(a, a + 1, a + nu + 2, flip)
			_tri(a, a + nu + 2, a + nu + 1, flip)


## Box centred on pos and turned by yaw. The underside is left out when it rests on the floor.
func box(size: Vector3, pos: Vector3, color: Color, yaw: float = 0.0, glow: float = 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var h: Vector3 = size * 0.5
	for f in [[Vector3.RIGHT, Vector3.BACK, Vector3.UP], [Vector3.BACK, Vector3.RIGHT, Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3.BACK]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		for side in [-1.0, 1.0]:
			if n == Vector3.UP and side < 0.0 and pos.y - h.y < 0.03:
				continue
			var o: Vector3 = n * side * h.dot(n) - u * h.dot(u) - v * h.dot(v)
			quad(pos + b * o, b * (u * size.dot(u)), b * (v * size.dot(v)), b * (n * side), color, Rect2(0, 0, 1, 1), glow)


## Upright block whose top is a different size from its base, standing on `base`. The underside is left out.
func taper(base: Vector3, bottom: Vector2, top: Vector2, height: float, color: Color, yaw: float = 0.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var ring: Array[Vector3] = []
	for level in [[bottom * 0.5, 0.0], [top * 0.5, height]]:
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			ring.append(base + b * Vector3(c.x * level[0].x, level[1], c.y * level[0].y))
	for i in range(4):
		var j: int = (i + 1) % 4
		_face([ring[i], ring[j], ring[4 + j], ring[4 + i]], (ring[i] + ring[j]) * 0.5 - base, color)
	_face([ring[4], ring[5], ring[6], ring[7]], Vector3.UP, color)


## Like taper, with rounded upright corners and a rounded rim: neighbouring faces share their light, so edges look soft.
## The foot is darker where it stands on something. In a strip, a metre of the way round takes one length of the picture.
func rounded(base: Vector3, bottom: Vector2, top: Vector2, height: float, radius: float, color: Color, yaw: float = 0.0, foot: float = 0.55) -> void:
	var b := Basis(Vector3.UP, yaw)
	if plain:
		_plain_block(base, b, bottom, top, height, minf(radius * 0.5, height * 0.4), color, foot)
		return
	var r: float = minf(radius, minf(height * 0.6, minf(top.x, top.y) * 0.45))
	var levels: Array = [[0.0, 0.0, 0.0, foot], [minf(0.06, height * 0.4), 0.0, 0.0, 1.0], [height - r, 0.0, 0.0, 1.0], [height - r * 0.3, r * 0.3, 0.7, 1.0], [height, r, 1.0, 1.0]]
	var first: int = _verts.size()
	for l in levels:
		var half: Vector2 = bottom.lerp(top, l[0] / height) * 0.5 - Vector2.ONE * l[1]
		var cut: float = maxf(r - l[1], 0.0) * 0.75
		var ring: Array = [Vector2(half.x, half.y - cut), Vector2(half.x - cut, half.y), Vector2(cut - half.x, half.y), Vector2(-half.x, half.y - cut),
			Vector2(-half.x, cut - half.y), Vector2(cut - half.x, -half.y), Vector2(half.x - cut, -half.y), Vector2(half.x, cut - half.y), Vector2(half.x, half.y - cut)]
		var out: Array = [Vector2(1, 0), Vector2(0, 1), Vector2(0, 1), Vector2(-1, 0), Vector2(-1, 0), Vector2(0, -1), Vector2(0, -1), Vector2(1, 0), Vector2(1, 0)]
		var around: float = 0.0
		for i in range(9):
			if i > 0:
				around += ring[i].distance_to(ring[i - 1])
			var side: Vector2 = out[i] * (1.0 - l[2])
			_point(base + b * Vector3(ring[i].x, l[0], ring[i].y), b * Vector3(side.x, l[2], side.y).normalized(), color * l[3], Vector2(around, 1.0 - l[0] / height), 0.0)
	for k in range(levels.size() - 1):
		for i in range(8):
			var a: int = first + k * 9 + i
			_tri(a, a + 1, a + 10, false)
			_tri(a, a + 10, a + 9, false)
	var lid: int = _verts.size()
	for i in range(8):
		var p: Vector3 = _verts[first + 36 + i]
		var q: Vector3 = b.inverse() * (p - base)
		_point(p, Vector3.UP, color, Vector2(q.x + 0.37, 0.5 + q.z / maxf(top.y, 0.4)), 0.0)
	for i in range(1, 7):
		_tri(lid, lid + i, lid + i + 1, false)
	if base.y > 0.3: # Seen from below in the chase view
		_face([_verts[first], _verts[first + 1], _verts[first + 2], _verts[first + 3], _verts[first + 4], _verts[first + 5], _verts[first + 6], _verts[first + 7]], Vector3.DOWN, color * 0.6)


## Stands in for a rounded block from far away: four sides and a lid, a little smaller to match its rim.
func _plain_block(base: Vector3, b: Basis, bottom: Vector2, top: Vector2, height: float, cut: float, color: Color, foot: float) -> void:
	var ring: Array[Vector3] = []
	for level in [[bottom * 0.5, 0.0], [top * 0.5 - Vector2.ONE * cut * 0.5, height]]:
		for c in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			ring.append(base + b * Vector3(c.x * level[0].x, level[1], c.y * level[0].y))
	for i in range(4):
		var j: int = (i + 1) % 4
		var n: Vector3 = (ring[i] + ring[j]) * 0.5 - base
		n.y = 0.0
		var first: int = _verts.size()
		var wide: float = ring[i].distance_to(ring[j])
		for at in [[i, foot, 0.0, 1.0], [j, foot, wide, 1.0], [4 + j, 1.0, wide, 0.0], [4 + i, 1.0, 0.0, 0.0]]:
			_point(ring[at[0]], n.normalized(), color * at[1], Vector2(at[2], at[3]), 0.0)
		_tri(first, first + 1, first + 2, false)
		_tri(first, first + 2, first + 3, false)
	var lid: int = _verts.size()
	for i in range(4):
		_point(ring[4 + i], Vector3.UP, color, Vector2(0.1 + 0.4 * (i % 2), 0.3), 0.0)
	_tri(lid, lid + 1, lid + 2, false)
	_tri(lid, lid + 2, lid + 3, false)


## Smooth skin over rows of points, all rows of the same length. Seen from outside, a row runs left to right and the rows go up.
## shade: how much light each point of a row gets, 1 if left out.
func skin(rows: Array, color: Color, stretch: float = 1.0, shade: Array = []) -> void:
	var first: int = _verts.size()
	var wide: int = rows[0].size()
	for j in range(rows.size()):
		var along: float = 0.0
		for i in range(wide):
			var right: Vector3 = rows[j][mini(i + 1, wide - 1)] - rows[j][maxi(i - 1, 0)]
			var up: Vector3 = rows[mini(j + 1, rows.size() - 1)][i] - rows[maxi(j - 1, 0)][i]
			along += rows[j][i].distance_to(rows[j][maxi(i - 1, 0)])
			_point(rows[j][i], right.cross(up).normalized(), color if shade.is_empty() else color * shade[i], Vector2(along * stretch, 1.0 - float(j) / (rows.size() - 1)), 0.0)
	for j in range(rows.size() - 1):
		for i in range(wide - 1):
			var a: int = first + j * wide + i
			_tri(a, a + wide, a + wide + 1, false)
			_tri(a, a + wide + 1, a + 1, false)


## Turned shape standing on base: outline lists [radius, height, shade] from the foot up. Closed on top.
func turned(base: Vector3, outline: Array, color: Color, sides: int = 12) -> void:
	if plain:
		sides = 6
		outline = [outline[0], outline[-1]] if outline.size() < 4 else [outline[0], outline[-2], outline[-1]]
	var first: int = _verts.size()
	var tall: float = maxf(outline[-1][1], 0.001)
	for k in range(outline.size()):
		var lower: Array = outline[maxi(k - 1, 0)]
		var upper: Array = outline[mini(k + 1, outline.size() - 1)]
		var slope: Vector2 = Vector2(upper[1] - lower[1], lower[0] - upper[0]).normalized()
		for i in range(sides + 1):
			var d := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
			_point(base + d * outline[k][0] + Vector3.UP * outline[k][1], (d * slope.x + Vector3.UP * slope.y).normalized(), color * outline[k][2], Vector2(TAU * outline[0][0] * i / sides, 1.0 - outline[k][1] / tall), 0.0)
	for k in range(outline.size() - 1):
		for i in range(sides):
			var a: int = first + k * (sides + 1) + i
			_tri(a, a + sides + 1, a + sides + 2, false)
			_tri(a, a + sides + 2, a + 1, false)
	var rim: int = first + (outline.size() - 1) * (sides + 1)
	var lid: int = _verts.size()
	for i in range(sides):
		_point(_verts[rim + i], Vector3.UP, color * outline[-1][2], Vector2(0.1, 0.3), 0.0)
	for i in range(1, sides - 1):
		_tri(lid, lid + i, lid + i + 1, false)


## Straight board from a to b, `wide` across and `deep` upright.
func beam(a: Vector3, b: Vector3, wide: float, deep: float, color: Color) -> void:
	var along: Vector3 = (b - a).normalized()
	var u: Vector3 = along.cross(Vector3.UP).normalized() * wide * 0.5
	var v: Vector3 = u.normalized().cross(along) * deep * 0.5
	var ring: Array = [u + v, v - u, -u - v, u - v]
	for i in range(4):
		var p: Vector3 = ring[i]
		var q: Vector3 = ring[(i + 1) % 4]
		_face([a + p, a + q, b + q, b + p], p + q, color)
	for way in [-1.0, 1.0]:
		var at: Vector3 = a if way < 0.0 else b
		_face([at + ring[0], at + ring[1], at + ring[2], at + ring[3]], along * way, color)


## A side view, as points of (along, height), given a width. Along runs to +Z before turning by yaw.
func extrude(o: Vector3, yaw: float, outline: Array, width: float, color: Color) -> void:
	var b := Basis(Vector3.UP, yaw)
	for way in [-1.0, 1.0]:
		flat(o + b * Vector3(way * width * 0.5, 0, 0), b, outline, color, way)
	var mid := Vector2.ZERO
	for p in outline:
		mid += p / outline.size()
	for i in range(outline.size()):
		var p: Vector2 = outline[i]
		var q: Vector2 = outline[(i + 1) % outline.size()]
		var out: Vector2 = (q - p).orthogonal()
		if out.dot((p + q) * 0.5 - mid) < 0.0:
			out = -out
		_face([o + b * Vector3(-width * 0.5, p.y, p.x), o + b * Vector3(width * 0.5, p.y, p.x), o + b * Vector3(width * 0.5, q.y, q.x), o + b * Vector3(-width * 0.5, q.y, q.x)], b * Vector3(0, out.y, out.x), color)


## Flat piece within a ring of points. Must be convex.
func fan(ring: Array, facing: Vector3, color: Color) -> void:
	_face(ring, facing, color)


## Upright flat shape of (along, height) points, facing its own +X or -X. Must be convex.
func flat(o: Vector3, b: Basis, outline: Array, color: Color, way: float) -> void:
	var pts: Array[Vector3] = []
	for p in outline:
		pts.append(o + b * Vector3(0, p.y, p.x))
	_face(pts, b * Vector3(way, 0, 0), color)


## Round plate facing n.
func disc(centre: Vector3, n: Vector3, radius: float, color: Color, sides: int = 14) -> void:
	var u: Vector3 = n.cross(Vector3.UP).normalized()
	var pts: Array[Vector3] = []
	for i in range(sides):
		pts.append(centre + (u * cos(TAU * i / sides) + Vector3.UP * sin(TAU * i / sides)) * radius)
	_face(pts, n, color)


## Convex flat shape whose front is the side that `facing` points to.
func _face(pts: Array, facing: Vector3, color: Color) -> void:
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	var flip: bool = n.dot(facing) > 0.0 # Front faces are clockwise
	n = n if flip else -n
	var first: int = _verts.size()
	for p in pts:
		_point(p, n, color, Vector2.ZERO, 0.0)
	for i in range(1, pts.size() - 1):
		_tri(first, first + i, first + i + 1, flip)


## Cone or cylinder standing on its base, without the base.
func cone(base: Vector3, r0: float, r1: float, height: float, color: Color, sides: int = 10) -> void:
	var first: int = _verts.size()
	for i in range(sides + 1):
		var d := Vector3(cos(TAU * i / sides), 0.0, sin(TAU * i / sides))
		var n: Vector3 = (d * height + Vector3.UP * (r0 - r1)).normalized()
		_point(base + d * r0, n, color, Vector2.ZERO, 0.0)
		_point(base + d * r1 + Vector3.UP * height, n, color, Vector2.ZERO, 0.0)
	for i in range(sides):
		var a: int = first + i * 2
		_tri(a, a + 1, a + 3, false)
		_tri(a, a + 3, a + 2, false)
	var top: int = _verts.size()
	_point(base + Vector3.UP * height, Vector3.UP, color, Vector2.ZERO, 0.0)
	for i in range(sides + 1):
		_point(_verts[first + i * 2 + 1], Vector3.UP, color, Vector2.ZERO, 0.0)
	for i in range(sides):
		_tri(top, top + 1 + i, top + 2 + i, false)


## Pipe or board following a polyline. profile lists [offset, height] from the left foot to the right foot.
## uv.x is the distance along it divided by tile.
func sweep(points: Array, closed: bool, profile: Array, color: Color, tile: float, ground: TrackData = null, rounded: bool = false) -> void:
	var sides: PackedVector2Array = mitres(points, closed)
	var count: int = points.size()
	var stations: int = count + 1 if closed else count
	var foot := PackedFloat32Array() # Height of the ground at each point
	for c in points:
		foot.append(ground.get_drawn_height(c) if ground != null else 0.0)
	var facing: Array[Vector2] = [] # Outward, as (sideways, up), of each facet
	for f in range(profile.size() - 1):
		facing.append(Vector2(-(profile[f + 1][1] - profile[f][1]), profile[f + 1][0] - profile[f][0]).normalized())
	for f in range(profile.size() - 1):
		var p0: Array = profile[f]
		var p1: Array = profile[f + 1]
		var ends: Array[Vector2] = [facing[f], facing[f]]
		if rounded: # Neighbouring facets share their light, so it runs round without edges
			ends = [(facing[maxi(f - 1, 0)] + facing[f]).normalized(), (facing[f] + facing[mini(f + 1, facing.size() - 1)]).normalized()]
		var first: int = _verts.size()
		var along: float = 0.0
		for s in range(stations):
			var c: Vector2 = points[s % count]
			if s > 0:
				along += c.distance_to(points[(s - 1) % count])
			var side: Vector2 = sides[s % count]
			var unit: Vector2 = side.normalized()
			for k in range(2):
				var facet: Vector2 = ends[k]
				var n := Vector3(unit.x * facet.x, facet.y, unit.y * facet.x)
				var p: Array = p0 if k == 0 else p1
				var at: Vector2 = c + side * p[0]
				_point(Vector3(at.x, p[1] + foot[s % count], at.y), n, color, Vector2(along / tile, float(f + k) / (profile.size() - 1)), 0.0)
		for s in range(stations - 1):
			var a: int = first + s * 2
			_tri(a, a + 1, a + 3, false)
			_tri(a, a + 3, a + 2, false)
	if closed:
		return
	for e in [0, count - 1]: # Cut ends
		var c: Vector2 = points[e]
		var out: Vector2 = (c - points[1 if e == 0 else e - 1]).normalized()
		var first: int = _verts.size()
		for p in profile:
			var at: Vector2 = c + sides[e] * p[0]
			_point(Vector3(at.x, p[1] + foot[e], at.y), Vector3(out.x, 0.0, out.y), color * 0.8, Vector2(0.3, 0.5), 0.0)
		for i in range(1, profile.size() - 1):
			_tri(first, first + i, first + i + 1, e != 0)


## Flat strip along a closed line, between two sideways offsets, with uv in metres. strength (0..1 at each point) narrows it.
func ribbon(points: Array, from: float, to: float, y: float, color: Color, strength := PackedFloat32Array(), stripe := Color.TRANSPARENT) -> void:
	var sides: PackedVector2Array = mitres(points, true)
	var n: int = points.size()
	for i in range(n):
		var j: int = (i + 1) % n
		var wide := [1.0, 1.0] if strength.is_empty() else [strength[i], strength[j]]
		if wide[0] + wide[1] <= 0.0:
			continue
		var pieces: int = 1 if stripe.a == 0.0 else 2
		for k in range(pieces):
			var first: int = _verts.size()
			for e in range(2):
				var t: float = float(k + e) / pieces
				var c: Vector2 = points[i].lerp(points[j], t)
				var side: Vector2 = sides[i].lerp(sides[j], t)
				for off in [from, lerp(from, to, lerp(wide[0], wide[1], t))]:
					var at: Vector2 = c + side * off
					_point(Vector3(at.x, y, at.y), Vector3.UP, stripe if k == 1 else color, at, 0.0)
			var flip: bool = to < from
			_tri(first, first + 1, first + 3, flip)
			_tri(first, first + 3, first + 2, flip)


## Flat polygon facing up, with uv in metres.
func polygon(outline: PackedVector2Array, y: float, color: Color, tile: float) -> void:
	var first: int = _verts.size()
	for p in outline:
		_point(Vector3(p.x, y, p.y), Vector3.UP, color, p / tile, 0.0)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for t in range(0, tris.size(), 3):
		var a: Vector2 = outline[tris[t]]
		var turn: float = (outline[tris[t + 1]] - a).cross(outline[tris[t + 2]] - a)
		_tri(first + tris[t], first + tris[t + 1], first + tris[t + 2], turn < 0.0)


## Shadow strip beside a polyline, fading out over `reach` on both sides. For soft_shadow.gdshader.
func shadow_line(points: Array, closed: bool, half_width: float, reach: float, y: float) -> void:
	var sides: PackedVector2Array = mitres(points, closed)
	var stations: int = points.size() + 1 if closed else points.size()
	for way in [-1.0, 1.0]:
		var first: int = _verts.size()
		for s in range(stations):
			var i: int = s % points.size()
			for edge in [half_width * 0.8, half_width + reach]:
				var at: Vector2 = points[i] + sides[i] * way * edge
				_shade(Vector3(at.x, y, at.y), 1.0 if edge < half_width else 0.0)
		for s in range(stations - 1):
			var a: int = first + s * 2
			_tri(a, a + 1, a + 3, false)
			_tri(a, a + 3, a + 2, false)


## Shadow under a rectangular object, fading out over `reach` all round.
func shadow_rect(centre: Vector3, size: Vector2, reach: float, strength: float = 1.0) -> void:
	var h: Vector2 = size * 0.5
	var first: int = _verts.size()
	for ring in range(3):
		for i in range(12): # Rounded corners: three points to each
			var corner: int = i / 3
			var sx: float = 1.0 if corner == 0 or corner == 3 else -1.0
			var sz: float = 1.0 if corner < 2 else -1.0
			var a: float = PI * 0.5 * corner + PI * 0.25 * (i % 3)
			var inset: float = minf(0.35 * reach, 0.8 * minf(h.x, h.y))
			var grow: float = [0.0, 0.65, 1.35][ring] * reach
			_shade(centre + Vector3(sx * (h.x - inset) + cos(a) * grow, 0.0, sz * (h.y - inset) + sin(a) * grow), [1.0, 0.45, 0.0][ring] * strength)
	for i in range(1, 11):
		_tri(first, first + i, first + i + 1, false)
	for ring in range(2):
		for i in range(12):
			var a: int = first + ring * 12 + i
			var b: int = first + ring * 12 + (i + 1) % 12
			_tri(a, b, b + 12, false)
			_tri(a, b + 12, a + 12, false)


func commit(parent: Node, material: Material, with_normals: bool = false, cuts: Array = []) -> MeshInstance3D:
	if _verts.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _verts
	arrays[Mesh.ARRAY_TEX_UV] = _uvs
	arrays[Mesh.ARRAY_COLOR] = _colors
	if with_normals:
		arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_INDEX] = _indices
	if not cuts.is_empty() and _indices.size() > 3 * MANY:
		for tile in cut(arrays, cuts):
			show(parent, tile, material)
		return null
	return show(parent, arrays, material)


static func show(parent: Node, arrays: Array, material: Material) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


## Splits a mesh into tiles, so the ones out of view are not drawn. cuts: where to cut across x, and across z.
static func cut(arrays: Array, cuts: Array) -> Array:
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var wide: int = cuts[0].size() + 1
	var tile_of := PackedInt32Array()
	tile_of.resize(at.size())
	for i in range(at.size()):
		tile_of[i] = cuts[0].bsearch(at[i].x) + wide * cuts[1].bsearch(at[i].z)
	var out: Array = []
	for t in range(wide * (cuts[1].size() + 1)):
		var used := PackedInt32Array() # Old place of each point in the tile
		var place: Dictionary = {}
		var part := PackedInt32Array()
		for i in range(0, index.size(), 3):
			if tile_of[index[i]] != t: # A triangle belongs where its first corner is
				continue
			for k in range(i, i + 3):
				var v: int = index[k]
				if not place.has(v):
					place[v] = used.size()
					used.append(v)
				part.append(place[v])
		if part.is_empty():
			continue
		var tile: Array = []
		tile.resize(Mesh.ARRAY_MAX)
		for kind in range(Mesh.ARRAY_INDEX):
			if arrays[kind] != null:
				var values = arrays[kind].duplicate()
				values.resize(used.size())
				for i in range(used.size()):
					values[i] = arrays[kind][used[i]]
				tile[kind] = values
		tile[Mesh.ARRAY_INDEX] = part
		out.append(tile)
	return out


## Sideways vector at each point of a polyline, lengthened at corners so the edges stay parallel.
static func mitres(points: Array, closed: bool) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n: int = points.size()
	for i in range(n):
		var before: Vector2 = points[i] - points[(i - 1 + n) % n] if closed or i > 0 else Vector2.ZERO
		var after: Vector2 = points[(i + 1) % n] - points[i] if closed or i < n - 1 else Vector2.ZERO
		if before == Vector2.ZERO:
			before = after
		if after == Vector2.ZERO:
			after = before
		var a: Vector2 = before.normalized().orthogonal()
		var b: Vector2 = after.normalized().orthogonal()
		var mid: Vector2 = (a + b).normalized() if (a + b).length() > 0.1 else a
		out.append(mid / max(mid.dot(a), 0.5))
	return out


func _point(p: Vector3, n: Vector3, color: Color, uv: Vector2, glow: float) -> void:
	_verts.append(p)
	if strip >= 0:
		uv.y = (strip + 0.04 + 0.92 * clampf(uv.y, 0.0, 1.0)) / STRIPS
	_uvs.append(uv)
	_normals.append(n)
	var l: float = glow if glow > 0.0 else light_at(p, n)
	var c: Color = color * (pow(l, 1.0 / 2.2) / 1.25) # Display space, with a little headroom; see venue.gdshader
	if tube_z.is_empty() and glow == 0.0: # Outdoors: blue sky in the shade, warm sun
		var sun: float = smoothstep(0.62, 1.08, l)
		c = Color(c.r * lerpf(0.90, 1.05, sun), c.g * lerpf(0.97, 1.0, sun), c.b * lerpf(1.10, 0.93, sun))
	_colors.append(Color(c.r, c.g, c.b))


func _shade(p: Vector3, strength: float) -> void:
	_verts.append(p)
	_normals.append(Vector3.UP)
	_uvs.append(Vector2.ZERO)
	_colors.append(Color(0.0, 0.0, 0.0, strength))


func _tri(a: int, b: int, c: int, flip: bool) -> void:
	_indices.append(a)
	_indices.append(c if flip else b)
	_indices.append(b if flip else c)
