class_name CatArt
extends RefCounted
## The cats: Biscuit-sized patrol cats drawn side-on on the floor, and
## Duchess, enormous, prowling along the back of the kitchen.


static func draw(ci: CanvasItem, feet: Vector2, dir: int, mode: String, t: float, calm: bool, alpha: float = 1.0) -> void:
	var f := float(dir)
	var fur := Color("C98A4E")
	var dark := Color("9A6236")
	var walk := 0.0 if calm or mode != "patrol" else sin(t * 6.0) * 3.0
	var crouch := 4.0 if mode == "alert" else 0.0
	var p := feet + Vector2(0, crouch)
	Draw.ellipse(ci, feet + Vector2(0, 2), Vector2(30, 5), Color(0, 0, 0, 0.25), 16)
	# tail
	var tail := PackedVector2Array()
	for k in 10:
		var u := float(k) / 9.0
		tail.append(p + Vector2((-26.0 - 10.0 * u) * f, -22.0 - u * 20.0 + (0.0 if calm else sin(t * 3.0 + u * 2.0) * 3.0)))
	ci.draw_polyline(tail, fur, 5.0)
	# legs
	for k in 4:
		var lx := (-18.0 + k * 11.0) * f
		var sw := walk * (1.0 if k % 2 == 0 else -1.0)
		ci.draw_line(p + Vector2(lx, -12), p + Vector2(lx + sw, 0), dark, 5.0)
	# body
	Draw.ellipse(ci, p + Vector2(0, -20), Vector2(28, 13), fur, 20)
	for k in 3:
		ci.draw_line(p + Vector2((-10 + k * 8) * f, -32), p + Vector2((-6 + k * 8) * f, -22), dark, 3.0)
	# head
	var head := p + Vector2(26 * f, -30)
	ci.draw_circle(head, 12.0, fur)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-9, -6), head + Vector2(-5, -18), head + Vector2(0, -8)]), fur)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(9, -6), head + Vector2(5, -18), head + Vector2(0, -8)]), fur)
	var eye := Color("F2E36E") if mode != "cool" else Color("C9C2B8")
	if mode == "patrol" or mode == "cool":
		ci.draw_line(head + Vector2(2 * f - 3, -2), head + Vector2(2 * f + 3, -2), Pal.INK, 2.0)
	else:
		ci.draw_circle(head + Vector2(4 * f, -2), 3.5, eye)
		ci.draw_circle(head + Vector2(4 * f, -2), 1.6, Pal.INK)
	ci.draw_circle(head + Vector2(11 * f, 3), 2.0, Color("E07A8B"))
	for k in 2:
		ci.draw_line(head + Vector2(10 * f, 4 + k * 2), head + Vector2(20 * f, 2 + k * 4), Draw.alpha(Pal.CREAM, 0.8), 1.0)
	if mode == "alert" and UI.font_bold != null:
		Draw.text(ci, UI.font_bold, head + Vector2(0, -30), "!", 22, Pal.RED, 4, Pal.CREAM)
	elif mode == "stunned" and UI.font_bold != null:
		Draw.text(ci, UI.font_bold, head + Vector2(0, -28), "?", 18, Pal.BLUE_PALE, 4, Pal.INK)


## Duchess at the back of the kitchen: a huge shape behind the counters, eyes on you.
static func giant(ci: CanvasItem, floor_pos: Vector2, mode: String, t: float, calm: bool) -> void:
	var fur := Color("6E6E78")
	var x := floor_pos.x
	var y := floor_pos.y
	var breathe := 0.0 if calm else sin(t * 1.5) * 4.0
	Draw.ellipse(ci, Vector2(x - 80, y - 90 + breathe), Vector2(150, 90), fur, 28)
	var head := Vector2(x + 40, y - 190 + breathe)
	ci.draw_circle(head, 70.0, fur)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-60, -20), head + Vector2(-40, -110), head + Vector2(-5, -55)]), fur)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(60, -20), head + Vector2(40, -110), head + Vector2(5, -55)]), fur)
	if mode == "sleep":
		for k in 2:
			Draw.arc(ci, head + Vector2(-22 + k * 44, -5), 12.0, 0.2, PI - 0.2, Pal.INK, 4.0)
		if UI.font_bold != null and not calm:
			Draw.text(ci, UI.font_bold, head + Vector2(60, -90 - fmod(t * 20.0, 30.0)), "z", 28, Draw.alpha(Pal.CREAM, 0.7))
	else:
		for k in 2:
			ci.draw_circle(head + Vector2(-22 + k * 44, -5), 16.0, Color("F2E36E"))
			Draw.ellipse(ci, head + Vector2(-22 + k * 44 + 4, -5), Vector2(4, 13), Pal.INK, 12)
		# a paw reaching forward
		Draw.ellipse(ci, Vector2(x + 60, y - 30), Vector2(34, 18), Color("85858F"), 16)
	ci.draw_circle(head + Vector2(0, 22), 7.0, Color("E07A8B"))
