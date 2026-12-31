class_name LapTimer
extends RefCounted

## Tracks live lap time, last lap, best lap, lap count, and sequential sector checkpoints
## so laps cannot be cheated by reversing across the start/finish line.

var current_lap_time: float = 0.0
var last_lap_time: float = 0.0
var best_lap_time: float = 0.0
var lap_count: int = 0
var timer_active: bool = false

var _next_sector_idx: int = 1
var _prev_pos_2d: Vector2 = Vector2.ZERO
var _has_prev: bool = false


func reset(start_pos: Vector3) -> void:
	current_lap_time = 0.0
	last_lap_time = 0.0
	best_lap_time = 0.0
	lap_count = 0
	timer_active = false
	_next_sector_idx = 1
	_prev_pos_2d = Vector2(start_pos.x, start_pos.z)
	_has_prev = true


func update(pos: Vector3, track: TrackData, dt: float) -> Dictionary:
	var event := {"lap_completed": false, "new_best": false, "lap_time": 0.0}
	if track == null or track.timing_gates.is_empty():
		return event

	var cur_2d := Vector2(pos.x, pos.z)
	if not _has_prev:
		_prev_pos_2d = cur_2d
		_has_prev = true
		return event

	if timer_active:
		current_lap_time += dt

	var num_gates: int = track.timing_gates.size()

	# Check sequential sector gates (1..N-1)
	if _next_sector_idx < num_gates:
		var g: Dictionary = track.timing_gates[_next_sector_idx]
		if _crossed_gate(_prev_pos_2d, cur_2d, g["a"], g["b"], g["forward"]):
			_next_sector_idx += 1
	if timer_active and not track.posts.is_empty():
		for i in range(_next_sector_idx, num_gates):
			var post: Dictionary = track.timing_gates[i]
			if post.has("wrong") and _crossed_gate(_prev_pos_2d, cur_2d, post["a"], post["wrong"], post["forward"]):
				event["missed"] = "WRONG SIDE OF THE POST"

	# Check Start/Finish gate (index 0)
	var sf: Dictionary = track.timing_gates[0]
	if _crossed_gate(_prev_pos_2d, cur_2d, sf["a"], sf["b"], sf["forward"]):
		if not timer_active:
			timer_active = true
			current_lap_time = 0.0
			_next_sector_idx = 1
		elif _next_sector_idx >= num_gates and current_lap_time > 2.5:
			# Completed full valid lap!
			last_lap_time = current_lap_time
			lap_count += 1
			event["lap_completed"] = true
			event["lap_time"] = last_lap_time
			if best_lap_time <= 0.0 or last_lap_time < best_lap_time:
				best_lap_time = last_lap_time
				event["new_best"] = true
			current_lap_time = 0.0
			_next_sector_idx = 1
		elif not track.posts.is_empty() and _next_sector_idx > 1: # Missed a post or cut the track: start again from here
			event["missed"] = "LAP NOT COUNTED"
			current_lap_time = 0.0
			_next_sector_idx = 1

	_prev_pos_2d = cur_2d
	return event


static func _crossed_gate(p0: Vector2, p1: Vector2, ga: Vector2, gb: Vector2, fwd: Vector2) -> bool:
	var motion: Vector2 = p1 - p0
	if motion.length_squared() < 0.000001:
		return false
	if motion.dot(fwd) <= 0.0:
		return false
	return _segments_intersect(p0, p1, ga, gb)


static func _segments_intersect(a1: Vector2, a2: Vector2, b1: Vector2, b2: Vector2) -> bool:
	var r: Vector2 = a2 - a1
	var s: Vector2 = b2 - b1
	var denom: float = r.x * s.y - r.y * s.x
	if abs(denom) < 0.000001:
		return false
	var qp: Vector2 = b1 - a1
	var t: float = (qp.x * s.y - qp.y * s.x) / denom
	var u: float = (qp.x * r.y - qp.y * r.x) / denom
	return t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0


static func format_time(sec: float) -> String:
	if sec <= 0.0:
		return "--:--.---"
	var mins: int = int(sec / 60.0)
	var rem: float = sec - float(mins) * 60.0
	return "%02d:%06.3f" % [mins, rem]
