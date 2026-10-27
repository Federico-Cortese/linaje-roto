extends Node

func _ready() -> void:
	_entry()
	_panel()
	_inventory()
	print("GEN QUESTS OK")
	get_tree().quit()

func _u(n: Node) -> Node:
	n.unique_name_in_owner = true
	return n

func _label(name: String, text: String, variation: StringName = &"", size: int = 0) -> Label:
	var l := Label.new()
	l.name = name
	l.text = text
	l.theme_type_variation = variation
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l

func _own(root: Node, node: Node = null) -> void:
	if node == null:
		node = root
	for child in node.get_children():
		if child.owner == null:
			child.owner = root
		if child.scene_file_path == "":
			_own(root, child)

func _save(root: Node, path: String) -> void:
	_own(root)
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else -1
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	root.free()

func _entry() -> void:
	var btn := Button.new()
	btn.name = "QuestEntry"
	btn.custom_minimum_size = Vector2(0, 58)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.theme_type_variation = &"BtnItem"
	btn.set_script(load("res://scripts/ui/components/QuestEntry.gd"))
	var m := MarginContainer.new()
	m.name = "Margin"
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 10)
	btn.add_child(m)
	var v := VBoxContainer.new()
	v.name = "Texts"
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	m.add_child(v)
	for l in [_label("QuestName", "Misión", &"", 16), _label("SubLabel", "", &"LabelSoft", 12)]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(_u(l))
	var frame := Panel.new()
	frame.name = "SelectedFrame"
	frame.visible = false
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.theme_type_variation = &"PanelFrameSelected"
	btn.add_child(_u(frame))
	_save(btn, "res://scenes/ui/components/quest_entry.tscn")

func _card(name: String) -> PanelContainer:
	var c := PanelContainer.new()
	c.name = name
	c.theme_type_variation = &"PanelCard"
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

func _panel() -> void:
	var root := HBoxContainer.new()
	root.name = "QuestPanel"
	root.add_theme_constant_override("separation", 12)
	root.set_script(load("res://scripts/ui/QuestPanel.gd"))
	var left := _card("ListCard")
	root.add_child(left)
	var lv := VBoxContainer.new()
	lv.name = "VBox"
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	var filters := HBoxContainer.new()
	filters.name = "FilterBox"
	filters.add_theme_constant_override("separation", 6)
	lv.add_child(_u(filters))
	for t in ["En curso", "Para reclamar", "Completadas"]:
		var b := Button.new()
		b.name = "Btn" + t.replace(" ", "")
		b.text = t
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.theme_type_variation = &"BtnItem"
		b.add_theme_font_size_override("font_size", 15)
		filters.add_child(b)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lv.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(_u(list))
	var empty := _label("EmptyLabel", "", &"LabelSoft", 15)
	empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_u(empty))

	var right := _card("DetailCard")
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.name = "VBox"
	rv.add_theme_constant_override("separation", 10)
	right.add_child(rv)
	rv.add_child(_u(_label("QuestName", "", &"LabelGold", 22)))
	rv.add_child(_u(_label("QuestGiver", "", &"LabelSoft", 14)))
	var desc := _label("QuestDesc", "", &"", 16)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_u(desc))
	rv.add_child(_u(_label("QuestGoal", "", &"", 16)))
	var bar := ProgressBar.new()
	bar.name = "GoalBar"
	bar.theme_type_variation = &"BarXP"
	bar.custom_minimum_size = Vector2(0, 12)
	bar.show_percentage = false
	rv.add_child(_u(bar))
	var reward := _label("QuestReward", "", &"LabelGold", 15)
	reward.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_u(reward))
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(spacer)
	var state := _label("QuestState", "", &"LabelSoft", 15)
	state.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_u(state))
	_save(root, "res://scenes/ui/quest_panel.tscn")

func _inventory() -> void:
	var path := "res://scenes/ui/inventory_ui.tscn"
	var inv: Node = load(path).instantiate()
	var tabs: Node = inv.get_node("%Tabs")
	if tabs.get_node_or_null("Misiones"):
		tabs.get_node("Misiones").free()
	var panel: Node = load("res://scenes/ui/quest_panel.tscn").instantiate()
	panel.name = "Misiones"
	tabs.add_child(panel)
	panel.owner = inv
	panel.unique_name_in_owner = true
	var packed := PackedScene.new()
	assert(packed.pack(inv) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	inv.free()
