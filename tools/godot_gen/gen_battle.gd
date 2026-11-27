extends Node

func _ready() -> void:
	var path := "res://scenes/combat/battle.tscn"
	var b: Node = load(path).instantiate()
	var bg: Sprite2D = b.get_node("BattleBackground")
	bg.texture = load("res://assets/art/battle/bg_forest.png")
	bg.position = Vector2(640, 360)
	bg.scale = Vector2(4, 4)
	bg.set_script(load("res://scripts/BattleBackground.gd"))  # pasa sola a la hoja bg_*_anim.png si existe
	var pm: Node2D = b.get_node("PlayerMarker")
	pm.position = Vector2(330, 520)
	pm.scale = Vector2(4, 4)
	var ps: AnimatedSprite2D = b.get_node("PlayerMarker/PlayerSprite")
	ps.sprite_frames = load("res://assets/art/battle/player_battle_sword_frames.tres")
	ps.animation = &"idle"
	ps.position = Vector2.ZERO
	ps.scale = Vector2.ONE
	ps.offset = Vector2(0, -14)
	var em: Node2D = b.get_node("EnemyMarker")
	em.position = Vector2(900, 520)
	em.scale = Vector2(4, 4)
	var es: AnimatedSprite2D = b.get_node("EnemyMarker/EnemySprite")
	es.position = Vector2.ZERO
	es.sprite_frames = SpriteFrames.new()
	es.animation = &"default"
	es.set_script(load("res://scripts/EnemySprite.gd"))  # pasa sola a la tira enemy_*_anim.png si existe
	var name_label: Label = b.get_node("UILayer/EnemyNameLabel")
	name_label.add_theme_constant_override("outline_size", 8)
	name_label.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	var bar: Control = b.get_node("EnemyMarker/EnemyHealthBar")
	bar.set_anchors_preset(Control.PRESET_TOP_LEFT)
	bar.position = Vector2(-16, -30)
	bar.size = Vector2(32, 4)
	var portrait: TextureRect = b.get_node("UILayer/PlayerHUD/Portrait")
	portrait.texture = load("res://assets/art/battle/portrait.png")
	var fx: Node2D = b.get_node_or_null("FX")
	if fx == null:
		fx = Node2D.new()
		fx.name = "FX"
		b.add_child(fx)
		b.move_child(fx, b.get_node("UILayer").get_index())
		fx.owner = b
	fx.set_script(load("res://scripts/combat/BattleFX.gd"))
	fx.camera = b.get_node("Camera2D")
	_hero_nodes(b)
	var packed := PackedScene.new()
	assert(packed.pack(b) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	print("saved battle")
	b.free()
	get_tree().quit()


# Nodos para las ultis y las cinemáticas del Héroe
func _add(parent: Node, node: Node, owner_node: Node) -> Node:
	var old := parent.get_node_or_null(NodePath(node.name))
	if old:
		old.free()
	parent.add_child(node)
	node.owner = owner_node
	return node

func _hero_nodes(b: Node) -> void:
	var ring: Control = b.get_node("UILayer/ActionRing")
	var ulti := Button.new()
	ulti.name = "BtnUlti"
	ulti.text = "Ulti"
	ulti.theme_type_variation = &"BtnGold"
	ulti.add_theme_font_size_override("font_size", 22)
	_add(ring, ulti, b)
	# aura de luz detrás del jugador
	var pm: Node2D = b.get_node("PlayerMarker")
	var aura := AnimatedSprite2D.new()
	aura.name = "HeroAura"
	aura.sprite_frames = load("res://assets/art/fx/hero_aura_frames.tres")
	aura.animation = &"idle"
	aura.offset = Vector2(0, -14)
	aura.scale = Vector2(1.3, 1.3)
	aura.visible = false
	aura.show_behind_parent = true
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	aura.material = mat
	_add(pm, aura, b)
	pm.move_child(aura, 0)
	# Moco, para la cinemática
	var moco := AnimatedSprite2D.new()
	moco.name = "MocoSprite"
	moco.sprite_frames = load("res://assets/art/characters/moco_frames.tres")
	moco.animation = &"idle"
	moco.position = Vector2(230, 540)
	moco.scale = Vector2(4, 4)
	moco.visible = false
	_add(b, moco, b)
	# Excalibur: la empuñadura es el punto de giro
	var sword := Sprite2D.new()
	sword.name = "Excalibur"
	sword.texture = load("res://assets/art/fx/excalibur.png")
	sword.centered = false
	sword.offset = Vector2(-14, -128)
	sword.visible = false
	sword.z_index = 6
	var smat := CanvasItemMaterial.new()
	smat.blend_mode = CanvasItemMaterial.BLEND_MODE_MIX
	sword.material = smat
	_add(b, sword, b)
	# capas de pantalla: oscuridad y destello
	var ui: CanvasLayer = b.get_node("UILayer")
	# la oscuridad va detrás de los personajes (oscurece solo el fondo)
	if ui.get_node_or_null("CinemaOverlay"):
		ui.get_node("CinemaOverlay").free()
	var dark := ColorRect.new()
	dark.name = "CinemaOverlay"
	dark.color = Color(0, 0, 0, 0)
	dark.position = Vector2(-400, -400)
	dark.size = Vector2(2080, 1520)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(b, dark, b)
	b.move_child(dark, b.get_node("BattleBackground").get_index() + 1)
	var flash := ColorRect.new()
	flash.name = "FlashOverlay"
	flash.color = Color(1, 1, 1, 0)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_add(ui, flash, b)
