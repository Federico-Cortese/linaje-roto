extends Node

func _ready() -> void:
	var path := "res://scenes/combat/battle.tscn"
	var b: Node = load(path).instantiate()
	var bg: Sprite2D = b.get_node("BattleBackground")
	bg.texture = load("res://assets/art/battle/bg_forest.png")
	bg.position = Vector2(640, 360)
	bg.scale = Vector2(4, 4)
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
	var packed := PackedScene.new()
	assert(packed.pack(b) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	print("saved battle")
	b.free()
	get_tree().quit()
