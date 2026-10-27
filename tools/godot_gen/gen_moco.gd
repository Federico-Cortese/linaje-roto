extends Node

func _ready() -> void:
	var n := Node2D.new()
	n.name = "Moco"
	n.set_script(load("res://scripts/world/MocoFollower.gd"))
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load("res://assets/art/characters/moco_frames.tres")
	spr.animation = &"idle"
	spr.offset = Vector2(0, -7)
	n.add_child(spr)
	spr.owner = n
	_save(n, "res://scenes/world/moco_follower.tscn")

	var a := Area2D.new()
	a.name = "MocoTrigger"
	a.set_script(load("res://scripts/world/MocoTrigger.gd"))
	var c := CollisionShape2D.new()
	c.name = "CollisionShape2D"
	a.add_child(c)
	c.owner = a
	_save(a, "res://scenes/world/moco_trigger.tscn")

	# Etiquetas de estados en el combate
	var path := "res://scenes/combat/battle.tscn"
	var b: Node = load(path).instantiate()
	var ui: Node = b.get_node("UILayer")
	for spec in [["EnemyStatusLabel", Rect2(640, 258, 520, 26)], ["PlayerStatusLabel", Rect2(18, 548, 420, 26)]]:
		if ui.get_node_or_null(spec[0]):
			ui.get_node(spec[0]).free()
		var l := Label.new()
		l.name = spec[0]
		l.position = spec[1].position
		l.size = spec[1].size
		l.theme_type_variation = &"LabelGold"
		l.add_theme_font_size_override("font_size", 15)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if spec[0] == "EnemyStatusLabel" else HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(l)
		l.owner = b
	var packed := PackedScene.new()
	assert(packed.pack(b) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	ResourceSaver.set_uid(path, uid)
	b.free()
	print("GEN MOCO OK")
	get_tree().quit()

func _save(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else -1
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	root.free()
