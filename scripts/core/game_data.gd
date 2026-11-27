class_name GameData
extends RefCounted
## Loads the authored JSON content: the rooms and tuning.

static var _db: Dictionary = {}


static func load_all() -> void:
	_db = {"rooms": read_json("res://data/rooms.json"), "tuning": read_json("res://data/tuning.json")}


static func db() -> Dictionary:
	if _db.is_empty():
		load_all()
	return _db


static func rooms() -> Array:
	return db()["rooms"]["rooms"]


static func room(id: String) -> Dictionary:
	for r in rooms():
		if str(r["id"]) == id:
			return r
	return {}


static func tile() -> float:
	return float(db()["rooms"]["tile"])


static func read_json(path: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("GameData: %s is missing or not a JSON object" % path)
		return {}
	return parsed
