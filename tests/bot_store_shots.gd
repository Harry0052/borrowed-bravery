extends Bot
## Captures the store-listing screenshots at full device resolution (landscape).
##   tools/run_bot.sh bot_store_shots.gd store/screenshots 932x430
## (Helpers here must not be named _start or _finish: those belong to Bot.)

const SIZE := Vector2i(2796, 1290)


func _sim() -> RoomSim:
	return App.current.get("sim")


func _enter_room(id: String) -> void:
	App.go("play", {"room": id})
	await wait_screen("play")
	if await wait_for("StoryModal", 1.5) != null:
		await tap_node("OkButton")
	await wait(0.4)


func run() -> void:
	await wait_state("HOME")
	await wait(1.5)
	await shot_hires("01_a_mouse_knight", SIZE)
	Save.data["tutorial_complete"] = true
	App.go("play", {"room": "bedroom"})
	await wait_screen("play")
	await wait_for("StoryModal")
	await wait(0.8)
	await shot_hires("02_a_quest_begins", SIZE)
	await tap_node("OkButton")
	await wait(0.4)
	App.current.call("start_autoplay")
	# the pencil, the instant the ruler swings down
	await wait_until(func() -> bool: return float(_sim().tilt.get("a", 0.0)) > 0.55, 30.0)
	await shot_hires("03_a_pencil_and_a_ruler", SIZE)
	# the cat and its ring, from the teacup
	await wait_until(func() -> bool: return _sim().hidden and _sim().cat_distance(0) < _sim().cat_radius(0) * 1.3, 40.0)
	await wait(0.2)
	await shot_hires("04_hide_from_the_cat", SIZE)
	await wait_screen("recap", 40.0)
	await wait(0.8)
	await shot_hires("05_a_friend_in_the_walls", SIZE)
	# the study: a sugar cube for a staircase
	await _enter_room("study")
	App.current.call("start_autoplay")
	await wait_until(func() -> bool: return _sim().pos.y < 9 * 32 + 1 and _sim().pos.x < 11 * 32, 20.0)
	await wait(0.3)
	await shot_hires("06_sugar_cube_stairs", SIZE)
	await wait_screen("recap", 60.0)
	# the kitchen: Duchess wakes
	await _enter_room("kitchen")
	App.current.call("start_autoplay")
	# Duchess close behind, her reach on screen: at the pencil, where Sir Crumb has to stop
	await wait_until(func() -> bool: return str(_sim().cats[0]["mode"]) == "chase" and float(_sim().cats[0]["x"]) > _sim().pos.x - 300.0, 20.0)
	await shot_hires("07_duchess_is_awake", SIZE)
	await wait_screen("recap", 60.0)
	var h := Progress.house(Save.data)
	h.craft("shield")
	Save.flush()
	App.go("craft", {})
	await wait_screen("craft")
	await wait(0.8)
	await shot_hires("08_craft_tiny_tools", SIZE)
