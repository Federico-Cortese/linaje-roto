extends Node

# Agrega la cruceta táctil (abajo a la izquierda) y los botones Hablar / Misión
# (abajo a la derecha) al HUD del jugador.

const UI := "res://assets/art/ui/"
const PIXEL := 3.0          # cada píxel del botón se ve de 3x3
const BTN := 24.0 * PIXEL   # 72 px por botón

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

	# --- cruceta, abajo a la izquierda ---
	var touch := Control.new()
	touch.name = "TouchControls"
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(touch)
	hud.move_child(touch, 0)
	touch.owner = p
	touch.unique_name_in_owner = true
	var pad := Control.new()
	pad.name = "DPad"
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.anchor_top = 1.0
	pad.anchor_bottom = 1.0
	var side := BTN * 3.0
	pad.offset_left = 28.0
	pad.offset_right = 28.0 + side
	pad.offset_top = -28.0 - side
	pad.offset_bottom = -28.0
	touch.add_child(pad)
	pad.owner = p
	var base := TextureRect.new()
	base.name = "Base"
	base.texture = load(UI + "dpad_base.png")
	base.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.stretch_mode = TextureRect.STRETCH_SCALE
	base.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base.position = Vector2(-12, -12)
	base.size = Vector2(side + 24, side + 24)
	pad.add_child(base)
	base.owner = p
	for spec in [["up", Vector2(1, 0)], ["left", Vector2(0, 1)], ["right", Vector2(2, 1)], ["down", Vector2(1, 2)]]:
		var b := TouchScreenButton.new()
		b.name = "Btn" + String(spec[0]).capitalize()
		b.texture_normal = load(UI + "dpad_%s.png" % spec[0])
		b.texture_pressed = load(UI + "dpad_%s_pressed.png" % spec[0])
		b.action = "move_" + spec[0]
		b.passby_press = true   # deslizando el dedo cambia de dirección sin levantarlo
		b.scale = Vector2(PIXEL, PIXEL)
		b.position = spec[1] * BTN
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		pad.add_child(b)
		b.owner = p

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
