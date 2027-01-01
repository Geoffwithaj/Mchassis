extends SceneTree
## Checks the car data: every class, chassis and motor gives a legal setup, every body is baked,
## and a saved setup naming a body that no longer exists loads with a legal one. Ends with BAD=0 when all is well.
##   godot --headless --path . -s tools/car_check.gd

var _bad := 0


func _initialize() -> void:
	var c := ChassisConfig.new()
	c.load_catalogs()
	for cl in c.class_catalog:
		c.apply_class(cl)
		var rules: Dictionary = c.get_class_rules()
		for ch in rules["chassis"]:
			if not c.chassis_catalog.has(ch):
				_fail("missing chassis %s" % ch)
				continue
			c.apply_chassis_preset(ch)
			for m in rules["motors"]:
				c.apply_motor_preset(m)
				var pinions: Array = c.get_legal_pinions().map(func(p): return int(p))
				if not (c.front_tire_id in c.get_legal_tires(true) and c.rear_tire_id in c.get_legal_tires(false) and c.body_style in c.get_legal_bodies()
						and c.pinion_teeth in pinions and c.mass_kg >= c.get_min_mass_kg() - 1e-6
						and minf(c.ride_height_front_mm, c.ride_height_rear_mm) >= c.get_min_ride_height_mm()):
					_fail("illegal setup %s %s %s" % [cl, ch, m])

	for ch in c.chassis_catalog:
		c.apply_class("open")
		c.apply_chassis_preset(ch)
		for wb in c.wheelbase_options_mm:
			var d: Dictionary = c.to_setup_dict()
			d["body_style"] = "removed_body"
			d["wheelbase_mm"] = wb
			var e := ChassisConfig.new()
			e.load_catalogs()
			e.from_setup_dict(d)
			if not e.body_style in e.get_legal_bodies() or e.wheelbase_mm != wb:
				_fail("removed body on %s %s gives %s %s" % [ch, wb, e.body_style, e.wheelbase_mm])

	for id in BodySpecs.get_ids():
		BodyBuilder.get_body_label(id)
		for part in ["shell.res", "color.png", "finish.png", "relief.png"]:
			if not ResourceLoader.exists(BodyBuilder.BAKED % [id, part]):
				_fail("%s has no %s" % [id, part])
	print("BAD=%d" % _bad)
	quit(0 if _bad == 0 else 1)


func _fail(what: String) -> void:
	print(what)
	_bad += 1
