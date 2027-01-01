class_name RaceLine
extends RefCounted

## The line round a track that computer drivers aim for, with the room they have on each side of it.
## Worked out once by tools/make_race_lines.gd, as it takes far too long to do in the game.

const PATH := "res://data/race_lines.json"

static var _cache: Dictionary = {}

var points := PackedVector2Array()  # Evenly spaced, in the direction of travel
var gaps := PackedFloat32Array()    # Distance to the next point (m)
var bends := PackedFloat32Array()   # 1/radius at each point, + = right
var rights := PackedVector2Array()  # Sideways, to the right
var room_left := PackedFloat32Array() # How far to each side the car's centre can go (m)
var room_right := PackedFloat32Array()
var along := PackedFloat32Array()   # Distance from the first point (m)
var length: float = 0.0


static func for_track(track_id: String) -> RaceLine:
	if _cache.is_empty():
		_cache = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	var saved = _cache.get(track_id)
	if saved is Dictionary: # Turned into a line the first time it is asked for
		var xy: Array = saved["points"]
		var pts := PackedVector2Array()
		for i in range(0, xy.size(), 2):
			pts.append(Vector2(xy[i], xy[i + 1]))
		saved = from_points(pts)
		saved.room_left = PackedFloat32Array(_cache[track_id]["left"])
		saved.room_right = PackedFloat32Array(_cache[track_id]["right"])
		_cache[track_id] = saved
	return saved


static func from_points(pts: PackedVector2Array) -> RaceLine:
	var line := RaceLine.new()
	line.points = pts
	var n: int = pts.size()
	for i in range(n):
		var a: Vector2 = pts[posmod(i - 3, n)]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[(i + 3) % n]
		line.along.append(line.length)
		line.gaps.append(b.distance_to(pts[(i + 1) % n]))
		line.length += line.gaps[i]
		line.bends.append(2.0 * (b - a).cross(c - b) / maxf(a.distance_to(b) * b.distance_to(c) * a.distance_to(c), 0.0001))
		line.rights.append((pts[(i + 1) % n] - pts[i - 1]).normalized().orthogonal() * -1.0)
	return line


## The point nearest p, looking a little way on from the last one. With everywhere, looks at the whole lap.
func find(p: Vector2, last: int, everywhere: bool = false) -> int:
	var n: int = points.size()
	var best: int = last
	for k in range(-6, 13) if not everywhere else range(n):
		var i: int = posmod(last + k, n)
		if p.distance_squared_to(points[i]) < p.distance_squared_to(points[best]):
			best = i
	return best


## How far p is to the right of the line at point i.
func side_of(p: Vector2, i: int) -> float:
	return (p - points[i]).dot(rights[i])


## Distance along the lap from point a to b, from -half a lap to +half a lap.
func ahead_of(a: int, b: int) -> float:
	return fposmod(along[b] - along[a] + length * 0.5, length) - length * 0.5
