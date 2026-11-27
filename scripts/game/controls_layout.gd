class_name ControlsLayout
extends RefCounted
## Where the on-screen buttons go (blueprint T02: they never overlap). Left
## thumb: two big arrows at the bottom left. Right thumb: a big jump button at
## the bottom right, the action button up and to its left. Pause at the top
## left. Every button stays inside the safe area, at least 64 px across, with
## clear space between them; "Larger controls" makes them bigger still.

const GAP := 14.0


static func rects(view: Vector2, safe: Dictionary, big: bool = false) -> Dictionary:
	var s := 1.0
	if big:
		s = 1.2
	# small landscape screens: scale down a little, never below the minimum
	var fit := clampf(view.y / 390.0, 0.8, 1.3)
	var arrow := maxf(64.0, 80.0 * s * fit)
	var jump := maxf(72.0, 96.0 * s * fit)
	var act := maxf(64.0, 76.0 * s * fit)
	var pause := 52.0
	var l := 16.0 + float(safe.get("left", 0.0))
	var r := 16.0 + float(safe.get("right", 0.0))
	var b := 14.0 + float(safe.get("bottom", 0.0))
	var t := 10.0 + float(safe.get("top", 0.0))
	var out := {}
	out["left"] = Rect2(l, view.y - b - arrow, arrow, arrow)
	out["right"] = Rect2(l + arrow + GAP, view.y - b - arrow, arrow, arrow)
	out["jump"] = Rect2(view.x - r - jump, view.y - b - jump, jump, jump)
	out["act"] = Rect2(view.x - r - jump - GAP - act, view.y - b - act - jump * 0.45, act, act)
	out["pause"] = Rect2(l, t, pause, pause)
	return out


## Which button a touch belongs to. A touch that misses every button still counts for the nearest
## one if it is close (forgiving fingers), but never for one further than half a button away.
static func hit(rs: Dictionary, p: Vector2) -> String:
	var best := ""
	var best_d := INF
	for k in ["left", "right", "jump", "act"]:
		var rr: Rect2 = rs[k]
		if rr.has_point(p):
			return k
		var d := rr.get_center().distance_to(p) - rr.size.x * 0.5
		if d < rr.size.x * 0.5 and d < best_d:
			best_d = d
			best = k
	return best
