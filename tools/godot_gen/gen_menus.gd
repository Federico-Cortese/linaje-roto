extends Node

# Generador: arma las escenas del inventario unificado y las guarda como .tscn editables.

const SLOTS := ["main_hand", "off_hand", "head", "chest", "legs", "feet", "accessory_1", "accessory_2"]

func _ready() -> void:
	_make_equip_slot_card()
	_make_equip_option()
	_split_skill_menu()
	_make_equipment_panel()
	_build_inventory()
	print("GEN OK")
	get_tree().quit()

func _own(root: Node, node: Node = null) -> void:
	# Asigna owner = root a todo lo que no pertenece a una sub-escena instanciada
	if node == null:
		node = root
	for child in node.get_children():
		if child.owner == null or child.owner == node and node != root and node.scene_file_path == "":
			child.owner = root
		elif child.owner != root and not _is_inside_instance(child, root):
			child.owner = root
		_own(root, child)

func _is_inside_instance(n: Node, root: Node) -> bool:
	var p := n.get_parent()
	while p and p != root:
		if p.scene_file_path != "":
			return true
		p = p.get_parent()
	return false

func _save(root: Node, path: String) -> void:
	var packed := PackedScene.new()
	var err := packed.pack(root)
	assert(err == OK, "pack " + path)
	var old_uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else -1
	err = ResourceSaver.save(packed, path)
	assert(err == OK, "save " + path)
	if old_uid != -1:
		ResourceSaver.set_uid(path, old_uid)
	print("saved ", path)

func _uniq(n: Node) -> Node:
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

func _frame() -> Panel:
	var f := Panel.new()
	f.name = "SelectedFrame"
	f.visible = false
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.theme_type_variation = &"PanelFrameSelected"
	return _uniq(f)

func _icon(size: int) -> TextureRect:
	var t := TextureRect.new()
	t.name = "ItemIcon"
	t.custom_minimum_size = Vector2(size, size)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return _uniq(t)

func _row_content(btn: Button, icon_size: int, top: Label, bottom: Label) -> void:
	var margin := MarginContainer.new()
	margin.name = "Margin"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	btn.add_child(margin)
	var hbox := HBoxContainer.new()
	hbox.name = "HBox"
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 10)
	margin.add_child(hbox)
	hbox.add_child(_icon(icon_size))
	var vbox := VBoxContainer.new()
	vbox.name = "Texts"
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 0)
	hbox.add_child(vbox)
	for l in [top, bottom]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		vbox.add_child(_uniq(l))
	btn.add_child(_frame())

func _make_equip_slot_card() -> void:
	var btn := Button.new()
	btn.name = "EquipSlotCard"
	btn.custom_minimum_size = Vector2(0, 68)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.theme_type_variation = &"BtnSlotEmpty"
	btn.set_script(load("res://scripts/ui/components/EquipSlotCard.gd"))
	_row_content(btn, 48, _label("SlotName", "Espacio", &"LabelSoft", 12), _label("ItemName", "Vacío", &"", 15))
	_own(btn)
	_save(btn, "res://scenes/ui/components/equip_slot_card.tscn")
	btn.free()

func _make_equip_option() -> void:
	var btn := Button.new()
	btn.name = "EquipOption"
	btn.custom_minimum_size = Vector2(0, 58)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.theme_type_variation = &"BtnItem"
	btn.set_script(load("res://scripts/ui/components/EquipOption.gd"))
	_row_content(btn, 40, _label("ItemName", "Objeto", &"", 15), _label("DiffLabel", "+0", &"LabelSoft", 12))
	_own(btn)
	_save(btn, "res://scenes/ui/components/equip_option.tscn")
	btn.free()

func _reown(node: Node, new_owner: Node, old_owner: Node) -> void:
	for child in node.get_children():
		if child.owner == old_owner or child.owner == null:
			child.owner = new_owner
		_reown(child, new_owner, old_owner)

func _split_skill_menu() -> void:
	var menu: Node = load("res://scenes/ui/skill_tree_menu.tscn").instantiate()
	var tabs: Node = menu.get_node("Root/Panel/VBox/Tabs")
	var arbol: Control = tabs.get_node("Arbol")
	var evo: Control = tabs.get_node("Evolucion")
	var dialog: Node = menu.get_node("ConfirmDialog")

	tabs.remove_child(arbol)
	arbol.name = "SkillTreePanel"
	arbol.set_script(load("res://scripts/ui/SkillTreePanel.gd"))
	_reown(arbol, arbol, menu)
	_save(arbol, "res://scenes/ui/skill_tree_panel.tscn")

	tabs.remove_child(evo)
	menu.remove_child(dialog)
	evo.add_child(dialog)
	evo.name = "EvolutionPanel"
	evo.set_script(load("res://scripts/ui/EvolutionPanel.gd"))
	_reown(evo, evo, menu)
	dialog.unique_name_in_owner = true
	_save(evo, "res://scenes/ui/evolution_panel.tscn")
	menu.free()
	arbol.free()
	evo.free()

func _card(name: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = name
	card.theme_type_variation = &"PanelCard"
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return card

func _make_equipment_panel() -> void:
	var root := HBoxContainer.new()
	root.name = "EquipmentPanel"
	root.add_theme_constant_override("separation", 12)
	root.set_script(load("res://scripts/ui/EquipmentPanel.gd"))

	# Izquierda: lo puesto
	var left := _card("WornCard")
	root.add_child(left)
	var lv := VBoxContainer.new()
	lv.name = "VBox"
	lv.add_theme_constant_override("separation", 8)
	left.add_child(lv)
	lv.add_child(_label("WornTitle", "Equipo puesto", &"LabelSoft"))
	lv.add_child(_uniq(_label("GearSummary", "Ataque 0 · Defensa 0", &"LabelGold", 14)))
	var grid := GridContainer.new()
	grid.name = "SlotGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	lv.add_child(_uniq(grid))
	var card_scene: PackedScene = load("res://scenes/ui/components/equip_slot_card.tscn")
	for slot in SLOTS:
		var c := card_scene.instantiate()
		c.name = "Slot_" + slot
		c.slot_id = slot
		grid.add_child(c)

	# Derecha: opciones + detalle
	var right := _card("OptionsCard")
	root.add_child(right)
	var rv := VBoxContainer.new()
	rv.name = "VBox"
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)
	rv.add_child(_uniq(_label("OptionsTitle", "Para mano derecha", &"LabelSoft")))
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rv.add_child(scroll)
	var list := VBoxContainer.new()
	list.name = "OptionList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(_uniq(list))
	var details := PanelContainer.new()
	details.name = "DetailsPanel"
	details.theme_type_variation = &"PanelDetails"
	details.custom_minimum_size = Vector2(0, 130)
	rv.add_child(details)
	var dv := VBoxContainer.new()
	dv.name = "VBox"
	details.add_child(dv)
	dv.add_child(_uniq(_label("GearName", "", &"LabelGold")))
	var desc := _label("GearDesc", "", &"", 14)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_uniq(desc))
	dv.add_child(_uniq(_label("GearMessage", "", &"LabelMissing", 13)))
	var actions := HBoxContainer.new()
	actions.name = "Actions"
	actions.alignment = BoxContainer.ALIGNMENT_END
	actions.add_theme_constant_override("separation", 8)
	dv.add_child(actions)
	for spec in [["BtnUnequip", "Quitar", &"BtnFlee"], ["BtnEquip", "Equipar", &"BtnSave"]]:
		var b := Button.new()
		b.name = spec[0]
		b.text = spec[1]
		b.theme_type_variation = spec[2]
		b.custom_minimum_size = Vector2(140, 44)
		actions.add_child(_uniq(b))
	_own(root)
	_save(root, "res://scenes/ui/equipment_panel.tscn")
	root.free()

func _build_inventory() -> void:
	var inv: Node = load("res://scenes/ui/inventory_ui.tscn").instantiate()
	var vbox: Node = inv.get_node("Root/Panel/VBox")
	var body: Control = vbox.get_node("Body")
	var tabs := TabContainer.new()
	tabs.name = "Tabs"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.unique_name_in_owner = true
	vbox.add_child(tabs)
	vbox.remove_child(body)
	body.name = "Personaje"
	tabs.add_child(body)
	for spec in [["res://scenes/ui/equipment_panel.tscn", "Equipo"], ["res://scenes/ui/skill_tree_panel.tscn", "Habilidades"], ["res://scenes/ui/evolution_panel.tscn", "Evolucion"]]:
		var panel: Node = load(spec[0]).instantiate()
		panel.name = spec[1]
		panel.unique_name_in_owner = true
		tabs.add_child(panel)
	tabs.owner = inv
	for child in tabs.get_children():
		child.owner = inv
	_reown(body, inv, null)
	_save(inv, "res://scenes/ui/inventory_ui.tscn")
	inv.free()
