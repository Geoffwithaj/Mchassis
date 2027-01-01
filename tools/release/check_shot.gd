extends SceneTree
func _initialize(): _go()
func _go():
	var m = load("res://scenes/main.tscn").instantiate(); root.add_child(m)
	for i in 5: await process_frame
	m._touch_mode = true; m._update_layout()
	for t in ["carcar_a","dirt_lot_c"]:
		m._load_track(t, true); m._follow_track_class(); m._car_node.rebuild_visuals(m._cfg); m._reset_car_to_grid(); m._hud.update_badge(m._cfg, m._track); m._update_layout()
		for i in 12: await process_frame
		var im = root.get_texture().get_image(); im.save_png(OS.get_environment("OUT")+"_"+t+".png"); print("SHOT ",t," ",m._cfg.class_id," ",RenderingServer.get_video_adapter_name()," ",ProjectSettings.get_setting("rendering/renderer/rendering_method"))
	quit()
