extends SceneTree
## Runs whole races without a screen, with a computer driver in the player's car, and checks the grid, positions and results.
##   godot --headless --path . -s tools/race_rules_test.gd -- class=modern_mini chassis=m07 track=carcar_a
## Options: minutes=2  cars=5  low=-1  high=0.3  player=-0.5 (skill; "none" leaves the player's car standing on the grid)  seed=1

var _bad: int = 0


func _initialize() -> void:
	var o := {"class": "modern_mini", "chassis": "m07", "track": "carcar_a", "minutes": "2", "cars": "5", "low": "-1", "high": "0.3", "player": "-0.5", "seed": "1"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var track: TrackData = TrackData.create_preset(o["track"])
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(o["class"])
	cfg.apply_chassis_preset(o["chassis"])
	cfg.apply_surface_preset(track.default_surface_id)
	var race := Race.new(track, Race.make_grid(cfg, int(o["cars"]), float(o["low"]), float(o["high"]), int(o["seed"])), float(o["minutes"]), int(o["seed"]))
	if o["player"] != "none":
		race.player.hand_over(float(o["player"]), 99)
		race.player.reaction = 0.3
	var cars: Array[RaceCar] = race.field.cars
	for i in range(cars.size()):
		_rule(race.order[i] == race.entries[i], "the grid isn't in order")
		for j in range(i):
			_rule(CarContact.get_overlap(cars[i].state, cars[i].cfg, cars[j].state, cars[j].cfg) == 0.0, "two cars in the same grid spot")
	var order: Array = race.order.duplicate()
	var changes: int = 0
	var flickers: int = 0       # Places swapped and back again within half a second
	var last_change := {}
	var frames: int = 0
	var first_lap: float = 0.0
	while race.stage != Race.Stage.OVER and frames < 60 * 60 * 20:
		race.step(1.0 / 60.0)
		frames += 1
		if race.clock < 0.0:
			_rule(cars.all(func(c): return c.state.speed_mps < 0.05), "moved before the start")
		if first_lap == 0.0 and cars.any(func(c): return not c.laps.is_empty()):
			first_lap = race.clock
		var now: Array = race.order.duplicate()
		for i in range(now.size()):
			if now[i] != order[i]:
				if i == 0 or now[i - 1] == order[i - 1]:
					changes += 1
					var key: int = race.entries.find(now[i]) * race.entries.find(order[i])
					if race.clock - last_change.get(key, -9.0) < 0.5:
						flickers += 1
					last_change[key] = race.clock
		order = now
	print("%s %s: started to first lap %.1f s, %d changes of place (%d back within half a second), over at %.1f s, %d knocks" % [o["track"], o["chassis"], first_lap, changes, flickers, race.clock, race.field.touches])
	var before: Dictionary = {}
	for e in order:
		var car: RaceCar = e["car"]
		print("   %-7s %-10s skill %5s  %d laps %7.2f s%s  best %.2f  knocks %d rolls %d marshal %d" % [e["name"], car.cfg.chassis_id, "%.2f" % car.driver.skill if car.driver else "-", e["laps"], e["time"], "" if e["done"] else " (not finished)",
			e["best"], car.knocks, car.rolls, car.marshals])
		if e["done"]:
			_rule(e["time"] >= race.length, "finished before the time was up")
			var ran: float = 0.0
			for t in car.laps.slice(0, e["laps"]):
				ran += t
			_rule(ran < e["time"] and ran > e["time"] - 15.0, "laps don't add up to the time")
		if not before.is_empty() and before["done"] and e["done"]:
			var ahead: int = before["laps"] - e["laps"]
			_rule(ahead > 0 or (ahead == 0 and before["time"] <= e["time"]), "results out of order")
		before = e
	if o["player"] != "none":
		_rule(order.all(func(e): return e["done"]), "somebody didn't finish")
	print("race_rules_test: %s" % ("all rules kept" if _bad == 0 else "%d FAILED" % _bad))
	quit(mini(_bad, 1))


func _rule(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		if _bad < 10:
			print("   FAIL: ", what)
