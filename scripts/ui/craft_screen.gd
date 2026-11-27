extends Screen
## The craft shelf: craft pieces (one from every cheese flag ever reached)
## become tiny equipment - the Button Shield and the Spool Glider - and
## Tilly's portraits and the story so far are kept here.

var house: House
var _list: VBoxContainer


func _enter() -> void:
	App.set_state("HOME")
	house = Progress.house(Save.data)
	var bg := ColorRect.new()
	bg.color = Pal.NIGHT
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var safe := UI.safe_area(12.0, 1000.0)
	add_child(safe)
	var col := UI.vbox(8)
	safe.add_child(col)
	var head := UI.hbox(10)
	col.add_child(head)
	var back := UI.icon_button("back", 52.0, "secondary")
	back.name = "BackButton"
	back.sound = "back"
	back.pressed.connect(func() -> void: App.go("rooms", {}))
	head.add_child(back)
	var title := UI.fit(UI.title("The Craft Shelf", 28, Pal.LIGHT))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_list = UI.vbox(10)
	_list.name = "Items"
	col.add_child(UI.scroll(_list))
	_build()


func _build() -> void:
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	var pieces := UI.label("Craft pieces: %d. Every cheese flag you reach gives one, once." % house.pieces(), 16, Pal.CREAM, true, HORIZONTAL_ALIGNMENT_LEFT)
	pieces.name = "PiecesLabel"
	pieces.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_list.add_child(pieces)
	var tools := UI.hbox(10)
	_list.add_child(tools)
	for t in house.tools():
		var id := str(t["id"])
		var card := UI.card(12.0, Pal.CREAM, false)
		card.name = "Tool%s" % id.to_pascal_case()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c := UI.vbox(6)
		card.add_child(c)
		c.add_child(UI.label(str(t["name"]), 19, Pal.INK, true, HORIZONTAL_ALIGNMENT_LEFT))
		var tx := UI.label(str(t["text"]), 15, Pal.INK_SOFT, false, HORIZONTAL_ALIGNMENT_LEFT)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		c.add_child(tx)
		if house.has_tool(id):
			c.add_child(UI.label("Crafted - Sir Crumb carries it everywhere.", 15, Color("3E6A3E"), true, HORIZONTAL_ALIGNMENT_LEFT))
		else:
			var b := UI.button("Craft - %d pieces" % int(t["cost"]), "primary", "plus")
			b.name = "Craft%sButton" % id.to_pascal_case()
			b.pressed.connect(func() -> void: craft(id))
			c.add_child(b)
		tools.add_child(card)
	_list.add_child(UI.label("TILLY AND THE STORY SO FAR", 14, Pal.LIGHT, true, HORIZONTAL_ALIGNMENT_LEFT))
	for i in house.rooms().size():
		var r: Dictionary = house.rooms()[i]
		var done := house.is_done(str(r["id"]))
		var card := UI.card(10.0, Pal.CREAM if done else Pal.NIGHT_SOFT, false)
		card.name = "Scene%d" % (i + 1)
		var row := UI.hbox(10)
		card.add_child(row)
		row.add_child(Portrait.new(i, 72.0, not done))
		var tx := UI.label(str(r["outro"]) if done else "Finish %s to see this scene." % str(r["name"]).to_lower(), 15, Pal.INK if done else Pal.CREAM_DEEP, false, HORIZONTAL_ALIGNMENT_LEFT)
		tx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(tx)
		_list.add_child(card)


func craft(id: String) -> void:
	var r := house.craft(id)
	house.events.clear()
	if not bool(r["ok"]):
		App.toast(str(r["text"]))
		Audio.play("nope")
		return
	Audio.play("craft")
	App.haptic(20)
	Save.flush()
	_build()


func on_back() -> bool:
	App.go("rooms", {})
	return true
