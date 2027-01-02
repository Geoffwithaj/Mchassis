extends SceneTree
## Runs a whole race meeting without a screen, with a computer driver in the player's car, and checks heats, ranking and mains.
##   godot --headless --path . -s tools/meeting_test.gd -- class=modern_mini chassis=m07 track=carcar_a
## Options: player=0 (skill)  seed=1  share=0.3 (of each race's length)  retire=2 (leaves that round a third of the way)  drive=0 (works the player's races out as well: many meetings in a second)

var _bad: int = 0


func _initialize() -> void:
	var o := {"class": "modern_mini", "chassis": "m07", "track": "carcar_a", "player": "0", "seed": "1", "retire": "0", "share": "1", "drive": "1"}
	for arg in OS.get_cmdline_user_args():
		o[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
	var track: TrackData = TrackData.create_preset(o["track"])
	var cfg := ChassisConfig.new()
	cfg.load_catalogs()
	cfg.apply_class(o["class"])
	cfg.apply_chassis_preset(o["chassis"])
	cfg.apply_surface_preset(track.default_surface_id)
	var m := Meeting.new(track, cfg, int(o["seed"]))
	_rule(m.drivers.size() == 12, "not twelve drivers")
	for h in 2:
		_rule(m.drivers.filter(func(d): return d["heat"] == h).size() == 6, "heats of different sizes")
	var names := {}
	var paints := {}
	for d in m.drivers:
		names[d["name"]] = true
		paints[d["cfg"].body_color_id] = true
	_rule(names.size() == 12 and paints.size() == 12, "two drivers alike")
	while not m.over and _bad == 0:
		var what: String = m.describe_next()
		var qualifying: bool = m.is_qualifying()
		var grids: Array = m.get_grids()
		var before: Dictionary = {}
		for d in m.drivers:
			before[d["name"]] = d["round"]
		var race: Race = m.make_race(track)
		_rule(race.entries.size() == 6 and race.player != null and race.length == (180.0 if qualifying else 300.0), "wrong race")
		_rule(grids.any(func(g): return g.map(func(d): return d["name"]) == race.entries.map(func(e): return e["name"])), "not on the grid as listed")
		race.length *= float(o["share"])
		race.player.hand_over(float(o["player"]), 50 + m.rounds_done)
		race.player.reaction = 0.2
		var stop: float = race.length / 3.0 if qualifying and m.rounds_done + 1 == int(o["retire"]) else INF
		while o["drive"] == "1" and race.stage != Race.Stage.OVER and race.clock < stop:
			race.step(1.0 / 60.0)
		var order: Array = race.order.map(func(e): return e["name"])
		m.finish(race)
		_rule(m.drivers.all(func(d): return d == m.you or d["last"]["done"] or race.stage == Race.Stage.OVER), "somebody has no result")
		print("%s: %s" % [what, ", ".join(race.order.map(func(e): return "%s %d/%.1f" % [e["name"], e["laps"], e["time"]]))])
		for d in m.drivers:
			_rule(not Race.is_better(before[d["name"]], d["round"]), "a best round got worse")
		if not qualifying:
			for main in m.mains:
				if m.you in main and stop == INF and o["drive"] == "1":
					_rule(main.map(func(d): return d["name"]) == order, "the main's results are in another order than the race")
	_rule(m.mains.size() == 2 and m.mains[0].size() == 6 and m.mains[1].size() == 6, "mains of different sizes")
	for a in m.mains[0]:
		for b in m.mains[1]:
			_rule(not Race.is_better(b["round"], a["round"]), "better qualified, but in the B main")
	var ranking: Array = m.get_ranking()
	for k in range(1, 12):
		_rule(k == 6 or not Race.is_better(ranking[k]["last"], ranking[k - 1]["last"]), "overall out of order")
	for k in range(12):
		var d: Dictionary = ranking[k]
		print("  %2d %-8s %-7s %5s %s  qualifying %2d/%.1f  main %2d/%.1f  best %.2f" % [k + 1, d["name"], d["cfg"].chassis_id, "%.2f" % d["skill"] if d != m.you else "-", m.get_main(d), d["round"]["laps"], d["round"]["time"], d["last"]["laps"], d["last"]["time"], d["last"]["best"]])
	print("meeting_test: %s" % ("all rules kept" if _bad == 0 else "%d FAILED" % _bad))
	quit(mini(_bad, 1))


func _rule(ok: bool, what: String) -> void:
	if not ok:
		_bad += 1
		if _bad < 10:
			print("   FAIL: ", what)
