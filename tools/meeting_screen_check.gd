extends "res://tools/race_screen_check.gd"
## Goes through a race meeting in the real game: menu, heats, a visit to practice, retiring, the main and the final results.
##   godot --headless --path . -s tools/meeting_screen_check.gd -- track=carcar_a
## Options as for race_screen_check.gd. "seconds" is the length of each race.

func _go() -> void:
	for _i in 4:
		await process_frame
	_m.set_process(false)
	var radio := BotRadio.new()
	radio.main = _m
	_m._radio = radio
	var menu: MainMenu = _m._menu
	menu.race["track"] = _o["track"]
	_press("meeting")
	await _wait()
	_rule(menu._page == "new_meeting", "no page for a new meeting")
	menu.race["track"] = _o["track"]
	if _o["class"] != "":
		menu.race["class"] = _o["class"]
	menu._show_page("new_meeting", true)
	if _o["chassis"] != "":
		menu.race["car"] = "kit:" + _o["chassis"]
		menu._show_page("new_meeting", true)
	await _shot("m1_new")
	_press("start")
	await _wait()
	var m: Meeting = menu.meeting
	_rule(m != null and menu._page == "meeting" and menu.visible and _m._demo != null, "no meeting")
	await _shot("m2_heats")
	_rule(root.gui_get_focus_owner() != null and root.gui_get_focus_owner().get_meta("row") == "heat", "the next heat isn't picked out")
	for nth in 4:
		var what: String = m.describe_next()
		_press("heat")
		await _wait()
		var race: Race = _m._race
		_rule(race != null and race.entries.size() == 6 and _m._rivals.size() == 5 and _m._voices.size() == 5 and not menu.visible, "no race with six cars")
		_rule(race.player.cfg == _m._cfg and _m._state == race.player.state and _m._track.track_id == m.track_id, "not the player's car on the meeting's track")
		_rule(range(5).all(func(k): return _m._others[k].cfg == race.field.cars.filter(func(c): return c != race.player)[k].cfg), "looks and cars mixed up")
		race.length = float(_o["seconds"])
		radio.bot = null
		_play(7.0)
		if nth == 0:
			await _shot("m3_racing")
		_m._toggle_setup_sheet()
		_rule(menu._page == "paused", "no pause page")
		if nth == 1:
			await _shot("m4_paused")
			_press("retire")
		else:
			menu.go_back()
			var t: float = 0.0
			while not menu.is_showing_results() and t < 180.0:
				_play(0.5)
				t += 0.5
			_rule(menu.is_showing_results(), "no results")
			await _shot("m5_results_%d" % nth)
			_press("continue") # Some of the others may still be driving
		await _wait()
		_rule(_m._race == null and _m._rivals.is_empty() and menu._page == "meeting", "not back at the standings")
		_rule(m.drivers.all(func(d): return d == m.you or d["last"]["laps"] > 0), "somebody has no result")
		print("   %s: %s, now %s" % [what, MainMenu._describe_result(m.you["last"]), MainMenu.PLACES[m.get_ranking().find(m.you)]])
		await _shot("m6_standings_%d" % nth)
		if nth == 0: # Off to practice on another track and in another car, and back
			menu.go_back()
			_rule(menu._page == "home", "not back in the main menu")
			_press("practice")
			await _wait()
			_play(1.0)
			_rule(_m._hud.visible and _m._race == null, "no practice between heats")
			_m._cfg.change_class("touring_fwd" if _m._cfg.class_catalog.has("touring_fwd") else "open")
			_m._load_track("carcar_b" if _o["track"] != "carcar_b" else "carcar_a", true)
			_m._open_menu()
			_press("meeting")
			await _wait()
			_rule(menu._page == "meeting" and menu.meeting == m, "the meeting is gone")
	_rule(m.over, "the meeting isn't over")
	_press("new")
	await _wait()
	_rule(menu._page == "new_meeting", "no new meeting after the last")
	_press("start")
	await _wait()
	_rule(menu.meeting != m and menu.meeting.rounds_done == 0, "the old meeting went on")
	print("meeting_screen_check %s: %s" % [_o["track"], "all rules kept" if _bad == 0 else "%d FAILED" % _bad])
	quit(mini(_bad, 1))


func _wait() -> void:
	await process_frame
	await process_frame
