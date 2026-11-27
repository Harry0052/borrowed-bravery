class_name RoomSim
extends RefCounted
## One room, simulated on a fixed 1/60 s step: Sir Crumb's movement and
## collisions, pencils, rulers, drawers, sugar cubes, cats, checkpoints,
## buttons and the exit. No nodes; the screen draws what this holds.
##
## The motor forgives: a jump pressed a moment before landing is kept
## (buffer), and one pressed a moment after walking off a ledge still jumps
## (coyote time) - blueprint T01. Falling or being caught sends Sir Crumb back
## to the last cheese flag touched this run (T04), with every pencil, ruler,
## drawer, sugar cube and cat back as they started (T03), and nothing
## collected lost. A cat sees as far as its ring, drawn from the same number
## (T05), and always winds up before it pounces.

const DT := 1.0 / 60.0

var t: Dictionary              # tuning
var def: Dictionary            # the room
var T: float = 32.0
var cols: int = 0
var nrows: int = 0
var grid: Array = []           # rows of single-character strings (static cells)

# static things found in the map
var start: Vector2
var exit_rect: Rect2
var checkpoints: Array = []    # {"i", "id", "pos"} in order along the room
var buttons: Array = []        # {"id", "rect"}
var hides: Array = []          # Rect2
var tacks: Array = []          # Rect2
var levers: Array = []         # {"key", "pos", "target", "kind", "len", "dir"}
var rulers: Dictionary = {}    # key letter -> {"pivot": Vector2, "len", "dir"}
var drawers: Dictionary = {}   # key letter -> Array of cells (Vector2i)
var box_start: Array = []      # Vector2i cells

# the player
var pos: Vector2               # feet, centre
var vel: Vector2 = Vector2.ZERO
var on_ground: bool = false
var facing: int = 1
var move: float = 0.0
var jump_held: bool = false
var alive: bool = true
var hidden: bool = false
var gliding: bool = false
var death_t: float = 0.0
var death_reason: String = ""
var _buffer: float = 0.0
var _coyote: float = 0.0
var _act: bool = false

# what changes, and is put back as it started on every respawn (T03)
var lever_on: Dictionary = {}  # lever key -> bool
var tilt: Dictionary = {}      # ruler/drawer key -> 0..1
var boxes: Array = []          # Vector2i cells
var cats: Array = []           # see _reset_cats

# what is kept for the whole run (T04), and for good
var checkpoint: int = -1       # index into checkpoints; -1 is the start
var taken: Dictionary = {}     # button id -> true (permanent: never lost on a fall)
var deaths: int = 0
var time: float = 0.0
var tick: int = 0
var finished: bool = false
var shield: bool = false       # the Button Shield: turns one paw aside after each checkpoint
var shield_ready: bool = false
var glider: bool = false       # the Spool Glider: hold jump while falling
var events: Array[Dictionary] = []


func _init(tuning: Dictionary, room: Dictionary, tile: float = 32.0, opts: Dictionary = {}) -> void:
	t = tuning
	def = room
	T = tile
	shield = bool(opts.get("shield", false))
	glider = bool(opts.get("glider", false))
	_parse()
	for id in opts.get("taken", []):
		taken[str(id)] = true
	checkpoint = clampi(int(opts.get("checkpoint", -1)), -1, checkpoints.size() - 1)
	respawn(false)
	events.clear()


func _parse() -> void:
	var rows: Array = def["rows"]
	nrows = rows.size()
	cols = str(rows[0]).length()
	grid = []
	var cp: Array = []
	for r in nrows:
		var line: Array = []
		for c in cols:
			var ch := str(rows[r]).substr(c, 1)
			var cell := Rect2(c * T, r * T, T, T)
			match ch:
				"S":
					start = Vector2(c * T + T * 0.5, (r + 1) * T)
					ch = "."
				"E":
					exit_rect = cell
					ch = "."
				"C":
					cp.append({"id": "%s_c%d" % [str(def["id"]), c], "pos": Vector2(c * T + T * 0.5, (r + 1) * T), "col": c})
					ch = "."
				"o":
					buttons.append({"id": "%s_b%d_%d" % [str(def["id"]), c, r], "rect": cell.grow(-6.0)})
					ch = "."
				"H":
					hides.append(cell)
					ch = "."
				"^":
					tacks.append(Rect2(c * T + 2, r * T + T * 0.55, T - 4, T * 0.45))
					ch = "."
				"B":
					box_start.append(Vector2i(c, r))
					ch = "."
				_:
					if ch >= "1" and ch <= "9":
						var link: Dictionary = def["links"].get(ch, {})
						levers.append({"key": ch, "pos": Vector2(c * T + T * 0.5, (r + 1) * T), "target": str(link.get("target", "")), "kind": str(link.get("kind", "")), "len": int(link.get("len", 0)), "dir": int(link.get("dir", 1))})
						ch = "."
					elif ch >= "a" and ch <= "e":
						rulers[ch] = {"pivot": Vector2(c * T + T * 0.5, (r + 1) * T)}
						ch = "."
					elif ch >= "w" and ch <= "z":
						if not drawers.has(ch):
							drawers[ch] = []
						(drawers[ch] as Array).append(Vector2i(c, r))
						ch = "."
			line.append(ch)
		grid.append(line)
	cp.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["col"]) < int(b["col"]))
	checkpoints = cp
	for l in levers:
		if rulers.has(str(l["target"])):
			rulers[str(l["target"])]["len"] = int(l["len"])
			rulers[str(l["target"])]["dir"] = int(l["dir"])


# ---- the world's shape -----------------------------------------------------------------------------------
func cell(c: int, r: int) -> String:
	if c < 0 or c >= cols:
		return "#"
	if r < 0 or r >= nrows:
		return "."
	return str(grid[r][c])


func is_box(c: int, r: int) -> bool:
	return boxes.has(Vector2i(c, r))


func solid_at(c: int, r: int) -> bool:
	return cell(c, r) == "#" or is_box(c, r)


## Ledges you can stand on from above but pass up through: shelves, an open drawer, a fallen ruler.
func ledges() -> Array:
	var out: Array = []
	for r in nrows:
		for c in cols:
			if cell(c, r) == "=":
				out.append(Rect2(c * T, r * T, T, 1.0))
	for key in drawers:
		if float(tilt.get(key, 0.0)) >= 1.0:
			for cc in drawers[key]:
				out.append(Rect2((cc as Vector2i).x * T, (cc as Vector2i).y * T, T, 1.0))
	for key in rulers:
		if float(tilt.get(key, 0.0)) >= 1.0:
			var rr: Dictionary = rulers[key]
			var p: Vector2 = rr["pivot"]
			var x1 := p.x + float(int(rr["dir"]) * int(rr["len"])) * T
			out.append(Rect2(minf(p.x, x1), p.y, absf(x1 - p.x), 1.0))
	return out


func hw() -> float:
	return float(t["half_width"])


func ht() -> float:
	return float(t["height"])


func body() -> Rect2:
	return Rect2(pos.x - hw(), pos.y - ht(), hw() * 2.0, ht())


func center() -> Vector2:
	return pos - Vector2(0, ht() * 0.5)


func _overlaps_solid(r: Rect2) -> bool:
	var c0 := int(floor(r.position.x / T))
	var c1 := int(floor((r.end.x - 0.001) / T))
	var r0 := int(floor(r.position.y / T))
	var r1 := int(floor((r.end.y - 0.001) / T))
	for rr in range(r0, r1 + 1):
		for cc in range(c0, c1 + 1):
			if solid_at(cc, rr):
				return true
	return false


# ---- input --------------------------------------------------------------------------------------------------
func set_move(dir: float) -> void:
	move = clampf(dir, -1.0, 1.0)


func press_jump() -> void:
	jump_held = true
	_buffer = float(t["buffer"])


func release_jump() -> void:
	if jump_held and vel.y < 0.0 and not on_ground:
		vel.y *= float(t["jump_cut"])
	jump_held = false


func press_act() -> void:
	_act = true


# ---- stepping -------------------------------------------------------------------------------------------------
func step(dt: float = DT) -> void:
	if finished:
		return
	time += dt
	tick += 1
	_animate(dt)
	if not alive:
		death_t -= dt
		if death_t <= 0.0:
			respawn(true)
		return
	if _act:
		_act = false
		_action()
	_run(dt)
	_jump()
	_fall(dt)
	_buffer = maxf(0.0, _buffer - dt)
	_coyote = maxf(0.0, _coyote - dt)
	hidden = false
	for h in hides:
		if (h as Rect2).has_point(center()):
			hidden = true
	_touch()
	if alive and not finished:
		_cats(dt)


func _run(dt: float) -> void:
	var want := move * float(t["run_speed"])
	var accel := (float(t["ground_accel"]) if on_ground else float(t["air_accel"])) * dt
	vel.x = move_toward(vel.x, want, accel)
	if absf(move) > 0.05:
		facing = 1 if move > 0.0 else -1
	var nx := pos.x + vel.x * dt
	var r := Rect2(nx - hw(), pos.y - ht() + 1.0, hw() * 2.0, ht() - 2.0)
	if _overlaps_solid(r):
		# slide up against the wall
		if vel.x > 0.0:
			nx = floor((nx + hw()) / T) * T - hw() - 0.01
		elif vel.x < 0.0:
			nx = ceil((nx - hw()) / T) * T + hw() + 0.01
		vel.x = 0.0
		if _overlaps_solid(Rect2(nx - hw(), pos.y - ht() + 1.0, hw() * 2.0, ht() - 2.0)):
			nx = pos.x
	pos.x = clampf(nx, hw(), cols * T - hw())


func _jump() -> void:
	if _buffer <= 0.0 or not (on_ground or _coyote > 0.0):
		return
	vel.y = -float(t["jump_speed"])
	if not jump_held:
		vel.y *= float(t["jump_cut"])
	var coyote := not on_ground
	on_ground = false
	_buffer = 0.0
	_coyote = 0.0
	events.append({"type": "jump", "coyote": coyote})


## The highest surface under the feet between two heights, over the body's width.
func _surface(x0: float, x1: float, y_from: float, y_to: float) -> float:
	var best := INF
	var c0 := int(floor(x0 / T))
	var c1 := int(floor((x1 - 0.001) / T))
	var r0 := int(floor(y_from / T))
	var r1 := int(floor(y_to / T))
	for rr in range(maxi(r0, 0), r1 + 1):
		var top := rr * T
		if top < y_from - 0.01 or top > y_to:
			continue
		for cc in range(c0, c1 + 1):
			if solid_at(cc, rr) and not solid_at(cc, rr - 1):
				best = minf(best, top)
	for l in ledges():
		var lr: Rect2 = l
		if lr.position.y >= y_from - 0.01 and lr.position.y <= y_to and x1 > lr.position.x and x0 < lr.end.x:
			best = minf(best, lr.position.y)
	return best


func _fall(dt: float) -> void:
	var x0 := pos.x - hw() + 1.0
	var x1 := pos.x + hw() - 1.0
	if on_ground:
		var s := _surface(x0, x1, pos.y - 0.5, pos.y + 0.5)
		if s == INF:
			on_ground = false
			_coyote = float(t["coyote"])
		else:
			pos.y = s
			vel.y = 0.0
			return
	var cap := float(t["max_fall"])
	gliding = glider and jump_held and vel.y > 0.0
	if gliding:
		cap = float(t["glide_fall"])
	vel.y = minf(vel.y + float(t["gravity"]) * dt, cap)
	var before := pos.y
	var ny := pos.y + vel.y * dt
	if vel.y < 0.0:
		# rising: the head stops under solid things (shelves let you through)
		var head := Rect2(pos.x - hw() + 1.0, ny - ht(), hw() * 2.0 - 2.0, 1.0)
		if _overlaps_solid(head):
			ny = (floor((ny - ht()) / T) + 1.0) * T + ht()
			vel.y = 0.0
		pos.y = ny
		return
	var s2 := _surface(x0, x1, before, ny)
	if s2 != INF:
		var speed := vel.y
		pos.y = s2
		vel.y = 0.0
		on_ground = true
		_coyote = 0.0
		events.append({"type": "land", "speed": speed})
		return
	pos.y = ny
	if pos.y - ht() > nrows * T + 64.0:
		die("fell")


## The action button: a pencil within reach is pushed; else a sugar cube in front is shoved one cell.
func _action() -> void:
	if not on_ground:
		return
	for l in levers:
		if not bool(lever_on.get(str(l["key"]), false)) and center().distance_to((l["pos"] as Vector2) - Vector2(0, T * 0.5)) <= float(t["lever_reach"]):
			lever_on[str(l["key"])] = true
			events.append({"type": "lever", "key": str(l["key"])})
			return
	var b := body()
	for i in boxes.size():
		var bc: Vector2i = boxes[i]
		var br := Rect2(bc.x * T, bc.y * T, T, T)
		var gap := br.position.x - b.end.x if facing > 0 else b.position.x - br.end.x
		if gap >= -1.0 and gap <= float(t["act_reach"]) and b.end.y > br.position.y + 2.0 and b.position.y < br.end.y - 2.0:
			var to := Vector2i(bc.x + facing, bc.y)
			if solid_at(to.x, to.y) or cell(to.x, to.y) == "=" or Rect2(to.x * T, to.y * T, T, T).intersects(exit_rect):
				events.append({"type": "push_blocked"})
				return
			boxes[i] = to
			# it falls until something holds it up
			while to.y + 1 < nrows and not solid_at(to.x, to.y + 1):
				to = Vector2i(to.x, to.y + 1)
				boxes[i] = to
			events.append({"type": "push", "to": to})
			return
	events.append({"type": "act_nothing"})


func _animate(dt: float) -> void:
	for l in levers:
		var key := str(l["target"])
		if bool(lever_on.get(str(l["key"]), false)) and float(tilt.get(key, 0.0)) < 1.0:
			tilt[key] = minf(1.0, float(tilt.get(key, 0.0)) + dt / float(t["tilt_secs"]))
			if float(tilt[key]) >= 1.0:
				events.append({"type": "bridge" if str(l["kind"]) == "bridge" else "drawer", "key": key})


func _touch() -> void:
	var b := body()
	for tk in tacks:
		if b.grow(-2.0).intersects(tk):
			die("tacks")
			return
	for bt in buttons:
		var id := str(bt["id"])
		if not taken.has(id) and b.intersects(bt["rect"]):
			taken[id] = true
			events.append({"type": "button", "id": id})
	for i in checkpoints.size():
		if i > checkpoint and b.grow(4.0).has_point(checkpoints[i]["pos"] - Vector2(0, 4)):
			checkpoint = i
			shield_ready = shield
			events.append({"type": "checkpoint", "index": i, "id": str(checkpoints[i]["id"])})
	if b.intersects(exit_rect) and on_ground:
		finished = true
		set_move(0.0)
		events.append({"type": "exit"})


# ---- cats -------------------------------------------------------------------------------------------------------
func _reset_cats() -> void:
	cats = []
	for cd in def.get("cats", []):
		var x0 := float(cd["x0"]) * T + T * 0.5
		cats.append({"def": cd, "x": x0, "y": float(cd["row"]) * T, "dir": 1, "mode": "sleep" if str(cd["kind"]) == "chase" else "patrol", "t": 0.0})


func cat_radius(i: int) -> float:
	return float(cats[i]["def"]["radius"])


## How far a cat is from Sir Crumb, the way it sees: a patrolling cat by straight distance; the giant
## chasing cat at the back of the kitchen by how far along the room (it can reach up to the counters).
func cat_distance(i: int) -> float:
	var c: Dictionary = cats[i]
	if str(c["def"]["kind"]) == "chase":
		return absf(float(c["x"]) - pos.x)
	return Vector2(float(c["x"]), float(c["y"]) - ht() * 0.5).distance_to(center())


func _cats(dt: float) -> void:
	for i in cats.size():
		var c: Dictionary = cats[i]
		var cd: Dictionary = c["def"]
		var lo := float(cd["x0"]) * T + T * 0.5
		var hi := float(cd["x1"]) * T + T * 0.5
		var d := cat_distance(i)
		match str(c["mode"]):
			"patrol", "cool":
				c["x"] = float(c["x"]) + float(c["dir"]) * float(cd["speed"]) * dt
				if float(c["x"]) >= hi:
					c["x"] = hi
					c["dir"] = -1
				elif float(c["x"]) <= lo:
					c["x"] = lo
					c["dir"] = 1
				if str(c["mode"]) == "cool":
					c["t"] = float(c["t"]) - dt
					if float(c["t"]) <= 0.0:
						c["mode"] = "patrol"
				elif d < cat_radius(i) and not hidden:
					c["mode"] = "alert"
					c["t"] = float(t["cat_windup"])
					c["dir"] = 1 if pos.x > float(c["x"]) else -1
					events.append({"type": "cat_alert", "cat": i})
			"alert":
				c["t"] = float(c["t"]) - dt
				if float(c["t"]) <= 0.0:
					if d < cat_radius(i) * float(t["cat_reach_scale"]) and not hidden:
						_caught(i)
					else:
						c["mode"] = "cool"
						c["t"] = float(t["cat_cool"])
						events.append({"type": "cat_lost", "cat": i})
			"sleep":
				if pos.x > float(cd["trigger"]) * T:
					c["mode"] = "chase"
					events.append({"type": "cat_wakes", "cat": i})
			"chase":
				c["x"] = minf(hi, float(c["x"]) + float(cd["speed"]) * dt)
				c["dir"] = 1
				if d < cat_radius(i):
					_caught(i)
			"stunned":
				c["t"] = float(c["t"]) - dt
				if float(c["t"]) <= 0.0:
					c["mode"] = "chase" if str(cd["kind"]) == "chase" else "cool"
					c["t"] = float(t["cat_cool"])
		if not alive:
			return


func _caught(i: int) -> void:
	var c: Dictionary = cats[i]
	if shield_ready:
		shield_ready = false
		c["mode"] = "stunned"
		c["t"] = float(t["shield_stun"])
		vel.x = float(t["knockback"]) * (1.0 if pos.x >= float(c["x"]) else -1.0)
		vel.y = -float(t["jump_speed"]) * 0.5
		on_ground = false
		events.append({"type": "shield", "cat": i})
		return
	die("cat")


# ---- falling, and coming back -----------------------------------------------------------------------------------
func die(reason: String) -> void:
	if not alive:
		return
	alive = false
	death_reason = reason
	death_t = float(t["death_secs"])
	deaths += 1
	vel = Vector2.ZERO
	events.append({"type": "died", "reason": reason})


## Back to the last cheese flag (or the start), with every pencil, ruler, drawer, sugar cube and cat
## exactly as they began (T03). Buttons taken stay taken; the checkpoint stays where it is (T04).
func respawn(announce: bool = true) -> void:
	lever_on = {}
	tilt = {}
	boxes = box_start.duplicate()
	_reset_cats()
	pos = start if checkpoint < 0 else checkpoints[checkpoint]["pos"]
	vel = Vector2.ZERO
	on_ground = true
	alive = true
	hidden = false
	gliding = false
	move = 0.0
	jump_held = false
	_buffer = 0.0
	_coyote = 0.0
	_act = false
	shield_ready = shield
	if announce:
		events.append({"type": "respawn", "checkpoint": checkpoint})


## Everything that is reset on a respawn, as one value (for the tests).
func resettable() -> Dictionary:
	var cs: Array = []
	for c in cats:
		cs.append({"x": c["x"], "mode": c["mode"], "dir": c["dir"]})
	return {"levers": lever_on.duplicate(), "tilt": tilt.duplicate(), "boxes": boxes.duplicate(), "cats": cs}
