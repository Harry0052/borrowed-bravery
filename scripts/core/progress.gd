class_name Progress
extends RefCounted
## SaveV1: what Borrowed Bravery keeps between sessions - rooms finished, the
## cheese flags ever reached, buttons found, tools crafted, the best time in
## each room, and the run in progress (its room and last cheese flag:
## blueprint T04).

const SAVE_VERSION := 1

const DEFAULTS := {
	"settings": {},
	# empty on purpose: the save store keeps an empty-default dictionary whole, and House.repair()
	# checks every field of it (a listed key here would make the store drop every unlisted one)
	"house": {},
}


static func sanitize(d: Dictionary) -> void:
	if typeof(d.get("house")) != TYPE_DICTIONARY:
		d["house"] = {}
	var h := House.new(GameData.db(), d["house"])
	if typeof(d.get("completed_level_ids")) == TYPE_ARRAY:
		for id in h.s["done"]:
			if not (d["completed_level_ids"] as Array).has(str(id)):
				(d["completed_level_ids"] as Array).append(str(id))
	if typeof(d.get("unlocked_content_ids")) == TYPE_ARRAY:
		for id in (h.s["tools"] as Array) + (h.s["buttons"] as Array):
			if not (d["unlocked_content_ids"] as Array).has(str(id)):
				(d["unlocked_content_ids"] as Array).append(str(id))


static func house(d: Dictionary) -> House:
	return House.new(GameData.db(), d["house"])


static func has_played(d: Dictionary) -> bool:
	var h := house(d)
	return not (h.s["done"] as Array).is_empty() or not (h.s["run"] as Dictionary).is_empty() or not (h.s["flags"] as Array).is_empty()
