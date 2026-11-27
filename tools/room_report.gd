extends SceneTree
## Content report: every room played by its reference route through the real
## simulation (blueprint T06: each room has a valid completion path) - with
## no tools, and again with both tools - counting the buttons and cheese
## flags it passes. Then each room's puzzle is checked to be needed: without
## pushing the pencil (or the sugar cube) the route fails.
##   godot --headless --path . --script res://tools/room_report.gd
## Writes docs/room_report.txt.

var _out: PackedStringArray = []


func _initialize() -> void:
	GameData.load_all()
	var tn: Dictionary = GameData.db()["tuning"]
	var ok := true
	_say("Borrowed Bravery content report: every room, played by its reference route.")
	_say("")
	for room in GameData.rooms():
		var a := Pilot.run(RoomSim.new(tn, room, GameData.tile()), room["solution"])
		var b := Pilot.run(RoomSim.new(tn, room, GameData.tile(), {"shield": true, "glider": true}), room["solution"])
		var sim := RoomSim.new(tn, room, GameData.tile())
		# the puzzle is needed: the same route with every action removed must fail
		var no_act: Array = []
		for s in room["solution"]:
			if str(s[0]) != "act":
				no_act.append(s)
		var c := Pilot.run(RoomSim.new(tn, room, GameData.tile()), no_act, 60.0)
		var good := bool(a["ok"]) and bool(b["ok"]) and int(a["buttons"]) == sim.buttons.size() and int(a["checkpoints"]) == sim.checkpoints.size() and not bool(c["ok"])
		if not good:
			ok = false
		_say("  %-12s %s  finished in %.1f s; buttons %d of %d; cheese flags %d of %d; with both tools: %s; without the puzzle: %s%s" % [
			str(room["name"]), "OK  " if good else "FAIL", float(a["time"]), int(a["buttons"]), sim.buttons.size(), int(a["checkpoints"]), sim.checkpoints.size(),
			"finished" if bool(b["ok"]) else "FAILED (%s)" % str(b["failed"]), "blocked" if not bool(c["ok"]) else "NOT blocked",
			"" if bool(a["ok"]) else "  <- %s" % str(a["failed"])])
	_say("")
	_say("RESULT: %s" % ("every room can be finished, collecting every button, and every puzzle is needed" if ok else "a room needs work"))
	var f := FileAccess.open("res://docs/room_report.txt", FileAccess.WRITE)
	f.store_string("\n".join(_out) + "\n")
	f.close()
	quit(0 if ok else 1)


func _say(line: String) -> void:
	_out.append(line)
	print(line)
