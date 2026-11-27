extends TestCase
## The rules: the blueprint tests (T01 coyote time and jump buffering, T02 the
## buttons never overlapping, T03 a respawn putting every pencil and cube
## back, T04 cheese flags kept for the run, T05 the cat's ring, T06 every room
## finishable) plus the house's progress, crafting, save repair and random
## play.


func _tn() -> Dictionary:
	return GameData.db()["tuning"]


## A tiny test room: a floor, a ledge to walk off, a gap, a cheese flag, a pencil and ruler, a cube, a cat.
func _test_room() -> Dictionary:
	return {"id": "test", "name": "Test", "rows": [
		"....................................",
		"....................................",
		"....................................",
		"....................................",
		"....................................",
		"....................................",
		"....................................",
		"....................................",
		"..............1a........C...........",
		"..........#####.....#####...........",
		"..........#####.....#####...........",
		"..........#####.....#####...........",
		".S..B.....#####^^^^^#####.......E...",
		"####################################"],
		"links": {"1": {"target": "a", "kind": "bridge", "len": 5, "dir": 1}},
		"cats": [{"kind": "patrol", "x0": 27, "x1": 31, "row": 13, "radius": 90, "speed": 50}]}


func _sim(room: Dictionary = {}, opts: Dictionary = {}) -> RoomSim:
	return RoomSim.new(_tn(), room if not room.is_empty() else _test_room(), 32.0, opts)


func _steps(s: RoomSim, secs: float) -> void:
	for i in int(secs * 60.0):
		s.step()


func _walk_to(s: RoomSim, x: float, max_secs: float = 6.0) -> void:
	for i in int(max_secs * 60.0):
		if absf(s.pos.x - x) < 3.0:
			break
		s.set_move(signf(x - s.pos.x))
		s.step()
	s.set_move(0.0)
	_steps(s, 0.2)


# ---- T01 ----------------------------------------------------------------------------------------------------
func test_t01_coyote_time_and_the_jump_buffer() -> void:
	var t := _tn()
	# walk off the end of the ledge and press jump a moment later: still a jump
	for late in [0.0, float(t["coyote"]) * 0.5, float(t["coyote"]) - 1.0 / 60.0]:
		var s := _sim()
		s.pos = Vector2(13 * 32, 9 * 32)
		s.on_ground = true
		s.set_move(-1.0)
		for i in 200:
			s.step()
			if not s.on_ground:
				break
		_steps(s, float(late))
		s.press_jump()
		s.step()
		ok(s.vel.y < 0.0, "a jump %.3f s after walking off the ledge still counts" % float(late))
	var s2 := _sim()
	s2.pos = Vector2(13 * 32, 9 * 32)
	s2.on_ground = true
	s2.set_move(-1.0)
	for i in 200:
		s2.step()
		if not s2.on_ground:
			break
	_steps(s2, float(t["coyote"]) + 0.05)
	s2.press_jump()
	s2.step()
	ok(s2.vel.y > 0.0, "but not long after: then it's a fall")
	# press jump just before landing: the jump happens on landing
	for early in [1.0 / 60.0, float(t["buffer"]) * 0.5, float(t["buffer"]) - 2.0 / 60.0]:
		var s := _sim()
		s.pos = Vector2(3 * 32, 10 * 32)
		s.on_ground = false
		s.vel = Vector2.ZERO
		var land_y := 13.0 * 32.0
		var frames := 0
		while s.pos.y + s.vel.y * float(early) + 2.0 < land_y and frames < 600:
			s.step()
			frames += 1
		s.press_jump()
		var jumped := false
		for i in 30:
			s.step()
			if s.vel.y < 0.0:
				jumped = true
				break
		ok(jumped, "a jump pressed %.3f s before landing is kept and happens on landing" % float(early))
	var s3 := _sim()
	s3.pos = Vector2(3 * 32, 8 * 32)
	s3.on_ground = false
	s3.press_jump()
	_steps(s3, 0.6)
	ok(s3.on_ground and s3.vel.y == 0.0, "a press long before landing is not kept forever")
	# the same jump at any frame rate: same height
	var heights: Array = []
	for dt in [1.0 / 60.0, 1.0 / 30.0, 1.0 / 120.0]:
		var s := _sim()
		s.press_jump()
		var top := s.pos.y
		for i in int(1.2 / float(dt)):
			s.step(float(dt))
			top = minf(top, s.pos.y)
			if s.on_ground and i > 5:
				break
		heights.append(13.0 * 32.0 - top)
	ok(absf(float(heights[0]) - float(heights[1])) < 8.0 and absf(float(heights[0]) - float(heights[2])) < 8.0, "the jump is the same height at 30, 60 and 120 steps a second: %s" % str(heights))
	ok(float(heights[0]) > 96.0 and float(heights[0]) < 115.0, "a full jump clears three tiles (%.0f px)" % float(heights[0]))


# ---- T02 ----------------------------------------------------------------------------------------------------
func test_t02_the_on_screen_buttons_never_overlap() -> void:
	var sizes := [Vector2(844, 390), Vector2(640, 360), Vector2(932, 430), Vector2(1024, 768), Vector2(568, 320), Vector2(1280, 600)]
	var safes := [{}, {"left": 47.0, "right": 47.0, "bottom": 21.0}, {"left": 59.0, "right": 0.0, "bottom": 0.0}]
	for v in sizes:
		for sf in safes:
			for big in [false, true]:
				var rs := ControlsLayout.rects(v, sf, big)
				var keys := rs.keys()
				var tag := "%dx%d %s%s" % [int(v.x), int(v.y), str(sf), " big" if big else ""]
				for i in keys.size():
					var a: Rect2 = rs[keys[i]]
					ge(a.size.x, 52.0, "%s: %s is at least 52 px" % [tag, keys[i]])
					ok(Rect2(Vector2.ZERO, v).encloses(a), "%s: %s is on screen" % [tag, keys[i]])
					ok(a.position.x >= float(sf.get("left", 0.0)) and a.end.x <= v.x - float(sf.get("right", 0.0)) and a.end.y <= v.y - float(sf.get("bottom", 0.0)), "%s: %s is inside the safe area" % [tag, keys[i]])
					for j in range(i + 1, keys.size()):
						var b: Rect2 = rs[keys[j]]
						no(a.grow(6.0).intersects(b), "%s: %s and %s never overlap (with room to spare)" % [tag, keys[i], keys[j]])
				# a touch is never claimed by two buttons, and lands on the button under it
				for k in ["left", "right", "jump", "act"]:
					eq(ControlsLayout.hit(rs, (rs[k] as Rect2).get_center()), k, "%s: a touch on %s is %s" % [tag, k, k])
				eq(ControlsLayout.hit(rs, v * 0.5), "", "%s: a touch in the middle of the screen is no button" % tag)


# ---- T03 ----------------------------------------------------------------------------------------------------
func test_t03_a_respawn_puts_every_pencil_and_cube_back() -> void:
	var s := _sim()
	var fresh := s.resettable()
	# push the cube, knock the pencil, then fall onto the tacks
	_walk_to(s, 3 * 32 + 16)
	s.facing = 1
	s.press_act()
	s.step()
	ne(s.boxes, fresh["boxes"], "the cube moved")
	s.pos = Vector2(14 * 32 + 16, 9 * 32)
	s.on_ground = true
	s.press_act()
	_steps(s, 1.0)
	ok(bool(s.lever_on.get("1", false)), "the pencil toppled")
	eq(float(s.tilt.get("a", 0.0)), 1.0, "the ruler is down: a bridge")
	_steps(s, 2.0)
	s.die("tacks")
	for i in 200:
		s.step()
		if s.alive:
			break
	ok(s.alive, "back on his feet")
	eq(s.resettable(), fresh, "the moment he is back, every pencil, ruler, cube and cat is exactly as it started (T03)")
	eq(s.pos, s.start, "at the start (no cheese flag yet)")


# ---- T04 ----------------------------------------------------------------------------------------------------
func test_t04_cheese_flags_are_kept_for_the_run() -> void:
	var s := _sim()
	s.pos = Vector2(24 * 32 + 16, 9 * 32)
	s.on_ground = true
	s.step()
	eq(s.checkpoint, 0, "the cheese flag is touched")
	var ev := s.events.filter(func(e: Dictionary) -> bool: return str(e["type"]) == "checkpoint")
	eq(ev.size(), 1, "and says so once")
	s.die("cat")
	_steps(s, float(_tn()["death_secs"]) + 0.1)
	eq(s.pos, s.checkpoints[0]["pos"], "after a fall he is back at the cheese flag (T04)")
	# going back past it doesn't lose it
	s.pos = Vector2(2 * 32 + 16, 13 * 32)
	s.step()
	s.die("tacks")
	_steps(s, float(_tn()["death_secs"]) + 0.1)
	eq(s.pos, s.checkpoints[0]["pos"], "the flag is kept even after wandering back")
	# the run is saved with the house, and a new simulation starts at the flag
	var h := House.new(GameData.db(), {})
	h.begin("bedroom")
	h.record({"type": "checkpoint", "index": 1, "id": "bedroom_c31"}, "bedroom")
	var back: Variant = JSON.parse_string(JSON.stringify(h.s))
	var h2 := House.new(GameData.db(), back)
	eq(h2.run_checkpoint(), 1, "the run's cheese flag is saved")
	var sim := h2.make_sim("bedroom")
	eq(sim.pos, sim.checkpoints[1]["pos"], "after a restart the room picks up at that flag")
	h2.record({"type": "checkpoint", "index": 0, "id": "bedroom_c16"}, "bedroom")
	eq(h2.run_checkpoint(), 1, "touching an earlier flag never moves the run backwards")


# ---- T05 ----------------------------------------------------------------------------------------------------
func test_t05_the_cat_sees_exactly_as_far_as_its_ring() -> void:
	var t := _tn()
	var r := 90.0
	for d in [r - 20.0, r - 2.0, r + 2.0, r + 20.0]:
		var s := _sim()
		s.cats[0]["x"] = 29 * 32 + 16
		s.cats[0]["mode"] = "patrol"
		s.cats[0]["def"]["speed"] = 0.0
		s.pos = Vector2(29 * 32 + 16 - float(d), 13 * 32)
		s.pos.y = 13 * 32
		# put him level with the cat's middle, at that distance
		s.pos.x = float(s.cats[0]["x"]) - sqrt(maxf(0.0, float(d) * float(d)))
		s.step()
		var dist := s.cat_distance(0)
		eq(str(s.cats[0]["mode"]) == "alert", dist < r, "at %.0f px (ring %.0f) the cat %s" % [dist, r, "sees him" if dist < r else "doesn't"])
	# the alert always winds up first: there is time to step out of the ring
	var s2 := _sim()
	s2.cats[0]["def"]["speed"] = 0.0
	s2.cats[0]["x"] = 29 * 32 + 16
	s2.pos = Vector2(float(s2.cats[0]["x"]) - 60.0, 13 * 32)
	s2.step()
	eq(str(s2.cats[0]["mode"]), "alert", "spotted")
	ge(float(t["cat_windup"]), 0.6, "the wind-up is long enough to react")
	s2.set_move(-1.0)
	_steps(s2, float(t["cat_windup"]) + 0.1)
	ok(s2.alive, "walking out of the ring in time escapes")
	eq(str(s2.cats[0]["mode"]), "cool", "and the cat loses interest")
	# staying in the ring is caught; hiding is not
	var s3 := _sim()
	s3.cats[0]["def"]["speed"] = 0.0
	s3.cats[0]["x"] = 29 * 32 + 16
	s3.pos = Vector2(float(s3.cats[0]["x"]) - 50.0, 13 * 32)
	_steps(s3, float(t["cat_windup"]) + 0.2)
	no(s3.alive, "staying in the ring is caught")
	var hide_room := _test_room().duplicate(true)
	hide_room["rows"][12] = str(hide_room["rows"][12]).substr(0, 27) + "H" + str(hide_room["rows"][12]).substr(28)
	var s4 := _sim(hide_room)
	s4.cats[0]["def"]["speed"] = 0.0
	s4.cats[0]["x"] = 29 * 32 + 16
	s4.pos = Vector2(27 * 32 + 16, 13 * 32)
	_steps(s4, 3.0)
	ok(s4.alive and s4.hidden, "hidden in a teacup inside the ring, he is safe")
	# the Button Shield turns one paw aside
	var s5 := _sim({}, {"shield": true})
	s5.cats[0]["def"]["speed"] = 0.0
	s5.cats[0]["x"] = 29 * 32 + 16
	s5.pos = Vector2(float(s5.cats[0]["x"]) - 50.0, 13 * 32)
	_steps(s5, float(t["cat_windup"]) + 0.2)
	ok(s5.alive, "with the Button Shield, the first pounce is turned aside")
	no(s5.shield_ready, "and the shield is spent until the next cheese flag")


# ---- T06 ----------------------------------------------------------------------------------------------------
func test_t06_every_room_can_be_finished() -> void:
	for room in GameData.rooms():
		var s := RoomSim.new(_tn(), room, GameData.tile())
		var r := Pilot.run(s, room["solution"])
		ok(bool(r["ok"]), "%s: the reference route reaches the exit (%s)" % [str(room["id"]), str(r["failed"])])
		eq(int(r["buttons"]), s.buttons.size(), "%s: collecting every button on the way" % str(room["id"]))
		eq(int(r["checkpoints"]), s.checkpoints.size(), "%s: and every cheese flag" % str(room["id"]))
		eq(int(r["deaths"]), 0, "%s: without a fall" % str(room["id"]))
		var tools := Pilot.run(RoomSim.new(_tn(), room, GameData.tile(), {"shield": true, "glider": true}), room["solution"])
		ok(bool(tools["ok"]), "%s: and with both tools" % str(room["id"]))
		# the room's puzzle is needed: without pushing anything, the same route fails
		var no_act: Array = []
		for st in room["solution"]:
			if str(st[0]) != "act":
				no_act.append(st)
		no(bool(Pilot.run(RoomSim.new(_tn(), room, GameData.tile()), no_act, 60.0)["ok"]), "%s: without solving the puzzle there is no way through" % str(room["id"]))
		# every room has a start, an exit, cheese flags and three buttons
		ok(s.exit_rect.size.x > 0.0, "%s: an exit" % str(room["id"]))
		eq(s.buttons.size(), 3, "%s: three lost buttons" % str(room["id"]))
		ge(s.checkpoints.size(), 2, "%s: cheese flags" % str(room["id"]))


# ---- the house --------------------------------------------------------------------------------------------------
func test_the_house_progresses_and_crafts() -> void:
	var h := House.new(GameData.db(), {})
	eq(h.next_room(), "bedroom", "the bedroom first")
	no(h.is_open("study"), "the study waits")
	no(bool(h.begin("kitchen")["ok"]), "a locked room can't be started")
	for room in GameData.rooms():
		var id := str(room["id"])
		ok(bool(h.begin(id)["ok"]), "%s opens" % id)
		var s := h.make_sim(id)
		var p := Pilot.new(s, (room["solution"] as Array).duplicate(true))
		while not s.finished and p.failed.is_empty():
			p.tick()
			s.step()
			for e in s.events:
				h.record(e, id)
			s.events.clear()
		var rc := h.complete(id, s)
		ok(bool(rc["first"]), "%s done for the first time" % id)
		eq(int(rc["buttons"]), 3, "%s: three buttons kept" % id)
		eq(h.run_room(), "", "%s: the run is over" % id)
	ok(h.finished(), "every room done")
	eq(h.pieces(), 6, "six craft pieces: one per cheese flag")
	var again := h.complete("bedroom", h.make_sim("bedroom"))
	no(bool(again["first"]), "finishing a room again is not a first")
	h.record({"type": "checkpoint", "index": 0, "id": "bedroom_c16"}, "bedroom")
	eq(h.pieces(), 6, "a cheese flag gives its piece once, ever")
	ok(bool(h.craft("shield")["ok"]), "the Button Shield is crafted")
	eq(h.pieces(), 4, "for two pieces")
	no(bool(h.craft("shield")["ok"]), "only once")
	ok(bool(h.craft("glider")["ok"]), "the Spool Glider too")
	eq(h.pieces(), 1, "one piece left")
	ok(h.make_sim("bedroom").shield and h.make_sim("bedroom").glider, "and Sir Crumb carries both into every room")
	var poor := House.new(GameData.db(), {})
	no(bool(poor.craft("glider")["ok"]), "nothing is crafted without pieces")


func test_the_glider_falls_gently() -> void:
	var a := _sim()
	var b := _sim({}, {"glider": true})
	for s in [a, b]:
		(s as RoomSim).pos = Vector2(3 * 32, 4 * 32)
		(s as RoomSim).on_ground = false
		(s as RoomSim).jump_held = true
		_steps(s, 0.5)
	gt(a.vel.y, 300.0, "without the glider he drops fast")
	le(b.vel.y, float(_tn()["glide_fall"]) + 0.1, "with it, holding jump, he floats down")


# ---- repair and random play ----------------------------------------------------------------------------------------
func test_a_damaged_save_is_repaired() -> void:
	var bad := {"done": ["study", "bedroom", "x"], "flags": ["bedroom_c16", "bedroom_c16", "nope", 4], "buttons": ["bedroom_b10_11", "zz"],
		"tools": ["shield", "glider", "laser"], "spent": -5, "best": {"bedroom": {"time": -3}, "study": {"time": 20.0}},
		"run": {"room": "kitchen", "checkpoint": 9}, "told": ["bedroom_intro", 3], "junk": 1}
	var h := House.new(GameData.db(), bad)
	eq(h.s["done"], ["bedroom", "study"], "rooms done: known ones, in the house's order")
	eq(h.s["flags"], ["bedroom_c16"], "flags: known, once")
	eq(h.s["buttons"], ["bedroom_b10_11"], "buttons: known")
	eq(h.s["tools"], [], "tools that cost more than the pieces reached are taken back")
	eq(int(h.s["spent"]), 0, "spent matches the tools")
	eq(h.s["best"], {"study": {"time": 20.0, "deaths": 0}}, "nonsense times dropped, good ones kept")
	eq(h.s["run"], {"room": "kitchen", "checkpoint": 1}, "a run in an open room is kept, its cheese flag clamped")
	var locked := House.new(GameData.db(), {"run": {"room": "kitchen", "checkpoint": 0}})
	eq(locked.s["run"], {}, "a run in a locked room is dropped")
	var gap := House.new(GameData.db(), {"done": ["study"]})
	eq(gap.s["done"], [], "a room can't be done before the one that opens it")
	no(h.s.has("junk"), "unknown keys dropped")
	var h2 := House.new(GameData.db(), {"done": ["bedroom"], "run": {"room": "study", "checkpoint": 9}})
	eq(int(h2.run_checkpoint()), 1, "a run's cheese flag is clamped to the room's")
	var copy: Dictionary = h.s.duplicate(true)
	h.repair()
	eq(h.s, copy, "repair is stable")


func test_random_input_never_breaks_a_room() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1818
	for room in GameData.rooms():
		for run in 4:
			var s := RoomSim.new(_tn(), room, GameData.tile(), {"shield": run % 2 == 1, "glider": run >= 2})
			var falls := 0
			for k in 60 * 90:
				if k % 12 == 0:
					s.set_move(float(rng.randi_range(-1, 1)))
					var r := rng.randi() % 10
					if r < 3:
						s.press_jump()
					elif r < 5:
						s.release_jump()
					elif r == 5:
						s.press_act()
				s.step()
				if not (is_finite(s.pos.x) and is_finite(s.pos.y)):
					fail("%s run %d: a non-finite position" % [str(room["id"]), run])
					break
				if s.alive and s._overlaps_solid(Rect2(s.pos.x - s.hw() + 2.0, s.pos.y - s.ht() + 2.0, s.hw() * 2.0 - 4.0, s.ht() - 4.0)):
					fail("%s run %d: stuck inside a wall at %s" % [str(room["id"]), run, str(s.pos)])
					break
				if s.finished:
					break
			ok(s.deaths >= 0 and s.time > 0.0, "%s run %d: %d s of random input, %d falls, no breakage" % [str(room["id"]), run, int(s.time), s.deaths])
