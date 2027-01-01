extends SceneTree
## Turns the *_mesh.json files bake.py left in a folder into meshes beside the baked textures:
##   godot --headless --path . -s tools/car_bake/save_meshes.gd -- /tmp


func _initialize() -> void:
	var folder: String = OS.get_cmdline_user_args()[0]
	for file in DirAccess.get_files_at(folder):
		if not file.ends_with("_mesh.json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(folder.path_join(file)))
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _to_vec3(d["vertices"])
		arrays[Mesh.ARRAY_NORMAL] = _to_vec3(d["normals"])
		var uv := PackedVector2Array()
		for i in range(0, d["uvs"].size(), 2):
			uv.append(Vector2(d["uvs"][i], d["uvs"][i + 1]))
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(d["indices"])
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.set_meta("plate", Vector4(d["plate"][0], d["plate"][1], d["plate"][2], d["plate"][3])) # Where the door number is: centre u, half width, v from, v to
		ResourceSaver.save(mesh, "res://src/car/baked/%s_shell.res" % file.trim_suffix("_mesh.json"), ResourceSaver.FLAG_COMPRESS)
	quit()


func _to_vec3(a: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(0, a.size(), 3):
		out.append(Vector3(a[i], a[i + 1], a[i + 2]))
	return out
