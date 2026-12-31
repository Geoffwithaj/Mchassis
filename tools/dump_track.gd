extends SceneTree
## Writes a flat track's lines to a file for tools/bake_carpet.py.
##   godot --headless --path . -s tools/dump_track.gd -- <track> <file.json>


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var track: TrackData = TrackData.create_preset(args[0])
	var out := {"half": [track.half_width + 0.2, track.half_depth + 0.2], "walls": [], "line": _points(track.driving_line), "tubes": TrackBuilder.tubes_for(track), "tube_y": 4.5}
	for strip in track.barrier_strips:
		out["walls"].append(_points(strip))
	var edge: Array = track.get_outer_perimeter_points()
	out["walls"].append(_points(edge + [edge[0]]))
	FileAccess.open(args[1], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()


func _points(line: Array) -> Array:
	return line.map(func(p): return [p.x, p.y])
