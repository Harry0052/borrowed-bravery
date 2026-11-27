class_name Portrait
extends Control
## Tilly, the quick little mouse from behind the skirting, in one of her
## three portraits (unlocked room by room), or Sir Crumb (-1).

var which: int = 0
var locked: bool = false
var _t: float = 0.0


func _init(p_which: int = 0, px: float = 96.0, p_locked: bool = false) -> void:
	which = p_which
	locked = p_locked
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(d: float) -> void:
	_t += d
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	Draw.rounded_rect(self, r, Pal.CREAM_DEEP if not locked else Pal.NIGHT_SOFT, 14.0)
	Draw.rounded_outline(self, r.grow(-3.0), Pal.WOOD if not locked else Pal.INK_SOFT, 12.0, 3.0)
	if locked:
		if UI.font_bold != null:
			Draw.text(self, UI.font_bold, r.get_center(), "?", int(size.y * 0.4), Pal.CREAM_DEEP)
		return
	var c := r.get_center() + Vector2(0, size.y * 0.08)
	var s := size.y / 96.0
	if which < 0:
		MouseArt.draw(self, c + Vector2(0, 26 * s), 1, true, false, _t, App.reduced_motion(), 1.0)
		return
	# Tilly: a sandy mouse with a blue scarf
	var fur := Color("C9A27E")
	match which:
		0:
			# peeking out of the mouse hole
			Draw.arc(self, c + Vector2(0, 30 * s), 34.0 * s, PI, TAU, Pal.WOOD_DEEP, 8.0 * s)
			Draw.ellipse(self, c + Vector2(0, 14 * s), Vector2(28, 18) * s, Color("1A1210"), 18)
		1:
			# sitting on a book
			draw_rect(Rect2(c + Vector2(-30, 22) * s, Vector2(60, 14) * s), Color("7A3E3E"))
			draw_rect(Rect2(c + Vector2(-30, 22) * s, Vector2(60, 3) * s), Color("F3E2B8"))
	Draw.ellipse(self, c + Vector2(0, 8) * s, Vector2(16, 14) * s, fur, 16)
	draw_rect(Rect2(c + Vector2(-12, -6) * s, Vector2(24, 6) * s), Pal.BLUE)
	var head := c + Vector2(0, -14) * s
	draw_circle(head + Vector2(-12, -10) * s, 8.0 * s, fur)
	draw_circle(head + Vector2(12, -10) * s, 8.0 * s, fur)
	draw_circle(head + Vector2(-12, -10) * s, 4.5 * s, Color("E9A0A6"))
	draw_circle(head + Vector2(12, -10) * s, 4.5 * s, Color("E9A0A6"))
	Draw.ellipse(self, head, Vector2(14, 12) * s, fur, 16)
	draw_circle(head + Vector2(-5, -1) * s, 2.2 * s, Pal.INK)
	draw_circle(head + Vector2(5, -1) * s, 2.2 * s, Pal.INK)
	draw_circle(head + Vector2(0, 5) * s, 2.4 * s, Color("E07A8B"))
	Draw.arc(self, head + Vector2(0, 6) * s, 4.0 * s, 0.3, PI - 0.3, Pal.INK, 1.5)
	if which == 2:
		# wearing the Thimble Crown
		Draw.rounded_rect(self, Rect2(head + Vector2(-9, -26) * s, Vector2(18, 13) * s), Color("D6A84E"), 3.0 * s)
		for k in 3:
			draw_circle(head + Vector2(-5 + k * 5, -21) * s, 1.4 * s, Color("8A6A2E"))
