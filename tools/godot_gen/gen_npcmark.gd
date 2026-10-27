extends Node

func _ready() -> void:
	var path := "res://scenes/world/npc.tscn"
	var n: Node = load(path).instantiate()
	if n.get_node_or_null("QuestMark"):
		n.get_node("QuestMark").free()
	var mark := Sprite2D.new()
	mark.name = "QuestMark"
	mark.texture = load("res://assets/art/ui/quest_marks.png")
	mark.hframes = 3
	mark.position = Vector2(0, -34)
	mark.visible = false
	mark.z_index = 5
	n.add_child(mark)
	mark.owner = n
	var packed := PackedScene.new()
	assert(packed.pack(n) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	n.free()
	print("GEN MARK OK")
	get_tree().quit()
