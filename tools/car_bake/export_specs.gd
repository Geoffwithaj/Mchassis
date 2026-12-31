extends SceneTree
## Writes every body's shape to a JSON file for bake.py, with the wheel openings of a car it goes on.


func _initialize() -> void:
	var out: Dictionary = {}
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class("open")
	for id in BodySpecs.get_ids():
		var kind: String = BodySpecs.get_kind(id)
		if kind == "formula":
			continue
		cfg.apply_chassis_preset({"mini": "m07", "rally": "xv02", "gt": "x4", "touring": "a800r", "fwd_touring": "fwd_tc"}.get(kind, "m07"))
		cfg.apply_body(id)
		var spec: Dictionary = BodySpecs.get_spec(id).duplicate(true)
		var map := BodyBuilder.ShellMap.new(spec, cfg)
		spec["arch"] = [map.arch_radius / map.k, map.axle_y / map.k]
		spec["map"] = [map.k, map.kx, map.wb]
		spec["corners"] = [BodyBuilder._corner_sweep(spec, 0), BodyBuilder._corner_sweep(spec, 1)]
		out[id] = spec
	FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
