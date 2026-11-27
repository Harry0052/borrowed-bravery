extends Screen
## The title: Sir Crumb on a book under a giant lamp, the title, one big PLAY
## / CONTINUE button, a progress badge and settings.

var _t: float = 0.0
var _scene: Control


func _enter() -> void:
	App.set_state("HOME")
	Audio.play_music("theme")
	var h := Progress.house(Save.data)
	_scene = TitleScene.new()
	add_child(_scene)
	var safe := UI.safe_area(16.0, 900.0)
	add_child(safe)
	var row := UI.hbox(20)
	safe.add_child(row)
	var left := UI.vbox(8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var badge := UI.badge("%d of %d rooms" % [(h.s["done"] as Array).size(), h.rooms().size()], Pal.CREAM, Pal.INK, 15)
	badge.name = "ProgressBadge"
	badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(badge)
	left.add_child(UI.spacer(true))
	var col := UI.vbox(10)
	col.custom_minimum_size.x = 330
	row.add_child(col)
	var top := UI.hbox(8)
	top.add_child(UI.spacer(true))
	var settings := UI.icon_button("gear", 52.0, "secondary")
	settings.name = "SettingsButton"
	settings.pressed.connect(func() -> void: Panels.open_settings())
	top.add_child(settings)
	col.add_child(top)
	var logo := UI.vbox(0)
	logo.name = "Logo"
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(logo)
	logo.add_child(UI.snug(UI.fit(UI.title("BORROWED", 42.0 / UI.text_scale, Pal.CREAM)), 0.8))
	logo.add_child(UI.snug(UI.fit(UI.title("BRAVERY", 42.0 / UI.text_scale, Pal.LIGHT)), 0.8))
	var tag := UI.label("A mouse knight in a giant house.", 16, Pal.CREAM, true)
	tag.name = "Tagline"
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(tag)
	col.add_child(UI.spacer(true))
	var line := UI.label(_progress_line(h), 15, Pal.CREAM, true)
	line.name = "ProgressLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(line)
	var play := UI.button("CONTINUE" if Progress.has_played(Save.data) else "PLAY", "primary", "play")
	play.name = "PlayButton"
	play.custom_minimum_size.y = 64
	play.pressed.connect(func() -> void:
		if Progress.has_played(Save.data):
			App.go("rooms", {})
		else:
			App.go("play", {"room": str(h.rooms()[0]["id"])}))
	col.add_child(play)
	Fx.rise_in(play, 0.05)


func _progress_line(h: House) -> String:
	if not Progress.has_played(Save.data):
		return "Somewhere in this house is the Thimble Crown."
	if h.finished():
		return "The Thimble Crown is won. Every room can be played again."
	if not h.run_room().is_empty():
		return "Carry on in %s." % str(h.room_def(h.run_room())["name"]).to_lower()
	return "Next: %s." % str(h.room_def(h.next_room())["name"]).to_lower()


func on_back() -> bool:
	return false


## The title scene: a giant lamp, a book, and Sir Crumb standing on it.
class TitleScene extends Control:
	var _t: float = 0.0

	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(d: float) -> void:
		_t += d
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		Draw.v_gradient(self, Rect2(Vector2.ZERO, size), [Color("2A2232"), Pal.NIGHT_SOFT])
		Draw.glow(self, Vector2(w * 0.22, h * 0.2), h * 0.9, Draw.alpha(Pal.LIGHT, 0.22), 24)
		# a giant lamp
		draw_rect(Rect2(w * 0.2, h * 0.12, 10, h * 0.6), Color("8A7A5A"))
		draw_colored_polygon(PackedVector2Array([Vector2(w * 0.1, h * 0.14), Vector2(w * 0.32, h * 0.14), Vector2(w * 0.28, -10), Vector2(w * 0.14, -10)]), Color("E9C98E"))
		# the desk and a book
		draw_rect(Rect2(0, h * 0.72, w, h * 0.28), Pal.WOOD_DEEP)
		draw_rect(Rect2(0, h * 0.72, w, 6), Pal.WOOD_PALE)
		Draw.rounded_rect(self, Rect2(w * 0.08, h * 0.62, w * 0.3, h * 0.1), Color("7A3E3E"), 4.0)
		draw_rect(Rect2(w * 0.08, h * 0.62, w * 0.3, 5), Color("F3E2B8"))
		MouseArt.draw(self, Vector2(w * 0.24, h * 0.62), 1, true, false, _t, App.reduced_motion(), 1.0)
		# a tall pencil, a sugar cube, a cheese flag: the knight's world
		draw_rect(Rect2(w * 0.42, h * 0.3, 14, h * 0.42), Pal.CHEESE)
		Draw.rounded_rect(self, Rect2(w * 0.45, h * 0.64, 34, 34), Color("F6F3EE"), 3.0)
