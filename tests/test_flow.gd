extends TestCase
## Boots the real main scene headless and walks the whole flow: BOOT -> HOME
## -> the bedroom (TUTORIAL: the story card) -> PLAYING up to a cheese flag
## -> PAUSED (the room stands still) -> PLAYING -> the app closed and
## reopened (the run carries on from the cheese flag: T04) -> the room
## finished -> RESULTS (the recap) -> the craft shelf -> the next room -> the
## house -> HOME -> reset.

var _main: Node


func _wait(cond: Callable, max_frames: int = 1800) -> bool:
	for i in max_frames:
		if cond.call():
			return true
		await tree.process_frame
	return bool(cond.call())


func _button(node_name: String) -> BaseButton:
	for n in tree.root.find_children(node_name, "BaseButton", true, false):
		if (n as BaseButton).is_visible_in_tree():
			return n
	return null


func _press(node_name: String) -> bool:
	var b := _button(node_name)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	await tree.process_frame
	return true


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.path_override, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _boot() -> void:
	App.reset_for_tests()
	_main = (load("res://main.tscn") as PackedScene).instantiate()
	add(_main)


func _close_app() -> void:
	Save.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_main.queue_free()
	await tree.process_frame
	await tree.process_frame
	App.reset_for_tests()


func _on(screen: String) -> bool:
	return await _wait(func() -> bool: return App.screen_name == screen and not App.transitioning)


func _sim() -> RoomSim:
	return App.current.get("sim")


func test_full_screen_flow_and_state_machine() -> void:
	Save.path_override = temp_path("flow")
	App.clock.synthetic = true
	App.clock.reset()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "boots to HOME")
	eq((_button("PlayButton") as Button).text, "PLAY", "a new player is offered PLAY")
	ok(App.state_log.has("BOOT>HOME"), "BOOT>HOME transition recorded")
	ok(await _press("PlayButton"), "PLAY")
	ok(await _on("play"), "straight into the bedroom")
	eq(App.state, "TUTORIAL", "a first visit is guided")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "StoryModal"), "the story card")
	var t0 := _sim().time
	for i in 30:
		await tree.process_frame
	eq(_sim().time, t0, "the room waits while the story card is open")
	ok(await _press("OkButton"), "onward")
	ok(await _wait(func() -> bool: return App.modal_count() == 0), "the card closes")
	ok((_disk()["house"]["told"] as Array).has("bedroom_intro"), "and won't be shown again")

	# play to the first cheese flag with the reference route
	App.current.call("start_autoplay")
	ok(await _wait(func() -> bool: return _sim().checkpoint >= 0, 60 * 30), "the first cheese flag")
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "the guide steps aside at the first flag")
	eq(int(_disk()["house"]["run"]["checkpoint"]), 0, "the flag is saved at once (T04)")
	eq(_disk()["house"]["flags"], ["bedroom_c16"], "and its craft piece")

	# ---- pause: the room stands still
	App.handle_back()
	eq(App.state, "PAUSED", "the back button pauses")
	var tp := _sim().time
	var at := _sim().pos
	for i in 60:
		await tree.process_frame
	eq(_sim().time, tp, "a second paused: no time passes in the room")
	eq(_sim().pos, at, "and Sir Crumb hasn't moved")
	ok(await _press("ResumeButton"), "Resume")
	ok(await _wait(func() -> bool: return App.state == "PLAYING"), "playing again")

	# ---- T04: the app closed mid-room
	App.current.set("autoplay", false)
	await tree.process_frame
	await _close_app()
	_boot()
	ok(await _wait(func() -> bool: return App.state == "HOME" and not App.transitioning), "reopened to HOME")
	eq((_button("PlayButton") as Button).text, "CONTINUE", "CONTINUE is offered")
	ok((tree.root.find_children("ProgressLine", "Label", true, false)[0] as Label).text.contains("bedroom"), "home says where the run is")
	ok(await _press("PlayButton"), "CONTINUE")
	ok(await _on("rooms"), "the house")
	eq((_button("Room1Button") as Button).text, "Continue", "the bedroom says Continue")
	ok(await _press("Room1Button"), "continue the bedroom")
	ok(await _on("play"), "back in the bedroom")
	eq(App.modal_count(), 0, "no story card the second time")
	var sim := _sim()
	eq(sim.checkpoint, 0, "the run carries on from its cheese flag (T04)")
	eq(sim.pos, sim.checkpoints[0]["pos"], "standing at it")

	# ---- finish the room: the recap
	App.current.call("start_autoplay")
	var pilot: Pilot = App.current.get("_pilot")
	# carry on the route from the cheese flag: skip the steps already done
	while pilot.i < pilot.steps.size() and not (str(pilot.steps[pilot.i][0]) == "go" and int(pilot.steps[pilot.i][1]) == 19):
		pilot.i += 1
	ok(await _on("recap"), "the bedroom is done")
	eq(App.state, "RESULTS", "RESULTS")
	ok((_disk()["house"]["done"] as Array).has("bedroom"), "and saved")
	eq(_disk()["house"]["run"], {}, "the run is over")
	ok(_button("NextRoomButton") != null and (_button("NextRoomButton") as Button).text.contains("Study"), "the study is next")
	ok(await _press("CraftButton"), "the craft shelf")
	ok(await _on("craft"), "craft shelf")
	ok(_button("CraftShieldButton") != null, "the Button Shield can be crafted")
	App.current.call("craft", "shield")
	eq(_disk()["house"]["tools"], ["shield"], "crafted, and saved")
	eq(Progress.house(Save.data).pieces(), 0, "for both pieces")
	App.handle_back()
	ok(await _on("rooms"), "the house")
	eq((_button("Room2Button") as Button).text, "Play", "the study is open")
	ok(await _press("Room2Button"), "the study")
	ok(await _on("play"), "in the study")
	ok(_sim().shield, "carrying the Button Shield")
	ok(await _wait(func() -> bool: return App.modal_count() > 0 and App.top_modal().name == "StoryModal"), "the study's story card")
	ok(await _press("OkButton"), "onward")
	ok(await _wait(func() -> bool: return App.modal_count() == 0), "closed")
	App.handle_back()
	ok(await _press("PauseRoomsButton"), "back to the house from the pause menu")
	ok(await _on("rooms"), "the house")
	App.handle_back()
	ok(await _on("home"), "home")

	# ---- reset
	Save.reset_progress()
	App.go("play", {"room": "bedroom"})
	ok(await _on("play"), "the bedroom after a reset")
	eq(App.state, "TUTORIAL", "the guide is offered again")
	eq(_sim().checkpoint, -1, "from the start")

	App.reset_for_tests()
	App.clock.synthetic = false
	App.clock.reset()
	Save.path_override = ""
