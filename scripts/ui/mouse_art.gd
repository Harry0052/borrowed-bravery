class_name MouseArt
extends RefCounted
## Sir Crumb: a small grey mouse knight in a thimble helmet with a red cape
## and a needle at his side. Drawn standing on `feet`, facing left or right.


static func draw(ci: CanvasItem, feet: Vector2, facing: int, grounded: bool, running: bool, t: float, calm: bool, alpha: float = 1.0, shielded: bool = false, gliding: bool = false) -> void:
	var a := func(c: Color) -> Color: return Draw.alpha(c, c.a * alpha)
	var f := float(facing)
	var bob := 0.0 if calm or not running or not grounded else absf(sin(t * 16.0)) * 2.0
	var p := feet - Vector2(0, bob)
	Draw.ellipse(ci, feet + Vector2(0, 1), Vector2(10, 2.5), a.call(Color(0, 0, 0, 0.3)), 12)
	if gliding:
		# the Spool Glider: a bottle cap on threads overhead
		ci.draw_line(p + Vector2(-6, -18), p + Vector2(-12, -38), a.call(Color("E8D9B8")), 1.0)
		ci.draw_line(p + Vector2(6, -18), p + Vector2(12, -38), a.call(Color("E8D9B8")), 1.0)
		Draw.arc(ci, p + Vector2(0, -36), 16.0, PI, TAU, a.call(Pal.RED), 6.0)
	# the cape, flying out behind
	var flap := 0.0 if calm else sin(t * 10.0) * 2.0
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-2 * f, -16), p + Vector2(-14 * f, -4 + flap), p + Vector2(-8 * f, -2), p + Vector2(-2 * f, -8)]), a.call(Pal.RED))
	# tail
	var tail := PackedVector2Array()
	for k in 8:
		var u := float(k) / 7.0
		tail.append(p + Vector2((-8.0 - 12.0 * u) * f, -4.0 - sin(u * PI) * 6.0 + (0.0 if calm else sin(t * 6.0 + u * 3.0) * 1.5)))
	ci.draw_polyline(tail, a.call(Color("D9A6A0")), 1.5)
	# body and legs
	var step := 0.0 if calm or not running else sin(t * 16.0) * 3.0
	ci.draw_line(p + Vector2(-3, -4), p + Vector2(-3 + step, 0), a.call(Color("8A8280")), 2.5)
	ci.draw_line(p + Vector2(3, -4), p + Vector2(3 - step, 0), a.call(Color("8A8280")), 2.5)
	Draw.ellipse(ci, p + Vector2(0, -9), Vector2(8, 7), a.call(Pal.MOUSE), 14)
	# head, ear, nose, eye
	var head := p + Vector2(5 * f, -15)
	draw_head(ci, head, f, a)
	# the thimble helmet
	Draw.rounded_rect(ci, Rect2(head + Vector2(-5, -11), Vector2(10, 7)), a.call(Color("C9CED6")), 2.0)
	for k in 3:
		ci.draw_circle(head + Vector2(-3 + k * 3, -8), 0.8, a.call(Color("8D939E")))
	# the needle sword
	ci.draw_line(p + Vector2(2 * f, -6), p + Vector2(14 * f, -12), a.call(Color("D8DCE0")), 1.5)
	ci.draw_circle(p + Vector2(2 * f, -6), 1.6, a.call(Color("B8862E")))
	if shielded:
		Draw.ring(ci, p + Vector2(-6 * f, -9), 5.0, a.call(Color("6B8FB3")), 2.5)
		ci.draw_circle(p + Vector2(-6 * f, -9), 3.0, a.call(Color("8FB3D9")))


static func draw_head(ci: CanvasItem, head: Vector2, f: float, a: Callable) -> void:
	ci.draw_circle(head + Vector2(-3 * f, -4), 4.0, a.call(Color("C9B8B4")))
	ci.draw_circle(head + Vector2(-3 * f, -4), 2.2, a.call(Color("E9A0A6")))
	Draw.ellipse(ci, head, Vector2(6, 5), a.call(Pal.MOUSE), 12)
	ci.draw_colored_polygon(PackedVector2Array([head + Vector2(3 * f, -2), head + Vector2(10 * f, 1), head + Vector2(3 * f, 3)]), a.call(Pal.MOUSE))
	ci.draw_circle(head + Vector2(10 * f, 1), 1.5, a.call(Color("E07A8B")))
	ci.draw_circle(head + Vector2(2 * f, -1), 1.4, a.call(Pal.INK))
