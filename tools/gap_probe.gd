extends SceneTree
## Buggy Lot's jumps at a range of speeds: how far the car flies, how it comes down, and getting out after falling short.
##   godot --headless --path . -s tools/gap_probe.gd
const STEP := 0.01
func _initialize() -> void:
	var cfg := ChassisConfig.new()
	cfg.load_catalogs(); cfg.apply_class("rally"); cfg.apply_chassis_preset("xv02"); cfg.apply_motor_preset("bl_17_5t"); cfg._enforce_class()
	var track := TrackData.create_preset("buggy_lot")
	cfg.apply_surface_preset(track.default_surface_id)
	var car := VehicleState.new()
	# name, take-off x, z, way, run-up, throttle in the air
	for jump in [["GAP", 0.05, 0.8, -1.0, 3.5], ["BACK", -1.0, -7.4, 1.0, 3.5], ["FRONT", 3.5, 5.5, 1.0, 2.8]]:
		for speed in [1.5, 2.5, 3.0, 3.5, 4.0, 4.5, 5.0, 5.5]:
			var way: float = jump[3]
			track.place_car(car, jump[1] - way * jump[4], jump[2], -PI * 0.5 * way, cfg.get_cg_height_m())
			car.velocity = Vector3(way * speed, 0.0, 0.0)
			for w in range(4):
				car.wheel_omega[w] = speed / cfg.get_tire_radius_m(w < 2)
			var solver := RCPhysicsSolver.new()
			var took := -9.0
			var at_lip := 0.0
			var left := INF
			var air := 0.0
			var lands := 0.0
			var least := INF
			var flights: Array[String] = []
			var from := INF
			for i in range(250):
				var past: float = (car.position.x - jump[1]) * way
				var thr: float = clamp((speed - car.speed_mps) * 1.5 + 0.25, 0.0, 1.0)
				solver.step(car, cfg, track, 0.0, thr, 0.0, STEP)
				if past < 0.0: at_lip = car.speed_mps
				elif past > 5.0 or car.is_flipped: break
				var flying: bool = car.wheel_grounded.count(false) == 4
				if flying and from == INF: from = past
				elif not flying and from != INF:
					if past - from > 0.15: flights.append("%.2f..%.2f" % [from, past])
					from = INF
				if past > -0.3 and car.wheel_grounded.count(false) == 4:
					air += STEP
					left = past
				elif left < INF and lands == 0.0:
					lands = past
				if past > 0.0: least = min(least, car.speed_mps)
			print("%s %.1f m/s (%.1f at lip): %.2f s air, lands %.2f m past, slowest after %.1f, all wheels off %s%s" % [jump[0], speed, at_lip, air, lands, least, ", ".join(flights), " FLIPPED" if car.is_flipped else ""])
	# Dropped into the gap facing every way: drive out forward or back
	var stuck := 0
	var tries := 0
	for x in [-0.2, -0.6, -0.9, -1.2, -1.5]:
		for k in range(8):
			var ok := false
			for drive in [[0.5, 0.0], [-1.0, 0.6], [1.0, -0.6], [-1.0, -0.6], [0.6, 0.6]]:
				track.place_car(car, x, 0.8, k * PI / 4.0, cfg.get_cg_height_m())
				var solver := RCPhysicsSolver.new()
				var from := car.position
				for i in range(300):
					solver.step(car, cfg, track, drive[1], drive[0], 0.0, STEP)
				if not car.is_flipped and car.position.distance_to(from) > 0.6:
					ok = true
					break
			tries += 1
			if not ok: stuck += 1
	print("GAP START %d places and headings, %d can't get out" % [tries, stuck])
	quit()
