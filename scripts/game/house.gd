class_name House
extends RefCounted
## Sir Crumb's progress through the house: rooms finished (each opens the
## next), the cheese flags ever reached (each gives one craft piece, once),
## lost buttons found (kept for good, even if he falls right after), tools
## crafted at the shelf, the story scenes seen - and the run in progress: the
## room, and the last cheese flag touched in it, so a run carries on from
## there after a restart (blueprint T04).

var db: Dictionary
var s: Dictionary
var events: Array[Dictionary] = []


func _init(p_db: Dictionary, state: Dictionary) -> void:
	db = p_db
	s = state
	repair()
	events.clear()


func rooms() -> Array:
	return db["rooms"]["rooms"]


func room_def(id: String) -> Dictionary:
	for r in rooms():
		if str(r["id"]) == id:
			return r
	return {}


func index_of(id: String) -> int:
	for i in rooms().size():
		if str(rooms()[i]["id"]) == id:
			return i
	return -1


func is_done(id: String) -> bool:
	return (s["done"] as Array).has(id)


func is_open(id: String) -> bool:
	var i := index_of(id)
	return i == 0 or (i > 0 and is_done(str(rooms()[i - 1]["id"])))


func next_room() -> String:
	for r in rooms():
		if not is_done(str(r["id"])):
			return str(r["id"])
	return ""


func finished() -> bool:
	return next_room().is_empty()


func tools() -> Array:
	return db["tuning"]["tools"]


func tool_def(id: String) -> Dictionary:
	for t in tools():
		if str(t["id"]) == id:
			return t
	return {}


func has_tool(id: String) -> bool:
	return (s["tools"] as Array).has(id)


func pieces() -> int:
	return (s["flags"] as Array).size() - int(s["spent"])


func buttons_in(room_id: String) -> int:
	var n := 0
	for b in s["buttons"]:
		if str(b).begins_with(room_id + "_"):
			n += 1
	return n


# ---- a run ------------------------------------------------------------------------------------------------
## Starts (or carries on) a room. A run already in this room keeps its cheese flag; any other is replaced.
func begin(room_id: String, fresh: bool = false) -> Dictionary:
	if not is_open(room_id):
		return {"ok": false, "why": "locked", "text": "Finish the room before it first."}
	if fresh or str(s["run"].get("room", "")) != room_id:
		s["run"] = {"room": room_id, "checkpoint": -1}
	return {"ok": true}


func run_room() -> String:
	return str(s["run"].get("room", ""))


func run_checkpoint() -> int:
	return int(s["run"].get("checkpoint", -1))


## The options a room's simulation starts with: tools owned, buttons already found, where the run stands.
func sim_options(room_id: String) -> Dictionary:
	return {"shield": has_tool("shield"), "glider": has_tool("glider"), "taken": (s["buttons"] as Array).duplicate(),
		"checkpoint": run_checkpoint() if run_room() == room_id else -1}


func make_sim(room_id: String) -> RoomSim:
	return RoomSim.new(db["tuning"], room_def(room_id), float(db["rooms"]["tile"]), sim_options(room_id))


## Banks what a room's simulation reports, as it happens. Returns what was new for the player.
func record(sim_event: Dictionary, room_id: String) -> Dictionary:
	var out := {}
	match str(sim_event["type"]):
		"checkpoint":
			if run_room() == room_id:
				s["run"]["checkpoint"] = maxi(run_checkpoint(), int(sim_event["index"]))
			var id := str(sim_event["id"])
			if not (s["flags"] as Array).has(id):
				(s["flags"] as Array).append(id)
				out["piece"] = true
				events.append({"type": "piece", "id": id})
		"button":
			var id := str(sim_event["id"])
			if not (s["buttons"] as Array).has(id):
				(s["buttons"] as Array).append(id)
				out["button"] = true
	return out


## A room's exit reached: the room is done (once), the best kept, the run over. Returns the recap.
func complete(room_id: String, sim: RoomSim) -> Dictionary:
	var first := not is_done(room_id)
	if first:
		(s["done"] as Array).append(room_id)
	var best: Dictionary = s["best"].get(room_id, {})
	var improved := best.is_empty() or sim.time < float(best.get("time", INF))
	if improved:
		s["best"][room_id] = {"time": snappedf(sim.time, 0.1), "deaths": sim.deaths}
	if run_room() == room_id:
		s["run"] = {}
	events.append({"type": "room_done", "room": room_id, "first": first})
	return {"first": first, "time": sim.time, "deaths": sim.deaths, "buttons": buttons_in(room_id), "of": sim.buttons.size(), "best": improved}


func abandon() -> void:
	s["run"] = {}


# ---- the craft shelf -----------------------------------------------------------------------------------------
func craft(tool_id: String) -> Dictionary:
	var t := tool_def(tool_id)
	if t.is_empty():
		return {"ok": false, "why": "unknown", "text": ""}
	if has_tool(tool_id):
		return {"ok": false, "why": "owned", "text": "Sir Crumb already has the %s." % str(t["name"])}
	if pieces() < int(t["cost"]):
		return {"ok": false, "why": "pieces", "text": "The %s takes %d craft pieces; you have %d. Every cheese flag gives one." % [str(t["name"]), int(t["cost"]), pieces()]}
	s["spent"] = int(s["spent"]) + int(t["cost"])
	(s["tools"] as Array).append(tool_id)
	events.append({"type": "crafted", "tool": tool_id})
	return {"ok": true}


# ---- repair ----------------------------------------------------------------------------------------------------
func repair() -> void:
	var ids: Array = []
	var flag_ids: Array = []
	var button_ids: Array = []
	for r in rooms():
		ids.append(str(r["id"]))
		var rows: Array = r["rows"]
		for rr in rows.size():
			var line := str(rows[rr])
			for c in line.length():
				var ch := line.substr(c, 1)
				if ch == "C":
					flag_ids.append("%s_c%d" % [str(r["id"]), c])
				elif ch == "o":
					button_ids.append("%s_b%d_%d" % [str(r["id"]), c, rr])
	# rooms done: in order only (a room can't be done before the one that opens it)
	var done := _clean(s.get("done"), ids)
	var ordered: Array = []
	for id in ids:
		if done.has(id):
			ordered.append(id)
		else:
			break
	s["done"] = ordered
	s["flags"] = _clean(s.get("flags"), flag_ids)
	s["buttons"] = _clean(s.get("buttons"), button_ids)
	var tool_ids: Array = []
	for t in tools():
		tool_ids.append(str(t["id"]))
	s["tools"] = _clean(s.get("tools"), tool_ids)
	var cost := 0
	for t in s["tools"]:
		cost += int(tool_def(str(t))["cost"])
	# pieces spent are exactly the tools' costs, and never more than the flags reached
	s["spent"] = cost
	while int(s["spent"]) > (s["flags"] as Array).size() and not (s["tools"] as Array).is_empty():
		var last := str((s["tools"] as Array).pop_back())
		s["spent"] = int(s["spent"]) - int(tool_def(last)["cost"])
	var best: Dictionary = s["best"] if typeof(s.get("best")) == TYPE_DICTIONARY else {}
	for k in best.keys():
		var v: Variant = best[k]
		if not ordered.has(str(k)) or typeof(v) != TYPE_DICTIONARY or typeof(v.get("time")) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(v["time"])) or float(v["time"]) <= 0.0:
			best.erase(k)
		else:
			best[k] = {"time": float(v["time"]), "deaths": maxi(0, int(_num(v.get("deaths"), 0.0)))}
	s["best"] = best
	var run: Dictionary = s["run"] if typeof(s.get("run")) == TYPE_DICTIONARY else {}
	if not run.is_empty():
		var rid := str(run.get("room", ""))
		if not ids.has(rid) or not is_open(rid):
			run = {}
		else:
			var n := 0
			for line in room_def(rid)["rows"]:
				n += str(line).count("C")
			run = {"room": rid, "checkpoint": clampi(int(_num(run.get("checkpoint"), -1.0)), -1, n - 1)}
	s["run"] = run
	var scene_ids: Array = []
	for id in ids:
		scene_ids.append(str(id) + "_intro")
		scene_ids.append(str(id) + "_outro")
	s["told"] = _clean(s.get("told"), scene_ids)
	for k in s.keys():
		if not ["done", "flags", "buttons", "tools", "spent", "best", "run", "told"].has(k):
			s.erase(k)


static func _clean(v: Variant, known: Array) -> Array:
	var out: Array = v if typeof(v) == TYPE_ARRAY else []
	var seen := {}
	for item in out.duplicate():
		if typeof(item) != TYPE_STRING or not known.has(str(item)) or seen.has(str(item)):
			out.erase(item)
		else:
			seen[str(item)] = true
	return out


static func _num(v: Variant, fallback: float) -> float:
	if typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT:
		return float(v) if is_finite(float(v)) else fallback
	return fallback
