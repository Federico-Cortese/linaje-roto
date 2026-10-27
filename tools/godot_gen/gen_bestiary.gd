extends Node

func _ready() -> void:
	_entry()
	_item_menu()
	_panel()
	_inventory()
	_battle()
	print("GEN BESTIARY OK")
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
	print("saved ", path)
	root.free()

func _entry() -> void:
	var btn := Button.new()
	btn.name = "BestiaryEntry"
	btn.custom_minimum_size = Vector2(0, 64)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.theme_type_variation = &"BtnItem"
	btn.set_script(load("res://scripts/ui/components/BestiaryEntry.gd"))
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	btn.add_child(margin)
	var h := HBoxContainer.new()
	h.name = "HBox"
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 10)
	margin.add_child(h)
	var icon := TextureRect.new()
	icon.name = "ItemIcon"
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_u(icon))
	var v := VBoxContainer.new()
	v.name = "Texts"
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	h.add_child(v)
	for l in [_label("ItemName", "???", &"", 16), _label("DiffLabel", "", &"LabelSoft", 12)]:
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
	_save(btn, "res://scenes/ui/components/bestiary_entry.tscn")

func _item_menu() -> void:
	var p := PanelContainer.new()
	p.name = "BattleItemMenu"
	p.theme_type_variation = &"PanelMain"
	p.set_script(load("res://scripts/ui/BattleItemMenu.gd"))
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -230
	p.offset_right = 230
	p.offset_top = 90
	p.offset_bottom = 560
	var v := VBoxContainer.new()
	v.name = "VBox"
	v.add_theme_constant_override("separation", 8)
	p.add_child(v)
	v.add_child(_label("Title", "Objetos", &"LabelTitle"))
	v.add_child(_label("Hint", "Usar un objeto gasta tu turno.", &"LabelSoft", 14))
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(_u(list))
	var empty := _label("EmptyLabel", "No tenés pociones ni consumibles.", &"LabelSoft", 15)
	empty.visible = false
	v.add_child(_u(empty))
	var back := Button.new()
	back.name = "BtnBack"
	back.text = "Volver"
	back.theme_type_variation = &"BtnFlee"
	back.custom_minimum_size = Vector2(0, 52)
	back.add_theme_font_size_override("font_size", 18)
	v.add_child(_u(back))
	_save(p, "res://scenes/ui/battle_item_menu.tscn")

func _card(name: String) -> PanelContainer:
	var c := PanelContainer.new()
	c.name = name
	c.theme_type_variation = &"PanelCard"
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c

func _panel() -> void:
	var root := HBoxContainer.new()
	root.name = "BestiaryPanel"
	root.add_theme_constant_override("separation", 12)
	root.set_script(load("res://scripts/ui/BestiaryPanel.gd"))
	var left := _card("ListCard")
	root.add_child(left)
	var lv := VBoxContainer.new()
	lv.name = "VBox"
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	lv.add_child(_u(_label("TitleLabel", "Bestiario", &"LabelSoft")))
	var bonus := _label("BonusLabel", "", &"LabelGold", 14)
	bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(_u(bonus))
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

	var right := _card("DetailCard")
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.name = "VBox"
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)
	var frame := PanelContainer.new()
	frame.name = "PortraitFrame"
	frame.theme_type_variation = &"PanelInset"
	frame.custom_minimum_size = Vector2(0, 170)
	rv.add_child(frame)
	var pic := TextureRect.new()
	pic.name = "Portrait"
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	frame.add_child(_u(pic))
	rv.add_child(_u(_label("EnemyName", "", &"LabelGold", 22)))
	rv.add_child(_u(_label("EnemyInfo", "", &"LabelSoft", 14)))
	var desc := _label("EnemyDesc", "", &"", 15)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_u(desc))
	var stats := _label("EnemyStats", "", &"", 14)
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_u(stats))
	var spacer := Control.new()
	spacer.name = "Spacer"
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(spacer)
	var bar := ProgressBar.new()
	bar.name = "MasteryBar"
	bar.theme_type_variation = &"BarXP"
	bar.custom_minimum_size = Vector2(0, 12)
	bar.show_percentage = false
	rv.add_child(_u(bar))
	var ml := _label("MasteryLabel", "", &"LabelSoft", 14)
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_u(ml))
	_save(root, "res://scenes/ui/bestiary_panel.tscn")

func _inventory() -> void:
	var path := "res://scenes/ui/inventory_ui.tscn"
	var inv: Node = load(path).instantiate()
	var tabs: Node = inv.get_node("%Tabs")
	if tabs.get_node_or_null("Bestiario"):
		tabs.get_node("Bestiario").free()
	var panel: Node = load("res://scenes/ui/bestiary_panel.tscn").instantiate()
	panel.name = "Bestiario"
	tabs.add_child(panel)
	panel.owner = inv
	panel.unique_name_in_owner = true
	var packed := PackedScene.new()
	assert(packed.pack(inv) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	ResourceSaver.set_uid(path, uid)
	print("saved inventory")
	inv.free()

func _battle() -> void:
	var path := "res://scenes/combat/battle.tscn"
	var b: Node = load(path).instantiate()
	var ui: Node = b.get_node("UILayer")
	if ui.get_node_or_null("ItemMenu"):
		ui.get_node("ItemMenu").free()
	var menu: Node = load("res://scenes/ui/battle_item_menu.tscn").instantiate()
	menu.name = "ItemMenu"
	ui.add_child(menu)
	menu.owner = b
	var packed := PackedScene.new()
	assert(packed.pack(b) == OK)
	var uid := ResourceLoader.get_resource_uid(path)
	assert(ResourceSaver.save(packed, path) == OK)
	ResourceSaver.set_uid(path, uid)
	print("saved battle")
	b.free()
