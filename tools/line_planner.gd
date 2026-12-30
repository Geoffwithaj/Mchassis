extends RefCounted
## Turns a track's rough driving_line into something the scripted driver can follow.

const SPACING := 0.12
const CLEARANCE := 0.30 # From the car's centre to the middle of a barrier


## Pulls the closed line tight, like a string, while keeping it clear of the barriers.
static func smooth_line(track: TrackData, clearance: float = CLEARANCE) -> Array[Vector2]:
	var pts: Array[Vector2] = _resample(track.driving_line)
	for pass_no in range(260):
		for i in range(pts.size()):
			var p: Vector2 = pts[i].lerp((pts[i - 1] + pts[(i + 1) % pts.size()]) * 0.5, 0.9)
			for seg in track.wall_segments:
				var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, seg["a"], seg["b"])
				var gap: float = p.distance_to(near)
				if gap < clearance and gap > 0.001:
					p = near + (p - near) / gap * clearance
			if track.has_grass:
				var on: Vector2 = Vector2.INF
				for q in track.centre_line:
					if p.distance_squared_to(q) < p.distance_squared_to(on):
						on = q
				p = on + (p - on).limit_length(track.lane_half_width - 0.15)
			pts[i] = p
		if pass_no % 40 == 39:
			pts = _resample(pts)
	return pts


static func _resample(raw: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var left: float = 0.0
	for i in range(raw.size()):
		var a: Vector2 = raw[i]
		var b: Vector2 = raw[(i + 1) % raw.size()]
		var length: float = a.distance_to(b)
		while left < length:
			out.append(a.lerp(b, left / length))
			left += SPACING
		left -= length
	return out


## Speeds (m/s) that hold corner_g in the bends and brake_g when slowing or speeding up.
static func plan_speeds(pts: Array[Vector2], corner_g: float, brake_g: float, top: float) -> Array[float]:
	var n: int = pts.size()
	var out: Array[float] = []
	var span: int = 4
	for i in range(n):
		var a: Vector2 = pts[i - span]
		var b: Vector2 = pts[i]
		var c: Vector2 = pts[(i + span) % n]
		var bend: float = 2.0 * abs((b - a).cross(c - b)) / max(a.distance_to(b) * b.distance_to(c) * a.distance_to(c), 0.0001)
		out.append(min(top, sqrt(corner_g * 9.81 / max(bend, 0.01))))
	for _lap in range(2):
		for i in range(n):
			var step: float = 2.0 * brake_g * 9.81 * SPACING
			out[i] = min(out[i], sqrt(out[i - 1] * out[i - 1] + step))
			out[-1 - i] = min(out[-1 - i], sqrt(out[-i] * out[-i] + step))
	return out
