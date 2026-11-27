extends Node
## Boot: load content and the save file, configure the UI kit, start the flow.

const HOW_TO_PLAY := "Sir Crumb is a mouse knight on a quest across a gigantic house.\n\nLeft thumb: the two arrows walk left and right. Right thumb: the big button jumps (hold it for a higher jump), the smaller one pushes things - a pencil to knock a ruler into a bridge or pop a drawer open, or a sugar cube one step along.\n\nA jump pressed just before landing, or just after running off an edge, still counts.\n\nCats see as far as the ring around them. When a cat spots you, the ring turns red and fills - get out of it, or hide in a teacup or behind an inkpot, before it pounces.\n\nTouch a cheese flag to save your place: if you fall or get caught, you come back to the last one, with every pencil and sugar cube back where it started. Buttons you find are yours for good. Every cheese flag also gives a craft piece for the craft shelf.\n\nWith a keyboard: arrows or A and D to walk, Space or W to jump, E or X to push."


func _ready() -> void:
	GameData.load_all()
	Save.setup(Progress.DEFAULTS, Progress.SAVE_VERSION, Callable(), Progress.sanitize)
	var body: FontFile = load("res://assets/fonts/Nunito-Variable.ttf")
	var display: FontFile = load("res://assets/fonts/Fredoka-Variable.ttf")
	UI.configure(Pal.ui(), UI.weight(body, 600), UI.weight(body, 800), UI.weight(display, 600), 18.0)
	UI.text_scale = 1.15 if bool(Save.setting("large_text", false)) else 1.0
	App.start(self, {
		"screens": {
			"home": load("res://scenes/home.tscn"),
			"rooms": load("res://scenes/rooms.tscn"),
			"play": load("res://scenes/play.tscn"),
			"craft": load("res://scenes/craft.tscn"),
			"recap": load("res://scenes/recap.tscn"),
		},
		"first": "home",
		"bg": Pal.NIGHT,
		"pause_modal": _pause_modal,
		"how_to_play": _how_to_play,
		"extra_toggles": [{"label": "Larger controls", "key": "big_controls", "icon": "hand"}],
		"version": "Borrowed Bravery %s" % str(ProjectSettings.get_setting("application/config/version", "1.0.0")),
		"credits": "Borrowed Bravery\nGame design, story, code, art and sound are original to this project.\n\nFonts: Nunito and Fredoka, used under the SIL Open Font License 1.1.",
	})


func _how_to_play() -> void:
	App.push_modal(Panels.text_modal("How to play", HOW_TO_PLAY))


func _pause_modal() -> KitModal:
	var m := KitModal.new("Paused", true, 380.0)
	m.add_button("Resume", "primary", "resume", Callable(), "play")
	if App.current != null and App.current.has_method("restart_room"):
		m.add_action("Restart the room", "secondary", func() -> void:
			var sure: bool = await App.confirm("Restart the room?", "Back to the start of the room. Buttons and craft pieces you found are kept.", "Restart", "Keep going")
			if sure:
				App.resume()
				App.current.call("restart_room"), "retry", "Restart")
	m.add_action("Settings", "secondary", func() -> void: Panels.open_settings(), "gear")
	m.add_action("Back to the rooms", "ghost", func() -> void:
		if App.current != null and App.current.has_method("leave_to_rooms"):
			App.current.call("leave_to_rooms")
		else:
			App.go("rooms", {}), "home", "PauseRooms")
	return m
