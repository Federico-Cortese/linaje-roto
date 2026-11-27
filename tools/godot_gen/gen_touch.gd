extends Node

# Agrega el joystick táctil (abajo a la izquierda) y los botones Hablar / Misión
# (abajo a la derecha) al HUD del jugador.

const UI := "res://assets/art/ui/"
const PIXEL := 3.0          # cada píxel del botón se ve de 3x3

func _ready() -> void:
	var path := "res://scenes/characters/player.tscn"
	var p: Node = load(path).instantiate()
	var hud: CanvasLayer = p.get_node("PlayerHUD")
	for old in ["TouchControls", "BtnQuest"]:
		if hud.get_node_or_null(old):
			hud.get_node(old).free()

	# --- botones de acción, abajo a la derecha ---
	var talk: Button = hud.get_node("BtnInteract")
	_bottom_right(talk, Vector2(230, 72), Vector2(24, 28))
	var quest := Button.new()
	quest.name = "BtnQuest"
	quest.text = "Misión"
	quest.theme_type_variation = &"BtnSave"
	quest.add_theme_font_size_override("font_size", 20)
	quest.custom_minimum_size = Vector2(230, 72)
	hud.add_child(quest)
	hud.move_child(quest, talk.get_index())
	quest.owner = p
	quest.unique_name_in_owner = true
	_bottom_right(quest, Vector2(230, 72), Vector2(24, 28 + 72 + 14))

	# --- joystick, abajo a la izquierda (scripts/ui/TouchJoystick.gd) ---
	var touch := Control.new()
	touch.name = "TouchControls"
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(touch)
	hud.move_child(touch, 0)
	touch.owner = p
	touch.unique_name_in_owner = true
	var joy := Control.new()
	joy.name = "Joystick"
	joy.set_anchors_preset(Control.PRESET_FULL_RECT)
	joy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joy.set_script(load("res://scripts/ui/TouchJoystick.gd"))
	touch.add_child(joy)
	joy.owner = p
	for spec in [["Base", "joystick_base.png", 48.0], ["Knob", "joystick_knob.png", 22.0]]:
		var t := TextureRect.new()
		t.name = spec[0]
		t.texture = load(UI + spec[1])
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_SCALE
		t.size = Vector2(spec[2], spec[2]) * PIXEL
		joy.add_child(t)
		t.owner = p

	var packed := PackedScene.new()
	assert(packed.pack(p) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	p.free()
	print("GEN TOUCH OK")
	get_tree().quit()

func _bottom_right(c: Control, size: Vector2, margin: Vector2) -> void:
	c.anchor_left = 1.0
	c.anchor_right = 1.0
	c.anchor_top = 1.0
	c.anchor_bottom = 1.0
	c.offset_right = -margin.x
	c.offset_left = -margin.x - size.x
	c.offset_bottom = -margin.y
	c.offset_top = -margin.y - size.y
