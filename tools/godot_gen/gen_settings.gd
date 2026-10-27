extends Node

func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e

func _action(name: String, keys: Array) -> void:
	var events: Array = []
	for k in keys:
		events.append(_key(k))
	ProjectSettings.set_setting("input/" + name, {"deadzone": 0.2, "events": events})

func _ready() -> void:
	_action("move_left", [KEY_LEFT, KEY_A])
	_action("move_right", [KEY_RIGHT, KEY_D])
	_action("move_up", [KEY_UP, KEY_W])
	_action("move_down", [KEY_DOWN, KEY_S])
	_action("interact", [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER])
	_action("ui_inventory", [KEY_I, KEY_TAB])
	ProjectSettings.set_setting("rendering/textures/canvas_textures/default_texture_filter", 0)
	ProjectSettings.set_setting("autoload/GameFlow", "*res://scripts/autoload/GameFlow.gd")
	ProjectSettings.set_setting("autoload/Dialog", "*res://scenes/ui/dialog_box.tscn")
	ProjectSettings.set_setting("autoload/Shop", "*res://scenes/ui/shop_ui.tscn")
	ProjectSettings.set_setting("application/run/main_scene", "uid://b0l46ye01hiw3")
	print("save: ", ProjectSettings.save())
	get_tree().quit()
