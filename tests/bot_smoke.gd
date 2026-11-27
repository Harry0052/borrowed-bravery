extends Bot
## Play-test bot: starts the real game and plays it with real touch events -
## the story card, the guide, holding the arrow to walk, walking and jumping
## with two fingers at once, the push button on the pencil (and the ruler
## falling into a bridge), a fall and the respawn that puts the pencil back
## (T03), the app sent to the background at a cheese flag (T04), the cat's
## ring checked on screen against the rules' number (T05), all three rooms to
## the end (T06), the craft shelf, and the buttons' layout checked at this
## screen size with normal and larger controls (T02). On every screen, every
## piece of text is checked for size and contrast.
##   tools/run_bot.sh bot_smoke.gd <shots dir> 844x390

const MIN_PX := 13


func _sim() -> RoomSim:
	return App.current.get("sim")


func _text(node_name: String) -> String:
	var n := find(node_name)
	if n is Label:
		return (n as Label).text
	if n is Button:
		return (n as Button).text
	return ""


func _disk() -> Dictionary:
	var store := SaveStore.new(Save.store.path, Save.store.defaults, Progress.SAVE_VERSION)
	store.sanitize_fn = Progress.sanitize
	store.load_data()
	return store.data


func _coach_text() -> String:
	var coach: Array = App.current.find_children("*", "Coach", true, false)
	if coach.is_empty() or not (coach[0] as Coach).is_showing():
		return ""
	return (coach[0] as Coach).text


func _audit_text(where: String) -> void:
	var small: PackedStringArray = []
	var faint: PackedStringArray = []
	for n in App.get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if not c.is_visible_in_tree() or c.modulate.a < 0.5 or c.get_global_rect().size.x < 1.0:
			continue
		var text := ""
		if c is Label:
			text = (c as Label).text
		elif c is Button:
			text = (c as Button).text
		if text.strip_edges().is_empty():
			continue
		var px := c.get_theme_font_size("font_size")
		if px < MIN_PX:
			small.append("'%s' %d px" % [text.left(24), px])
		var fg := c.get_theme_color("font_color")
		var ratio := _contrast(fg, _background(c))
		var need := 3.0 if px >= 19 else 4.5
		if ratio < need:
			faint.append("'%s' %.1f:1" % [text.left(24), ratio])
	expect(small.is_empty(), "%s: no text smaller than %d px %s" % [where, MIN_PX, ", ".join(small)])
	expect(faint.is_empty(), "%s: every text has enough contrast %s" % [where, ", ".join(faint)])


func _background(c: Control) -> Color:
	var node: Node = c
	while node != null:
		if node is Button:
			var sb := (node as Button).get_theme_stylebox("normal")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		if node is PanelContainer:
			var sb := (node as PanelContainer).get_theme_stylebox("panel")
			if sb is StyleBoxFlat and (sb as StyleBoxFlat).bg_color.a > 0.5:
				return (sb as StyleBoxFlat).bg_color
		node = node.get_parent()
	return Pal.NIGHT


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * float(f.call(c.r)) + 0.7152 * float(f.call(c.g)) + 0.0722 * float(f.call(c.b))


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


func _screen() -> void:
	audit_layout()
	_audit_text(App.screen_name if App.modal_count() == 0 else str(App.top_modal().name))


## T02 on the real screen: the buttons as laid out right now never overlap each other, the pause
## button or the room's name and counts, and they sit inside the screen.
func _check_controls(tag: String) -> void:
	var rs: Dictionary = App.current.call("controls")
	var keys := rs.keys()
	var bad: PackedStringArray = []
	for i in keys.size():
		var a: Rect2 = rs[keys[i]]
		if not get_viewport().get_visible_rect().encloses(a):
			bad.append("%s off screen" % keys[i])
		for j in range(i + 1, keys.size()):
			if a.intersects(rs[keys[j]]):
				bad.append("%s/%s" % [keys[i], keys[j]])
	var hud := find("Hud")
	if hud != null:
		for k in ["left", "right", "jump", "act"]:
			if hud.get_global_rect().intersects(rs[k]):
				bad.append("hud/%s" % k)
	expect(bad.is_empty(), "%s: the on-screen buttons don't overlap %s" % [tag, ", ".join(bad)])
	expect((rs["jump"] as Rect2).size.x >= 64.0 and (rs["left"] as Rect2).size.x >= 64.0, "%s: the buttons are big enough (jump %d px, arrows %d px)" % [tag, int((rs["jump"] as Rect2).size.x), int((rs["left"] as Rect2).size.x)])


func _hold_button(k: String, secs: float, index: int = 0) -> void:
	var r: Rect2 = (App.current.call("controls") as Dictionary)[k]
	touch_down(r.get_center(), index)
	await wait(secs)
	touch_up(r.get_center(), index)


## Is the cat's ring drawn where the rules say it reaches? Samples the ring on screen at several angles.
func _ring_on_screen(i: int) -> float:
	var view: RoomView = App.current.get("view")
	var s := _sim()
	var c: Dictionary = s.cats[i]
	var center := Vector2(float(c["x"]), float(c["y"]) - s.ht() * 0.5)
	var r := s.cat_radius(i)
	var img := get_viewport().get_texture().get_image()
	var sx := float(img.get_width()) / get_viewport().get_visible_rect().size.x
	var hits := 0
	var tried := 0
	for a in [PI * 1.25, PI * 1.5, PI * 1.75, PI * 1.1, PI * 1.9]:
		var w := center + Vector2(cos(a), sin(a)) * r
		var p := view.to_screen(w)
		if not get_viewport().get_visible_rect().grow(-4.0).has_point(p):
			continue
		tried += 1
		var best := INF
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				var px := img.get_pixel(clampi(int((p.x + dx) * sx), 0, img.get_width() - 1), clampi(int((p.y + dy) * sx), 0, img.get_height() - 1))
				best = minf(best, Vector3(px.r - Pal.LIGHT.r, px.g - Pal.LIGHT.g, px.b - Pal.LIGHT.b).length())
		if best < 0.35:
			hits += 1
	return float(hits) / float(maxi(1, tried))


func _tap_in_list(node_name: String) -> bool:
	var c := await wait_for(node_name)
	if c == null:
		return false
	var sc := _scroll_parent(c)
	if sc != null:
		sc.ensure_control_visible(c)
		await wait(0.25)
	await tap(c.get_global_rect().get_center())
	await wait(0.2)
	return true


func _autoplay_until(cond: Callable, secs: float) -> bool:
	App.current.set("autoplay", true)
	var ok := await wait_until(cond, secs)
	return ok


func run() -> void:
	step("cold start: the title")
	await wait_state("HOME")
	await wait(0.8)
	_screen()
	await shot("home")
	expect(_text("PlayButton") == "PLAY", "a new player is offered PLAY")

	step("settings from home")
	await tap_node("SettingsButton")
	await wait_for("SettingsModal")
	await wait(0.4)
	_screen()
	# a short landscape screen: the settings scroll, as they would under a thumb
	await _tap_in_list("ReducedMotionToggle")
	expect(bool(Save.setting("reduced_motion")), "reduce-motion toggle switches on")
	await _tap_in_list("ReducedMotionToggle")
	expect(not bool(Save.setting("reduced_motion")), "and off again")
	await _tap_in_list("BigControlsToggle")
	expect(bool(Save.setting("big_controls")), "the larger-controls toggle switches on")
	await _tap_in_list("BigControlsToggle")
	await _tap_in_list("DoneButton")
	await wait(0.3)

	# ---- the bedroom, by hand ---------------------------------------------------------------------------------
	step("the bedroom: the story card")
	await tap_node("PlayButton")
	await wait_screen("play")
	expect(await wait_for("StoryModal") != null, "a story card opens the room")
	await wait(0.4)
	_screen()
	await shot("story")
	await tap_node("OkButton")
	await wait(0.5)
	expect(App.state == "TUTORIAL", "the first room is guided")
	_screen()
	_check_controls("normal controls")
	expect(_coach_text().contains("arrow"), "the guide: hold the arrow to walk ('%s')" % _coach_text())
	await shot("guide")

	step("walking: hold the right arrow")
	var x0 := _sim().pos.x
	await _hold_button("right", 1.0)
	await wait(0.2)
	expect(_sim().pos.x > x0 + 100.0, "holding the arrow walks right (%d px)" % int(_sim().pos.x - x0))
	expect(_coach_text().contains("jump"), "the guide: tap to jump ('%s')" % _coach_text())

	step("two thumbs at once: walk and jump")
	var rr: Rect2 = (App.current.call("controls") as Dictionary)["right"]
	var jr: Rect2 = (App.current.call("controls") as Dictionary)["jump"]
	touch_down(rr.get_center(), 0)
	await wait(0.15)
	touch_down(jr.get_center(), 1)
	var rose := await wait_until(func() -> bool: return _sim().vel.y < 0.0, 0.5)
	await wait(0.25)
	touch_up(jr.get_center(), 1)
	# let go of the arrow as he lands, before he walks off the far side of the books
	await wait_until(func() -> bool: return _sim().on_ground, 1.5)
	touch_up(rr.get_center(), 0)
	await wait(0.3)
	expect(rose, "jumping while the other thumb walks: both work")
	expect(_sim().pos.y < 13 * 32 - 1.0, "up on the books")
	await shot("on_the_books")

	step("the route to the pencil (autoplay), then the push button by hand")
	App.current.call("start_autoplay")
	var pilot: Pilot = App.current.get("_pilot")
	while pilot.i < pilot.steps.size() and str(pilot.steps[pilot.i][0]) != "hop":
		pilot.i += 1
	pilot.i += 1   # the books are done
	expect(await wait_until(func() -> bool: return pilot.i < pilot.steps.size() and str(pilot.steps[pilot.i][0]) == "act", 20.0), "at the pencil")
	App.current.set("autoplay", false)
	await wait(0.3)
	expect(App.state == "PLAYING", "the guide stepped aside at the first cheese flag")
	await tap((App.current.call("controls") as Dictionary)["act"].get_center())
	await wait(0.2)
	expect(bool(_sim().lever_on.get("1", false)), "the push button topples the pencil")
	await wait(0.9)
	expect(float(_sim().tilt.get("a", 0.0)) >= 1.0, "and the ruler falls into a bridge")
	await shot("bridge")

	step("T03: a fall puts the pencil back")
	var flag_pos: Vector2 = _sim().checkpoints[_sim().checkpoint]["pos"]
	_sim().die("tacks")
	await wait_until(func() -> bool: return _sim().alive, 3.0)
	expect(_sim().lever_on.is_empty() and _sim().tilt.is_empty(), "the pencil stands and the ruler is up again")
	expect(_sim().pos == flag_pos, "back at the cheese flag")
	await shot("respawn")

	step("T04: at a cheese flag, the app goes to the background")
	get_tree().root.propagate_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	await wait(0.2)
	expect(int(_disk()["house"]["run"].get("checkpoint", -1)) == _sim().checkpoint, "the run's cheese flag is on disk")

	step("on to the cat (autoplay)")
	# carry on the route from the walk to the pencil (the fall put it back), not counting that fall
	pilot.i = 0
	while pilot.i < pilot.steps.size() and not (str(pilot.steps[pilot.i][0]) == "go" and int(pilot.steps[pilot.i][1]) == 19):
		pilot.i += 1
	pilot._deaths = _sim().deaths
	pilot._phase = 0
	pilot._t = 0.0
	App.current.set("autoplay", true)
	expect(await wait_until(func() -> bool: return _sim().pos.x > 34 * 32, 20.0), "past the bridge")
	await wait_until(func() -> bool: return _sim().cat_distance(0) < _sim().cat_radius(0) * 2.2, 15.0)
	await wait(0.2)
	step("T05: the ring on screen is the cat's reach")
	var on_ring := _ring_on_screen(0)
	expect(on_ring >= 0.6, "the ring is drawn at exactly the distance the cat sees (%.0f%% of samples)" % (on_ring * 100.0))
	await shot("cat")
	expect(await wait_screen("recap", 40.0), "the bedroom is done (T06)")
	await wait(0.5)
	_screen()
	await shot("recap")
	expect(_text("NextRoomButton").contains("Study"), "the study is next")

	step("T02 with larger controls")
	Save.set_setting("big_controls", true)
	await tap_node("NextRoomButton")
	await wait_screen("play")
	await wait_for("StoryModal")
	await tap_node("OkButton")
	await wait(0.4)
	_check_controls("larger controls")
	_screen()
	await shot("study_big_controls")
	Save.set_setting("big_controls", false)
	App.current.call("start_autoplay")
	expect(await wait_screen("recap", 60.0), "the study is done (T06)")
	await wait(0.4)

	step("the kitchen: Duchess")
	await tap_node("NextRoomButton")
	await wait_screen("play")
	await wait_for("StoryModal")
	await tap_node("OkButton")
	await wait(0.4)
	App.current.call("start_autoplay")
	expect(await wait_until(func() -> bool: return str(_sim().cats[0]["mode"]) == "chase", 15.0), "Duchess wakes and gives chase")
	await wait(1.0)
	_screen()
	await shot("chase")
	expect(await wait_screen("recap", 60.0), "the kitchen is done (T06)")
	await wait(0.5)
	expect(find("TheEnd") != null, "the Thimble Crown is won")
	_screen()
	await shot("the_end")

	step("the craft shelf")
	await tap_node("CraftButton")
	await wait_screen("craft")
	await wait(0.4)
	_screen()
	await tap_node("CraftShieldButton")
	await wait(0.3)
	await tap_node("CraftGliderButton")
	await wait(0.3)
	var h := Progress.house(Save.data)
	expect(h.has_tool("shield") and h.has_tool("glider"), "both tools crafted with real taps")
	expect(h.pieces() == 1, "one craft piece left of six")
	await shot("craft")
	await tap_node("BackButton")
	await wait_screen("rooms")
	await wait(0.4)
	_screen()
	await shot("rooms")
	await tap_node("HomeButton")
	await wait_screen("home")
	await wait(0.5)
	_screen()
	expect(_text("PlayButton") == "CONTINUE", "CONTINUE on the way back")
	expect(_text("ProgressLine").contains("Crown"), "the title says the crown is won: '%s'" % _text("ProgressLine"))
	await shot("home_done")
