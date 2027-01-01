extends SceneTree
## Turns 3D scans of trees and grass (Poly Haven, CC0) into flat pictures for tools/make_outdoor_photos.py.
##   xvfb-run godot --path . --rendering-driver opengl3 -s tools/render_trees.gd -- <folder with the glTF models> <folder for the pictures>
## Prints the true size of each, which goes into TREE_KINDS in src/track/outdoor_scene.gd.

const KINDS: Array = [ # Model, part of it, and how far to turn it (degrees)
	["fir_tree_01", 0, 0.0], ["fir_tree_01", 0, 100.0], ["fir_sapling_medium", 0, 0.0], ["fir_sapling_medium", 1, 0.0],
	["jacaranda_tree", 0, 0.0], ["jacaranda_tree", 0, 90.0], ["searsia_lucida", 0, 0.0], ["searsia_lucida", 2, 0.0],
	["grass_medium_02", 0, 0.0], ["grass_medium_02", 2, 0.0], ["grass_medium_02", 4, 0.0], ["dandelion_01", 2, 0.0],
]
const TURF: Array = [["grass_medium_02", 0], ["grass_medium_02", 1], ["grass_medium_02", 2]] # Laid close together for the lawn
const TURF_TILE := 1.9 # Metres, as in ground.gdshader
const SIZE := Vector2i(1024, 2048)


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var view := SubViewport.new()
	view.size = SIZE
	view.transparent_bg = true
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var sun := DirectionalLight3D.new()
	view.add_child(sun)
	sun.look_at_from_position(Vector3(0.45, 0.86, 0.55), Vector3.ZERO)
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	var around := WorldEnvironment.new()
	around.environment = Environment.new()
	around.environment.background_mode = Environment.BG_CLEAR_COLOR
	around.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	around.environment.ambient_light_color = Color(0.72, 0.82, 1.0)
	around.environment.ambient_light_energy = 0.75
	view.add_child(around)
	var camera := Camera3D.new()
	view.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true

	var loaded: Dictionary = {}
	for i in range(KINDS.size()):
		var kind: Array = KINDS[i]
		if not loaded.has(kind[0]):
			var doc := GLTFDocument.new()
			var state := GLTFState.new()
			doc.append_from_file("%s/%s/%s.gltf" % [args[0], kind[0], kind[0]], state)
			loaded[kind[0]] = doc.generate_scene(state)
			view.add_child(loaded[kind[0]])
		for key in loaded:
			loaded[key].visible = key == kind[0]
		var part: MeshInstance3D = null
		var n: int = 0
		for c in loaded[kind[0]].find_children("*", "MeshInstance3D", true, false):
			c.visible = n == kind[1]
			if c.visible:
				part = c
			n += 1
		_prepare(part.mesh)
		part.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(kind[2])), Vector3.ZERO)
		var box: AABB = part.global_transform * part.get_aabb()
		# The picture always fills its cell: the camera is stretched to the shape of the tree
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.size = maxf(box.size.y, box.size.x * SIZE.y / SIZE.x)
		var mid: Vector3 = box.get_center()
		camera.look_at_from_position(Vector3(mid.x, box.position.y + camera.size * 0.5, box.end.z + 5.0), Vector3(mid.x, box.position.y + camera.size * 0.5, 0.0))
		camera.far = box.size.z + 20.0
		sun.directional_shadow_max_distance = box.size.z + 20.0
		for _f in range(3):
			await process_frame
		view.get_texture().get_image().save_png("%s/tree_%d.png" % [args[1], i])
		print("TREE %d %s size %.2f x %.2f m" % [i, kind[0], box.size.x, box.size.y])

	# A square of lawn from straight above that joins up with itself
	view.size = Vector2i(2048, 2048)
	view.transparent_bg = false
	around.environment.background_color = Color(0.10, 0.09, 0.05)
	around.environment.background_mode = Environment.BG_COLOR
	for key in loaded:
		loaded[key].visible = false
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for kind in TURF:
		var part: MeshInstance3D = loaded[kind[0]].find_children("*", "MeshInstance3D", true, false)[kind[1]]
		var spots: Array[Transform3D] = []
		for _i in range(2400):
			var p := Vector2(rng.randf(), rng.randf()) * TURF_TILE
			var turn := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.2, 0.9)) # Trodden, so it leans
			turn = turn.scaled(Vector3.ONE * rng.randf_range(0.45, 0.8))
			for x in [-TURF_TILE, 0.0, TURF_TILE]:
				for z in [-TURF_TILE, 0.0, TURF_TILE]:
					var at := Vector2(p.x + x, p.y + z)
					if at.x > -0.3 and at.y > -0.3 and at.x < TURF_TILE + 0.3 and at.y < TURF_TILE + 0.3:
						spots.append(Transform3D(turn, Vector3(at.x, 0.0, at.y)))
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = part.mesh
		many.instance_count = spots.size()
		for i in range(spots.size()):
			many.set_instance_transform(i, spots[i])
		var m := MultiMeshInstance3D.new()
		m.multimesh = many
		view.add_child(m)
	camera.size = TURF_TILE
	camera.look_at_from_position(Vector3(TURF_TILE * 0.5, 3.0, TURF_TILE * 0.5), Vector3(TURF_TILE * 0.5, 0.0, TURF_TILE * 0.5), Vector3.FORWARD)
	camera.far = 5.0
	sun.directional_shadow_max_distance = 5.0
	for _f in range(3):
		await process_frame
	view.get_texture().get_image().save_png("%s/turf.png" % args[1])
	quit()


func _prepare(mesh: Mesh) -> void:
	for s in range(mesh.get_surface_count()):
		var m: BaseMaterial3D = mesh.surface_get_material(s)
		if m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.35
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.backlight_enabled = true
			m.backlight = Color(0.35, 0.45, 0.12)
		m.metallic = 0.0
		m.roughness = 1.0
