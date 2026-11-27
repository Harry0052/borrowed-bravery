class_name RoomView
extends Control
## Draws a room from its simulation: the wall behind (moving slower than the
## room, for depth), the furniture and floor, pencils, rulers, drawers, sugar
## cubes, hiding places, tacks, buttons, cheese flags and the mouse hole, the
## cats with the ring that shows exactly how far they see (blueprint T05 - the
## same number the rules use), and Sir Crumb. A camera follows him with a
## little room to see ahead.

var sim: RoomSim
var room_id: String = ""
var calm: bool = false
var zoom: float = 1.1
var cam: Vector2 = Vector2.ZERO
## Screen pixels at the bottom kept for the thumb buttons: the floor is shown above them, never under.
var bottom_pad: float = 0.0
var _t: float = 0.0
var _look: float = 0.0


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	if sim != null:
		_follow(delta)
	queue_redraw()


func world_size() -> Vector2:
	return Vector2(sim.cols * sim.T, sim.nrows * sim.T)


func _follow(delta: float) -> void:
	var vs := size
	# about eight rows of the room fill the screen above the thumb buttons: Sir Crumb stays a good size
	zoom = clampf((vs.y - bottom_pad) / 190.0, 1.0, 2.2)
	var view := vs / zoom
	var pad := bottom_pad / zoom
	_look = lerpf(_look, float(sim.facing) * 60.0, clampf(delta * 2.0, 0.0, 1.0))
	var want := Vector2(sim.pos.x - view.x * 0.42 + _look, sim.pos.y - (view.y - pad) * 0.6)
	want.x = clampf(want.x, 0.0, maxf(0.0, world_size().x - view.x))
	want.y = clampf(want.y, 0.0, maxf(0.0, world_size().y + pad - view.y))
	cam = want if calm else cam.lerp(want, clampf(delta * 8.0, 0.0, 1.0))


## Snaps the camera onto Sir Crumb (after a respawn, or on arrival).
func snap() -> void:
	if sim == null:
		return
	calm = true
	_follow(0.0)
	calm = App.reduced_motion()


func to_screen(p: Vector2) -> Vector2:
	return (p - cam) * zoom


# ---- drawing ------------------------------------------------------------------------------------------------
func _draw() -> void:
	if sim == null:
		return
	_backdrop()
	draw_set_transform(-cam * zoom, 0.0, Vector2(zoom, zoom))
	for i in sim.cats.size():
		if str(sim.cats[i]["def"]["kind"]) == "chase":
			_giant_cat(i)
	_exit()
	_cells()
	_ledges()
	for key in sim.rulers:
		_ruler(str(key))
	for l in sim.levers:
		_pencil(l)
	for bc in sim.boxes:
		_cube(bc)
	for h in sim.hides:
		_hide(h)
	for i in sim.checkpoints.size():
		_flag(i)
	for bt in sim.buttons:
		if not sim.taken.has(str(bt["id"])):
			_button(bt["rect"])
	for i in sim.cats.size():
		if str(sim.cats[i]["def"]["kind"]) != "chase":
			_cat(i)
	_mouse()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in sim.cats.size():
		if str(sim.cats[i]["def"]["kind"]) == "chase":
			_chase_band(i)


func _backdrop() -> void:
	var wall: Color = {"bedroom": Color("4E5A72"), "study": Color("5A4A3E"), "kitchen": Color("5C6E66")}.get(room_id, Pal.NIGHT_SOFT)
	draw_rect(Rect2(Vector2.ZERO, size), wall)
	# the wall moves at half speed: depth
	var px := -cam.x * zoom * 0.5
	var stripe := Draw.lighten(wall, 0.05)
	var x := fmod(px, 48.0) - 48.0
	while x < size.x:
		draw_rect(Rect2(x, 0, 22, size.y), stripe)
		x += 48.0
	match room_id:
		"bedroom":
			# a tall window with the moon, and a wardrobe
			for k in 3:
				var wx := px + 260.0 + k * 900.0
				Draw.rounded_rect(self, Rect2(wx, 30, 200, 230), Color("1E2540"), 8.0)
				draw_circle(Vector2(wx + 140, 90), 26.0, Color("F3EBC8"))
				draw_rect(Rect2(wx + 96, 30, 8, 230), Pal.WOOD_PALE)
				draw_rect(Rect2(wx, 140, 200, 8), Pal.WOOD_PALE)
				Draw.rounded_rect(self, Rect2(wx + 420, 20, 220, size.y), Draw.darken(wall, 0.18), 10.0)
		"study":
			for k in 4:
				var sx := px + 120.0 + k * 620.0
				Draw.rounded_rect(self, Rect2(sx, 20, 260, size.y), Draw.darken(wall, 0.2), 6.0)
				for row in 4:
					for b in 12:
						draw_rect(Rect2(sx + 12 + b * 20, 34 + row * 70, 16, 54), [Color("7A3E3E"), Color("3E5A7A"), Color("8A7A3E"), Color("3E6A4E")][(b + row + k) % 4].darkened(0.25))
			Draw.glow(self, Vector2(px + 700, 80), 140.0, Draw.alpha(Pal.LIGHT, 0.18), 18)
		"kitchen":
			var y := 0.0
			while y < size.y:
				var xx := fmod(px, 40.0) - 40.0
				while xx < size.x:
					draw_rect(Rect2(xx + 1, y + 1, 38, 38), Draw.lighten(wall, 0.04))
					xx += 40.0
				y += 40.0
			for k in 3:
				var fx := px + 200.0 + k * 1100.0
				Draw.rounded_rect(self, Rect2(fx, 10, 180, size.y), Color("D8DCDA").darkened(0.35), 14.0)
				Draw.rounded_rect(self, Rect2(fx + 400, 120, 260, size.y), Color("2E2E30"), 10.0)
				for b in 4:
					Draw.ring(self, Vector2(fx + 450 + b * 55, 150), 18.0, Color("5A5A5E"), 4.0)
	Draw.glow(self, Vector2(size.x * 0.5, -40), size.x * 0.7, Draw.alpha(Pal.LIGHT, 0.12), 20)


func _cells() -> void:
	var T := sim.T
	var base: Color = {"bedroom": Color("A0705A"), "study": Color("7A5238"), "kitchen": Color("B8A58E")}.get(room_id, Pal.WOOD)
	for r in sim.nrows:
		for c in sim.cols:
			if sim.cell(c, r) != "#":
				continue
			var rr := Rect2(c * T, r * T, T, T)
			if r == sim.nrows - 1:
				# the floor carries on down under the thumb buttons
				draw_rect(Rect2(rr.position, Vector2(T, T + bottom_pad / zoom + 4.0)), Pal.WOOD_DEEP)
				draw_line(rr.position, rr.position + Vector2(T, 0), Pal.WOOD_PALE, 3.0)
				if c % 3 == 0:
					draw_line(rr.position + Vector2(0, 4), rr.position + Vector2(0, T), Draw.darken(Pal.WOOD_DEEP, 0.2), 1.0)
				continue
			draw_rect(rr, base)
			if sim.cell(c, r - 1) != "#":
				draw_rect(Rect2(rr.position, Vector2(T, 6)), Draw.lighten(base, 0.18))
			if sim.cell(c - 1, r) != "#":
				draw_rect(Rect2(rr.position, Vector2(3, T)), Draw.darken(base, 0.15))
			if sim.cell(c + 1, r) != "#":
				draw_rect(Rect2(rr.position + Vector2(T - 3, 0), Vector2(3, T)), Draw.darken(base, 0.25))
			if (c + r) % 4 == 0:
				draw_line(rr.position + Vector2(6, T * 0.6), rr.position + Vector2(T - 8, T * 0.6), Draw.darken(base, 0.08), 1.0)
	for tk in sim.tacks:
		var tr: Rect2 = tk
		for k in 3:
			var px := tr.position.x + tr.size.x * (0.2 + 0.3 * k)
			Draw.triangle(self, Vector2(px - 4, tr.end.y), Vector2(px + 4, tr.end.y), Vector2(px, tr.position.y - 2), Color("C9CED6"))
			draw_circle(Vector2(px, tr.end.y - 2), 4.0, Pal.RED)


func _ledges() -> void:
	var T := sim.T
	for r in sim.nrows:
		for c in sim.cols:
			if sim.cell(c, r) == "=":
				Draw.rounded_rect(self, Rect2(c * T, r * T, T, 8), Pal.WOOD_PALE, 2.0)
				draw_rect(Rect2(c * T, r * T + 8, T, 3), Draw.alpha(Color.BLACK, 0.2))
	for key in sim.drawers:
		var k := float(sim.tilt.get(key, 0.0))
		var cells: Array = sim.drawers[key]
		var x1 := 0.0
		var y := 0.0
		var x0 := INF
		for cc in cells:
			x0 = minf(x0, (cc as Vector2i).x * T)
			x1 = maxf(x1, ((cc as Vector2i).x + 1) * T)
			y = (cc as Vector2i).y * T
		var w := (x1 - x0) * ease(k, -2.0)
		if w > 1.0:
			Draw.rounded_rect(self, Rect2(x1 - w, y, w, T * 0.9), Color("9A6A48"), 3.0)
			draw_rect(Rect2(x1 - w, y, w, 5), Color("B4845E"))
			draw_circle(Vector2(x1 - w + 12, y + T * 0.45), 4.0, Pal.LIGHT)


func _ruler(key: String) -> void:
	var rr: Dictionary = sim.rulers[key]
	var p: Vector2 = rr["pivot"]
	var len := float(rr.get("len", 4)) * sim.T
	var k := ease(float(sim.tilt.get(key, 0.0)), 2.2)
	var ang := -PI * 0.5 + k * PI * 0.5 * float(rr.get("dir", 1))
	var dir := Vector2(cos(ang), sin(ang))
	var nrm := Vector2(-dir.y, dir.x)
	var a := p - Vector2(0, 0)
	var b := a + dir * len
	var w := 10.0
	var poly := PackedVector2Array([a, b, b + nrm * w * (1.0 if k < 0.5 else 1.0), a + nrm * w])
	if k >= 0.99:
		poly = PackedVector2Array([a, b, b + Vector2(0, w), a + Vector2(0, w)])
	draw_colored_polygon(poly, Color("E8C878"))
	for i in int(len / 8.0):
		var m := a + dir * (8.0 * i)
		var tick := 3.0 if i % 4 else 6.0
		var off := Vector2(0, 1) if k >= 0.99 else nrm
		draw_line(m + off * 1.0, m + off * tick, Color("6B5A3A"), 1.0)


func _pencil(l: Dictionary) -> void:
	var p: Vector2 = l["pos"]
	var on := bool(sim.lever_on.get(str(l["key"]), false))
	var k := 1.0 if on else 0.0
	if on:
		k = clampf(float(sim.tilt.get(str(l["target"]), 1.0)) * 2.0, 0.0, 1.0)
	var ang := -PI * 0.5 + k * PI * 0.5
	var dir := Vector2(cos(ang), sin(ang))
	var nrm := Vector2(-dir.y, dir.x)
	var base := p + Vector2(-6, 0) if not on else p + Vector2(-6, -6)
	var len := 40.0
	var body := PackedVector2Array([base, base + dir * len, base + dir * len + nrm * 9.0, base + nrm * 9.0])
	draw_colored_polygon(body, Color("F2C14E"))
	draw_line(base + nrm * 4.5, base + dir * len + nrm * 4.5, Color("D9A23A"), 1.0)
	var tip := base + dir * len
	draw_colored_polygon(PackedVector2Array([tip, tip + nrm * 9.0, tip + dir * 10.0 + nrm * 4.5]), Color("F1D9B0"))
	draw_circle(tip + dir * 9.0 + nrm * 4.5, 1.8, Pal.INK)
	draw_colored_polygon(PackedVector2Array([base, base + nrm * 9.0, base - dir * 6.0 + nrm * 9.0, base - dir * 6.0]), Color("E99A9A"))
	if not on and not calm:
		# a little nudge: this can be pushed
		Draw.ring(self, p + Vector2(0, -22), 26.0 + 2.0 * sin(_t * 4.0), Draw.alpha(Pal.LIGHT, 0.45), 2.0)


func _cube(bc: Vector2i) -> void:
	var r := Rect2(bc.x * sim.T + 1, bc.y * sim.T + 1, sim.T - 2, sim.T - 2)
	Draw.rounded_rect(self, r, Color("F6F3EE"), 3.0)
	draw_rect(Rect2(r.position, Vector2(r.size.x, 5)), Color("FFFFFF"))
	for k in 4:
		draw_circle(r.position + Vector2(6 + (k * 7) % 20, 10 + (k * 11) % 16), 1.5, Color("DCD6CC"))


func _hide(h: Rect2) -> void:
	var c := h.get_center() + Vector2(0, 4)
	match room_id:
		"study":
			Draw.rounded_rect(self, Rect2(h.position + Vector2(2, 6), Vector2(h.size.x - 4, h.size.y - 6)), Color("1E2A44"), 6.0)
			draw_rect(Rect2(h.position + Vector2(10, 0), Vector2(12, 8)), Color("1E2A44"))
			Draw.ellipse(self, c + Vector2(0, -4), Vector2(8, 3), Color("3A4A70"), 10)
		_:
			# a teacup on its side
			Draw.ellipse(self, c + Vector2(0, 6), Vector2(18, 6), Draw.alpha(Color.BLACK, 0.2), 14)
			Draw.arc(self, c, 15.0, PI * 0.5, PI * 1.5, Color("E9A0A6"), 10.0)
			Draw.arc(self, c + Vector2(4, 0), 7.0, -PI * 0.5, PI * 0.5, Color("E9A0A6"), 3.0)
	if sim.hidden and h.has_point(sim.center()):
		Draw.ring(self, c, 22.0, Draw.alpha(Pal.LIGHT, 0.7), 2.0)


func _flag(i: int) -> void:
	var p: Vector2 = sim.checkpoints[i]["pos"]
	var reached := i <= sim.checkpoint
	draw_line(p, p + Vector2(0, -30), Color("E8D9B8"), 2.0)
	var wave := 0.0 if calm else sin(_t * 4.0 + i) * 2.0
	var top := p + Vector2(1, -30 + (0.0 if reached else 12.0))
	# a cheese wedge for a flag
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(18, 5 + wave), top + Vector2(0, 12)]), Pal.CHEESE if reached else Draw.alpha(Pal.CHEESE, 0.6))
	draw_circle(top + Vector2(6, 6), 1.8, Color("D9A23A"))
	if reached:
		Draw.glow(self, top + Vector2(8, 6), 18.0, Draw.alpha(Pal.CHEESE, 0.35), 10)


func _button(r: Rect2) -> void:
	var c := r.get_center() + Vector2(0, 0.0 if calm else sin(_t * 3.0 + r.position.x) * 2.0)
	Draw.glow(self, c, 14.0, Draw.alpha(Pal.LIGHT, 0.3), 10)
	draw_circle(c, 8.0, Color("6B8FB3"))
	Draw.ring(self, c, 6.0, Color("8FB3D9"), 1.5)
	for k in 4:
		draw_circle(c + Vector2(cos(k * PI * 0.5 + 0.78), sin(k * PI * 0.5 + 0.78)) * 2.6, 1.1, Color("2E4A6A"))


func _exit() -> void:
	var r := sim.exit_rect
	var c := Vector2(r.get_center().x, r.end.y)
	Draw.arc(self, c, 22.0, PI, TAU, Pal.WOOD_DEEP, 6.0)
	var pts := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		pts.append(c + Vector2(cos(a), sin(a)) * 19.0)
	draw_colored_polygon(pts, Color("1A1210"))
	Draw.glow(self, c + Vector2(0, -8), 22.0, Draw.alpha(Pal.LIGHT, 0.35), 12)


func _mouse() -> void:
	var p := sim.pos
	var alpha := 1.0
	if not sim.alive:
		alpha = clampf(sim.death_t / float(sim.t["death_secs"]), 0.0, 1.0)
	if sim.hidden:
		alpha *= 0.55
	MouseArt.draw(self, p, sim.facing, sim.on_ground, absf(sim.vel.x) > 20.0, _t, calm, alpha, sim.shield_ready, sim.gliding)


func _cat(i: int) -> void:
	var c: Dictionary = sim.cats[i]
	var center := Vector2(float(c["x"]), float(c["y"]) - sim.ht() * 0.5)
	var r := sim.cat_radius(i)
	var mode := str(c["mode"])
	# the ring: exactly how far this cat can see
	var col := Pal.LIGHT
	if mode == "alert":
		col = Pal.RED
	elif mode in ["cool", "stunned"]:
		col = Pal.BLUE_PALE
	Draw.glow(self, center, r, Draw.alpha(col, 0.10), 24)
	Draw.ring(self, center, r, Draw.alpha(col, 0.85), 2.5, 64)
	if mode == "alert":
		var k := 1.0 - float(c["t"]) / float(sim.t["cat_windup"])
		draw_circle(center, r * clampf(k, 0.0, 1.0), Draw.alpha(Pal.RED, 0.22))
	CatArt.draw(self, Vector2(float(c["x"]), float(c["y"])), int(c["dir"]), mode, _t, calm, 1.0)


func _giant_cat(i: int) -> void:
	var c: Dictionary = sim.cats[i]
	CatArt.giant(self, Vector2(float(c["x"]), sim.nrows * sim.T), str(c["mode"]), _t, calm)


## The chasing cat's reach, as a band across the screen: inside it, Duchess's paw can reach you.
func _chase_band(i: int) -> void:
	var c: Dictionary = sim.cats[i]
	if str(c["mode"]) == "sleep":
		return
	var x := to_screen(Vector2(float(c["x"]), 0)).x
	var w := sim.cat_radius(i) * zoom
	if x + w < 0.0:
		# she is behind, off the screen: a red glow at the left edge, stronger the closer she is
		var near := clampf(1.0 - (-(x + w)) / (size.x * 0.8), 0.15, 1.0)
		for k in 6:
			draw_rect(Rect2(k * 8.0, 0, 8.0, size.y), Draw.alpha(Pal.RED, 0.28 * near * (1.0 - k / 6.0)))
		if UI.font_bold != null:
			Draw.text(self, UI.font_bold, Vector2(26, size.y * 0.42), "!", 30, Pal.CREAM, 5, Pal.RED_DEEP)
		return
	draw_rect(Rect2(x - w, 0, w * 2.0, size.y), Draw.alpha(Pal.RED, 0.16))
	draw_line(Vector2(x + w, 0), Vector2(x + w, size.y), Draw.alpha(Pal.RED, 0.8), 3.0)
