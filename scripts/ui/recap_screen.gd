extends Screen
## A room finished: how it went (time, falls, buttons, cheese flags), the
## story scene that follows with Tilly's new portrait, and the way on.

func _enter() -> void:
	App.set_state("RESULTS")
	var house := Progress.house(Save.data)
	var id := str(screen_args.get("room", ""))
	var r := house.room_def(id)
	if r.is_empty():
		App.go.call_deferred("rooms", {})
		return
	var recap: Dictionary = screen_args.get("recap", {})
	var i := house.index_of(id)
	var bg := ColorRect.new()
	bg.color = Pal.NIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 1000.0)
	add_child(safe)
	var row := UI.hbox(14)
	safe.add_child(row)
	var left := UI.vbox(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var title := UI.fit(UI.title("%s - done!" % str(r["name"]), 28, Pal.LIGHT))
	title.name = "RecapTitle"
	left.add_child(title)
	var stats := UI.label("Time %.1f s   ·   Falls %d   ·   Buttons %d of %d%s" % [float(recap.get("time", 0.0)), int(recap.get("deaths", 0)), int(recap.get("buttons", 0)), int(recap.get("of", 0)), "   ·   New best!" if bool(recap.get("best", false)) and not bool(recap.get("first", false)) else ""], 16, Pal.CREAM, true, HORIZONTAL_ALIGNMENT_LEFT)
	stats.name = "Stats"
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(stats)
	var story := UI.card(12.0, Pal.CREAM, false)
	story.name = "StoryCard"
	var sr := UI.hbox(12)
	story.add_child(sr)
	sr.add_child(Portrait.new(i, 88.0))
	var sl := UI.label(str(r["outro"]), 16, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sr.add_child(sl)
	left.add_child(story)
	var comp := UI.label(("New: %s" % str(r["companion"])) if bool(recap.get("first", false)) else str(r["companion"]), 14, Pal.CREAM_DEEP, true, HORIZONTAL_ALIGNMENT_LEFT)
	comp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	left.add_child(comp)
	var right := UI.vbox(10)
	right.custom_minimum_size.x = 260
	row.add_child(right)
	right.add_child(UI.spacer(true))
	var nxt := house.next_room()
	if not nxt.is_empty():
		var b := UI.button("Next: %s" % str(house.room_def(nxt)["name"]), "primary", "play")
		b.name = "NextRoomButton"
		b.pressed.connect(func() -> void: App.go("play", {"room": nxt}))
		right.add_child(b)
	else:
		var end := UI.label("The Thimble Crown is won!", 18, Pal.LIGHT, true)
		end.name = "TheEnd"
		end.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		right.add_child(end)
	var craft := UI.button("Craft shelf (%d)" % house.pieces(), "secondary", "shirt")
	craft.name = "CraftButton"
	craft.pressed.connect(func() -> void: App.go("craft", {}))
	right.add_child(craft)
	var rooms := UI.button("The house", "secondary", "home")
	rooms.name = "RoomsButton"
	rooms.pressed.connect(func() -> void: App.go("rooms", {}))
	right.add_child(rooms)
	if not (house.s["told"] as Array).has(id + "_outro"):
		(house.s["told"] as Array).append(id + "_outro")
		Save.flush()


func on_back() -> bool:
	App.go("rooms", {})
	return true
