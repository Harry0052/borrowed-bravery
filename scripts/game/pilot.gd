class_name Pilot
extends RefCounted
## Plays a room by its reference route, a list of simple steps, through the
## same inputs a player has (move, jump, action). Used by the tests and the
## content report to prove each room can be finished (blueprint T06), and by
## the screenshot and soak bots.
##   ["go", col]                 walk to the middle of a column
##   ["hop", col]                jump towards a column and land there
##   ["jump"]                    jump on the spot
##   ["act"]                     press the action button
##   ["wait", secs]              stand still
##   ["until_cat", i, "x_gt"|"x_lt", col, dir]   wait for cat i to pass a column (moving that way)

var sim: RoomSim
var steps: Array
var i: int = 0
var failed: String = ""
var _t: float = 0.0
var _phase: int = 0
var _last_x: float = 0.0
var _stall: float = 0.0
var _deaths: int = 0


func _init(p_sim: RoomSim, p_steps: Array) -> void:
	sim = p_sim
	steps = p_steps
	_deaths = sim.deaths


func done() -> bool:
	return sim.finished or not failed.is_empty() or i >= steps.size()


func x_of(col: int) -> float:
	return col * sim.T + sim.T * 0.5


## Sets this frame's input. Call before sim.step().
func tick(dt: float = RoomSim.DT) -> void:
	if done():
		return
	if sim.deaths > _deaths:
		failed = "died (%s) at step %d %s" % [sim.death_reason, i, str(steps[i])]
		return
	var s: Array = steps[i]
	_t += dt
	match str(s[0]):
		"go":
			var dx := x_of(int(s[1])) - sim.pos.x
			if absf(dx) < 3.0 and sim.on_ground:
				sim.set_move(0.0)
				_next()
				return
			sim.set_move(signf(dx) if absf(dx) > 6.0 or not sim.on_ground else signf(dx) * 0.4)
			_watch_stall(dt, s)
		"hop":
			var dx := x_of(int(s[1])) - sim.pos.x
			match _phase:
				0:
					sim.set_move(signf(dx))
					sim.press_jump()
					_phase = 1
				1:
					sim.set_move(signf(dx) if absf(dx) > 4.0 else 0.0)
					if not sim.on_ground:
						_phase = 2
					elif _t > 0.3:
						failed = "could not take off at step %d %s" % [i, str(s)]
				2:
					sim.set_move(signf(dx) if absf(dx) > 4.0 else 0.0)
					if sim.on_ground:
						sim.release_jump()
						if absf(dx) < 12.0:
							sim.set_move(0.0)
							_next()
						else:
							# landed short or long: walk the rest
							steps[i] = ["go", s[1]]
							_phase = 0
					elif _t > 3.0:
						failed = "never landed at step %d %s" % [i, str(s)]
		"jump":
			match _phase:
				0:
					sim.set_move(0.0)
					sim.press_jump()
					_phase = 1
				1:
					if not sim.on_ground:
						_phase = 2
					elif _t > 0.3:
						failed = "could not jump at step %d" % i
				2:
					if sim.on_ground:
						sim.release_jump()
						_next()
		"act":
			sim.set_move(0.0)
			sim.press_act()
			_next()
		"wait":
			sim.set_move(0.0)
			if _t >= float(s[1]):
				_next()
		"until_cat":
			sim.set_move(0.0)
			var c: Dictionary = sim.cats[int(s[1])]
			var x := float(c["x"])
			var target := x_of(int(s[3]))
			var ok := x > target if str(s[2]) == "x_gt" else x < target
			if s.size() > 4 and int(c["dir"]) != int(s[4]):
				ok = false
			if ok:
				_next()
			elif _t > 40.0:
				failed = "the cat never came past at step %d %s" % [i, str(s)]
		_:
			failed = "unknown step %s" % str(s)


func _watch_stall(dt: float, s: Array) -> void:
	if absf(sim.pos.x - _last_x) < 0.5:
		_stall += dt
		if _stall > 1.0:
			failed = "stuck at x=%d on step %d %s" % [int(sim.pos.x), i, str(s)]
	else:
		_stall = 0.0
	_last_x = sim.pos.x


func _next() -> void:
	i += 1
	_t = 0.0
	_phase = 0
	_stall = 0.0
	_last_x = sim.pos.x


## Plays a whole room by its route. Returns {"ok", "time", "failed", "buttons", "checkpoints", "deaths"}.
static func run(sim: RoomSim, route: Array, max_secs: float = 240.0) -> Dictionary:
	var p := Pilot.new(sim, route.duplicate(true))
	var frames := 0
	while not p.done() and frames < int(max_secs * 60.0):
		p.tick()
		sim.step()
		frames += 1
	# a route may end just short of the exit: walk on into it
	var guard := 0
	while not sim.finished and p.failed.is_empty() and guard < 600 and sim.alive:
		sim.set_move(signf(sim.exit_rect.get_center().x - sim.pos.x))
		sim.step()
		guard += 1
	return {"ok": sim.finished and p.failed.is_empty(), "time": sim.time, "failed": p.failed, "buttons": sim.taken.size(), "checkpoints": sim.checkpoint + 1, "deaths": sim.deaths}
