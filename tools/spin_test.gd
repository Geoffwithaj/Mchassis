extends SceneTree
## Holds a steady corner on flat, open carpet, then opens the throttle, and prints how far the car slides.
##   godot --headless --path . -s tools/spin_test.gd -- class=formula1 chassis=x1 steer=0.6 speed=5 throttle=1.0
## Options: sauce=0.5  motor=<id>  surface=outdoor_asphalt. Steering winds on from 1.5 to 2.5 s; the throttle opens at 4 s and stays open for 2 s.
## Steer and throttle are fractions of full travel. Slide is the angle between where the car points and where it goes.

const STEP := 0.01


func _initialize() -> void:
	var o := {"class": "formula1", "chassis": "x1", "steer": "0.6", "speed": "5", "throttle": "1.0", "sauce": "0.5"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(o["class"])
	cfg.apply_chassis_preset(o["chassis"])
	if o.has("motor"): cfg.apply_motor_preset(o["motor"])
	cfg.tire_sauce = float(o["sauce"])
	if o.has("surface"): cfg.apply_surface_preset(o["surface"])

	var car := VehicleState.new()
	car.reset(Vector3.ZERO, 0.0, cfg.get_cg_height_m())
	var solver := RCPhysicsSolver.new()
	var before: float = 0.0
	var after: float = 0.0
	var began := Time.get_ticks_usec()
	for i in range(int(6.0 / STEP)):
		var t: float = i * STEP
		var hold: float = clamp((float(o["speed"]) - car.speed_mps) * 0.8 + 0.1, 0.0, 1.0)
		solver.step(car, cfg, null, float(o["steer"]) * clamp(t - 1.5, 0.0, 1.0), float(o["throttle"]) if t >= 4.0 else hold, 0.0, STEP)
		var v: Vector3 = Basis(car.orientation).inverse() * car.velocity
		var slide: float = rad_to_deg(abs(atan2(v.x, -v.z))) if car.speed_mps > 0.5 else 0.0
		if t < 4.0:
			before = max(before, slide)
		else:
			after = max(after, slide)
	var cost: float = float(Time.get_ticks_usec() - began) / (6.0 / RCPhysicsSolver.SUBSTEP_DT)
	print("%s %s %dT %s steer=%s speed=%s throttle=%s sauce=%s | slide before=%.0f after=%.0f deg, flipped=%s, %.0f us/step" % [o["class"], o["chassis"], cfg.pinion_teeth, cfg.motor_id, o["steer"], o["speed"], o["throttle"], o["sauce"], before, after, car.is_flipped, cost])
	quit()
