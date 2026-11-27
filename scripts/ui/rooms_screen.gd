extends Screen
## The house: the three rooms side by side - each locked until the one before
## is finished, with its buttons found and best time - and the way to the
## craft shelf.

var house: House


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	house = Progress.house(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.NIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 1000.0)
	add_child(safe)
	var col := UI.vbox(10)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("home", 52.0, "secondary")
	back.name = "HomeButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("home", {}))
	head.add_child(back)
	var title := UI.fit(UI.title("The House", 30, Pal.LIGHT))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var craft := UI.button("Craft shelf (%d)" % house.pieces(), "secondary", "shirt")
	craft.name = "CraftButton"
	craft.pressed.connect(func() -> void: App.go("craft", {}))
	head.add_child(craft)
	var row := UI.hbox(10)
	row.name = "Rooms"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	for i in house.rooms().size():
		row.add_child(_card(i))


func _card(i: int) -> PanelContainer:
	var r: Dictionary = house.rooms()[i]
	var id := str(r["id"])
	var open := house.is_open(id)
	var card := UI.card(12.0, Pal.CREAM if open else Pal.NIGHT_SOFT, false)
	card.name = "Room%d" % (i + 1)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var c := UI.vbox(6)
	card.add_child(c)
	var name := UI.label(str(r["name"]), 20, Pal.INK if open else Pal.CREAM, true, HORIZONTAL_ALIGNMENT_LEFT)
	name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(name)
	var status := ""
	if not open:
		status = "Locked - finish %s first." % str(house.rooms()[i - 1]["name"]).to_lower()
	elif house.is_done(id):
		var best: Dictionary = house.s["best"].get(id, {})
		status = "Done. Best: %.1f s" % float(best.get("time", 0.0))
	elif house.run_room() == id:
		status = "In progress" + (" - at a cheese flag." if house.run_checkpoint() >= 0 else ".")
	else:
		status = "A new room."
	var st := UI.label(status, 15, Pal.INK_SOFT if open else Pal.CREAM_DEEP, false, HORIZONTAL_ALIGNMENT_LEFT)
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.add_child(st)
	if open:
		var n := 0
		for line in r["rows"]:
			n += str(line).count("o")
		c.add_child(UI.label("Buttons %d of %d" % [house.buttons_in(id), n], 15, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT))
	c.add_child(UI.spacer(true))
	var b := UI.button("Play" if open and house.run_room() != id else ("Continue" if open else "Locked"), "primary" if open else "secondary", "play" if open else "lock")
	b.name = "Room%dButton" % (i + 1)
	b.disabled = not open
	b.pressed.connect(func() -> void: App.go("play", {"room": id}))
	c.add_child(b)
	return card


func on_back() -> bool:
	App.go("home", {})
	return true
