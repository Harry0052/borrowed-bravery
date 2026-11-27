extends Screen
## A room: the view, the HUD (pause, buttons found, cheese flags), and the
## touch controls - two arrows under the left thumb, jump and push under the
## right, laid out so they never overlap (blueprint T02). Every finger is
## tracked on its own, so walking and jumping at once just works. The room
## runs on a fixed 1/60 s step and stands still while paused or while a story
## card is open. A cheese flag saves the run at once (T04).

var house: House
var sim: RoomSim
## The rules again, under the name the shared soak bot looks for.
var sim_ref: Variant
var view: RoomView
var room_id: String = ""
var autoplay: bool = false

var _clock: SimClock = SimClock.new()
var _pad: Pad
var _hud_buttons: Label
var _hud_flags: Label
var _note: Label
var _note_t: float = 0.0
var _coach: Coach
var _leaving: bool = false
var _touches: Dictionary = {}     # touch index -> button name
var _keys: Dictionary = {}        # "left"/"right" -> held by keyboard
var _pilot: Pilot


## The on-screen buttons: drawn here, laid out by ControlsLayout.
class Pad extends Control:
	var rects: Dictionary = {}
	var held: Dictionary = {}

	func _init() -> void:
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for k in ["left", "right", "jump", "act"]:
			if not rects.has(k):
				continue
			var r: Rect2 = rects[k]
			var on := bool(held.get(k, false))
			var c := r.get_center()
			var rad := r.size.x * 0.5
			draw_circle(c, rad, Draw.alpha(Pal.CREAM, 0.34 if on else 0.2))
			Draw.ring(self, c, rad - 1.5, Draw.alpha(Pal.CREAM, 0.85 if on else 0.6), 3.0)
			var ic := rad * 0.42
			match k:
				"left":
					Draw.triangle(self, c + Vector2(-ic, 0), c + Vector2(ic * 0.7, -ic), c + Vector2(ic * 0.7, ic), Pal.CREAM)
				"right":
					Draw.triangle(self, c + Vector2(ic, 0), c + Vector2(-ic * 0.7, -ic), c + Vector2(-ic * 0.7, ic), Pal.CREAM)
				"jump":
					Draw.triangle(self, c + Vector2(0, -ic), c + Vector2(-ic, ic * 0.6), c + Vector2(ic, ic * 0.6), Pal.LIGHT)
				"act":
					draw_rect(Rect2(c + Vector2(-ic * 0.9, -ic * 0.5), Vector2(ic * 1.0, ic)), Pal.CREAM)
					Draw.triangle(self, c + Vector2(ic * 0.2, -ic * 0.8), c + Vector2(ic * 0.2, ic * 0.8), c + Vector2(ic, 0), Pal.CREAM)


func _enter() -> void:
	house = Progress.house(Save.data)
	room_id = str(screen_args.get("room", house.run_room() if not house.run_room().is_empty() else house.next_room()))
	if room_id.is_empty() or not house.is_open(room_id):
		room_id = str(house.rooms()[0]["id"])
	house.begin(room_id, bool(screen_args.get("fresh", false)))
	Save.flush()
	sim = house.make_sim(room_id)
	sim_ref = sim
	view = RoomView.new()
	view.name = "RoomView"
	view.sim = sim
	view.room_id = room_id
	add_child(view)
	_pad = Pad.new()
	_pad.name = "Pad"
	add_child(_pad)
	var pause := UI.icon_button("pause", 52.0, "secondary")
	pause.name = "PauseButton"
	pause.pressed.connect(func() -> void: App.pause())
	add_child(pause)
	var hud := UI.hbox(8)
	hud.name = "Hud"
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var name_card := UI.card(8.0, Draw.alpha(Pal.NIGHT, 0.75), false)
	name_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nl := UI.label(str(house.room_def(room_id)["name"]), 16, Pal.CREAM, true)
	nl.name = "RoomName"
	name_card.add_child(nl)
	hud.add_child(name_card)
	var count := UI.card(8.0, Draw.alpha(Pal.NIGHT, 0.75), false)
	count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cr := UI.hbox(6)
	count.add_child(cr)
	_hud_buttons = UI.label("", 16, Pal.CREAM, true)
	_hud_buttons.name = "ButtonsLabel"
	cr.add_child(_hud_buttons)
	_hud_flags = UI.label("", 16, Pal.CHEESE, true)
	_hud_flags.name = "FlagsLabel"
	cr.add_child(_hud_flags)
	hud.add_child(count)
	var note := UI.card(10.0, Draw.alpha(Pal.CREAM, 0.94), false)
	note.name = "NoteCard"
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note = UI.label("", 15, Pal.INK, true, HORIZONTAL_ALIGNMENT_CENTER)
	_note.name = "NoteLabel"
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_child(_note)
	note.visible = false
	add_child(note)
	_coach = Coach.new()
	_coach.max_width = 280.0
	_coach.font_size = 16.0
	_coach.bubble_color = Pal.CREAM
	_coach.text_color = Pal.INK
	add_child(_coach)
	App.set_state("TUTORIAL" if not bool(Save.data["tutorial_complete"]) else "PLAYING")
	Audio.play_music("theme")
	_layout()
	view.snap()
	_refresh_hud()
	if not (house.s["told"] as Array).has(room_id + "_intro"):
		_story_intro.call_deferred()
	else:
		say(str(house.room_def(room_id)["tip"]), 4.0)


func _story_intro() -> void:
	var r := house.room_def(room_id)
	var m := KitModal.new(str(r["name"]), true, 520.0)
	m.name = "StoryModal"
	var row := UI.hbox(12)
	row.add_child(Portrait.new(0, 80.0))
	var l := UI.label(str(r["intro"]), 17, Pal.INK, false, HORIZONTAL_ALIGNMENT_LEFT)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	m.add(row)
	var tip := UI.label(str(r["tip"]), 16, Pal.INK_SOFT, true, HORIZONTAL_ALIGNMENT_LEFT)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	m.add(tip)
	m.add_button("Onward!", "primary", "ok", Callable(), "play")
	m.closed.connect(func(_r: String) -> void:
		if not (house.s["told"] as Array).has(room_id + "_intro"):
			(house.s["told"] as Array).append(room_id + "_intro")
			Save.flush())
	App.push_modal(m)


func say(text: String, secs: float = 2.5) -> void:
	_note.text = text
	_note_t = secs
	(find_child("NoteCard", true, false) as Control).visible = not text.is_empty()


func _refresh_hud() -> void:
	var got := 0
	for b in sim.buttons:
		if sim.taken.has(str(b["id"])):
			got += 1
	_hud_buttons.text = "Buttons %d/%d" % [got, sim.buttons.size()]
	_hud_flags.text = "Flags %d/%d" % [sim.checkpoint + 1, sim.checkpoints.size()]


func controls() -> Dictionary:
	return ControlsLayout.rects(App.viewport_size(), App.safe_margins(), bool(Save.setting("big_controls", false)))


func _layout() -> void:
	var rs := controls()
	_pad.rects = rs
	view.bottom_pad = App.viewport_size().y - minf((rs["left"] as Rect2).position.y, (rs["jump"] as Rect2).position.y) + 6.0
	_pad.queue_redraw()
	var pause := find_child("PauseButton", true, false) as Control
	pause.position = (rs["pause"] as Rect2).position
	pause.size = (rs["pause"] as Rect2).size
	var hud := find_child("Hud", true, false) as Control
	hud.position = Vector2((rs["pause"] as Rect2).end.x + 10.0, (rs["pause"] as Rect2).position.y + 4.0)
	var note := find_child("NoteCard", true, false) as Control
	var w := minf(App.viewport_size().x - (rs["right"] as Rect2).end.x - ((App.viewport_size().x - (rs["act"] as Rect2).position.x)) - 40.0, 460.0)
	note.custom_minimum_size.x = maxf(220.0, w)
	note.size.x = note.custom_minimum_size.x
	note.position = Vector2((App.viewport_size().x - note.size.x) * 0.5, (rs["pause"] as Rect2).end.y + 8.0)


# ---- every frame --------------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _leaving:
		return
	view.calm = App.reduced_motion()
	_layout()
	if App.modal_count() > 0 or App.state == "PAUSED":
		return
	var n := _clock.advance(delta)
	for i in n:
		_input_to_sim()
		if autoplay and _pilot != null:
			_pilot.tick()
		sim.step()
		_events()
		if _leaving:
			return
	if _note_t > 0.0:
		_note_t -= delta
		if _note_t <= 0.0:
			say("")
	_update_tutorial()


func _input_to_sim() -> void:
	if autoplay:
		return
	var l := bool(_keys.get("left", false)) or _touches.values().has("left")
	var r := bool(_keys.get("right", false)) or _touches.values().has("right")
	sim.set_move((1.0 if r else 0.0) - (1.0 if l else 0.0))
	_pad.held = {"left": l, "right": r, "jump": _touches.values().has("jump") or bool(_keys.get("jump", false)), "act": _touches.values().has("act")}
	_pad.queue_redraw()


func _events() -> void:
	for e in sim.events:
		var got := house.record(e, room_id)
		match str(e["type"]):
			"jump":
				Audio.play("jump")
			"land":
				if float(e["speed"]) > 500.0:
					Audio.play("land")
			"button":
				Audio.play("button")
				App.haptic(10)
				say("A lost button! It's yours to keep.", 1.8)
				Save.flush()
			"checkpoint":
				Audio.play("flag")
				App.haptic(15)
				say("Cheese flag! You'll come back here if you fall." + (" +1 craft piece." if bool(got.get("piece", false)) else ""), 2.6)
				Save.flush()
			"lever":
				Audio.play("push")
				say("The pencil topples...", 1.2)
			"bridge":
				Audio.play("thud")
				say("A bridge!" if str(house.room_def(room_id)["id"]) != "study" else "", 1.2)
			"drawer":
				Audio.play("slide")
				say("The drawer slides out.", 1.2)
			"push":
				Audio.play("push")
			"push_blocked":
				Audio.play("nope")
				say("It won't budge that way.", 1.2)
			"cat_alert":
				Audio.play("alert")
				App.haptic(20)
				say("The cat has seen you! Out of its ring, or hide!", 1.6)
			"cat_lost":
				say("Phew - it lost interest.", 1.2)
			"cat_wakes":
				Audio.play("alert")
				say("Duchess wakes! Run!", 2.0)
			"shield":
				Audio.play("clang")
				say("The Button Shield turns the paw aside!", 1.8)
			"died":
				Audio.play("caught" if str(e["reason"]) == "cat" else "fall")
				App.haptic(40)
				say({"cat": "Caught! Back to the last cheese flag.", "tacks": "Ouch, tacks! Back to the last cheese flag.", "fell": "Too far to fall! Back to the last cheese flag."}.get(str(e["reason"]), "Back to the last cheese flag."), 2.0)
			"respawn":
				view.snap()
			"exit":
				_finish()
	sim.events.clear()
	_refresh_hud()


func _finish() -> void:
	if _leaving:
		return
	var recap := house.complete(room_id, sim)
	house.events.clear()
	Audio.play("win")
	Save.flush()
	_leaving = true
	App.go("recap", {"room": room_id, "recap": recap})


# ---- touches and keys ------------------------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if _leaving or App.state == "PAUSED" or App.modal_count() > 0:
		if event is InputEventScreenTouch and not (event as InputEventScreenTouch).pressed:
			_release_touch((event as InputEventScreenTouch).index)
		return
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		if e.pressed:
			var k := ControlsLayout.hit(controls(), e.position)
			if k.is_empty():
				return
			_touches[e.index] = k
			if k == "jump":
				sim.press_jump()
			elif k == "act":
				sim.press_act()
			get_viewport().set_input_as_handled()
		else:
			_release_touch(e.index)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if _touches.has(d.index) and str(_touches[d.index]) in ["left", "right"]:
			# sliding the thumb across the arrows switches direction
			var k := ControlsLayout.hit(controls(), d.position)
			if k in ["left", "right"]:
				_touches[d.index] = k
	elif event is InputEventKey:
		var ke := event as InputEventKey
		if ke.echo:
			return
		match ke.keycode:
			KEY_LEFT, KEY_A:
				_keys["left"] = ke.pressed
			KEY_RIGHT, KEY_D:
				_keys["right"] = ke.pressed
			KEY_SPACE, KEY_UP, KEY_W:
				_keys["jump"] = ke.pressed
				if ke.pressed:
					sim.press_jump()
				else:
					sim.release_jump()
			KEY_E, KEY_X:
				if ke.pressed:
					sim.press_act()


func _release_touch(index: int) -> void:
	if not _touches.has(index):
		return
	if str(_touches[index]) == "jump":
		sim.release_jump()
	_touches.erase(index)


# ---- the guide: three touches at most ------------------------------------------------------------------------------
func _update_tutorial() -> void:
	if App.state != "TUTORIAL" or App.modal_count() > 0:
		_coach.hide_hint()
		return
	if sim.checkpoint >= 0:
		_finish_tutorial()
		return
	var rs := controls()
	if sim.pos.x < 7 * sim.T:
		_coach.gap = 30.0
		_coach.show_hint("Hold the arrow to walk", (rs["right"] as Rect2).get_center() + Vector2(0, -(rs["right"] as Rect2).size.y * 0.5), "hold", "above")
	elif sim.pos.y > 10 * sim.T and sim.pos.x < 13 * sim.T:
		_coach.gap = 30.0
		_coach.show_hint("Tap to jump up onto the books", (rs["jump"] as Rect2).get_center() + Vector2(0, -(rs["jump"] as Rect2).size.y * 0.5), "tap", "above")
	else:
		_coach.hide_hint()


func _finish_tutorial() -> void:
	_coach.hide_hint()
	if App.state != "TUTORIAL":
		return
	Save.data["tutorial_complete"] = true
	App.set_state("PLAYING")
	Save.flush()


# ---- the reference route, for the screenshot and soak bots --------------------------------------------------------
func start_autoplay() -> void:
	autoplay = true
	_pilot = Pilot.new(sim, (house.room_def(room_id)["solution"] as Array).duplicate(true))


# ---- leaving -------------------------------------------------------------------------------------------------------
func restart_room() -> void:
	if _leaving:
		return
	_leaving = true
	house.begin(room_id, true)
	Save.flush()
	App.go("play", {"room": room_id, "fresh": true})


func leave_to_rooms() -> void:
	if _leaving:
		return
	_leaving = true
	Save.flush()
	App.go("rooms", {})


func leave_to_home() -> void:
	leave_to_rooms()


func on_back() -> bool:
	return false


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		_touches.clear()
		_keys.clear()
		if Save != null and house != null:
			Save.commit()
