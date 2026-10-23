extends CanvasLayer

## Inventario y personaje (fuera de combate).
## Izquierda: nivel, vida/maná, atributos con reparto de puntos y estadísticas derivadas.
## Derecha: grilla de objetos + detalle del objeto seleccionado.
## La UI se arma por código con el mismo estilo que el menú de Habilidades.

const GRID_COLUMNS: int = 5
const STAT_ROWS: Array[Dictionary] = [
	{"id": "fuerza", "label": "Fuerza", "hint": "Vida, ataque y defensa", "color": Color("#d0583c")},
	{"id": "magia", "label": "Mente", "hint": "Maná y crítico", "color": Color("#4f7fe0")},
	{"id": "agilidad", "label": "Agilidad", "hint": "Evasión, crítico y defensa", "color": Color("#5fae5a")},
]

var root: Control
var panel: PanelContainer
var level_label: Label
var xp_bar: ProgressBar
var points_label: Label
var bars_box: VBoxContainer
var stats_box: VBoxContainer
var derived_box: GridContainer
var passives_box: VBoxContainer
var items_title: Label
var grid: GridContainer
var details_box: VBoxContainer

var selected_index: int = -1

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("inventory_ui")
	_build_layout()
	root.visible = false

	CharacterStats.stats_changed.connect(update_ui)
	CharacterStats.tp_changed.connect(func(_tp): update_ui())
	InventoryManager.inventory_updated.connect(update_ui)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_inventory") or (root.visible and event.is_action_pressed("ui_cancel")):
		toggle_menu()
		get_viewport().set_input_as_handled()

# --- API pública ---
func toggle_menu() -> void:
	if root.visible:
		_close()
	else:
		_open()

func _open() -> void:
	selected_index = -1
	update_ui()
	root.visible = true
	get_tree().paused = true
	get_tree().call_group("player", "set_hud_visible", false)
	root.modulate.a = 0.0
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(root, "modulate:a", 1.0, 0.15)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _close() -> void:
	root.visible = false
	get_tree().paused = false
	get_tree().call_group("player", "set_hud_visible", true)

func update_ui() -> void:
	if root == null:
		return
	_refresh_character()
	_refresh_items()
	_refresh_details()

# --- Layout fijo ---
func _build_layout() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)

	panel = PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 20)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel())
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	# Encabezado
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "Inventario"
	UITheme.style_label(title, 28)
	header.add_child(title)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var btn_close := Button.new()
	btn_close.text = "X"
	btn_close.custom_minimum_size = Vector2(56, 52)
	UITheme.style_button(btn_close, UITheme.ATTACK, 22)
	btn_close.pressed.connect(_close)
	header.add_child(btn_close)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	vbox.add_child(body)

	body.add_child(_build_character_panel())
	body.add_child(_build_items_panel())

func _build_character_panel() -> Control:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(430, 0)
	card.add_theme_stylebox_override("panel", UITheme.make_panel(UITheme.PANEL_BG.lightened(0.05), UITheme.PANEL_BORDER, 14))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var top := HBoxContainer.new()
	vbox.add_child(top)
	level_label = Label.new()
	level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	UITheme.style_label(level_label, 20, UITheme.GOLD)
	top.add_child(level_label)
	points_label = Label.new()
	UITheme.style_label(points_label, 16, UITheme.GOLD)
	top.add_child(points_label)

	xp_bar = _make_bar(UITheme.GOLD, 10)
	vbox.add_child(xp_bar)

	bars_box = VBoxContainer.new()
	bars_box.add_theme_constant_override("separation", 4)
	vbox.add_child(bars_box)

	var attr_title := Label.new()
	attr_title.text = "Atributos"
	UITheme.style_label(attr_title, 16, UITheme.TEXT_SOFT)
	vbox.add_child(attr_title)

	stats_box = VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 8)
	vbox.add_child(stats_box)

	var derived_title := Label.new()
	derived_title.text = "En combate"
	UITheme.style_label(derived_title, 16, UITheme.TEXT_SOFT)
	vbox.add_child(derived_title)

	derived_box = GridContainer.new()
	derived_box.columns = 2
	derived_box.add_theme_constant_override("h_separation", 16)
	derived_box.add_theme_constant_override("v_separation", 4)
	vbox.add_child(derived_box)

	passives_box = VBoxContainer.new()
	passives_box.add_theme_constant_override("separation", 2)
	vbox.add_child(passives_box)
	return card

func _build_items_panel() -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_panel(UITheme.PANEL_BG.lightened(0.05), UITheme.PANEL_BORDER, 14))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	card.add_child(vbox)

	items_title = Label.new()
	UITheme.style_label(items_title, 16, UITheme.TEXT_SOFT)
	vbox.add_child(items_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	grid = GridContainer.new()
	grid.columns = GRID_COLUMNS
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)

	var details_panel := PanelContainer.new()
	details_panel.custom_minimum_size = Vector2(0, 112)
	details_panel.add_theme_stylebox_override("panel", UITheme.make_panel(UITheme.PANEL_BG, UITheme.PANEL_BORDER, 12))
	vbox.add_child(details_panel)

	details_box = VBoxContainer.new()
	details_box.add_theme_constant_override("separation", 6)
	details_panel.add_child(details_box)
	return card

func _make_bar(color: Color, height: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, height)
	bar.add_theme_stylebox_override("background", UITheme.make_box(Color(0, 0, 0, 0.4), 5))
	bar.add_theme_stylebox_override("fill", UITheme.make_box(color, 5))
	return bar

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

# --- Personaje ---
func _refresh_character() -> void:
	var cs := CharacterStats
	level_label.text = "Nivel %d  ·  %s" % [cs.level, cs.get_class_name()]
	xp_bar.max_value = cs.xp_to_next_level
	xp_bar.value = cs.current_xp
	xp_bar.tooltip_text = "%d / %d XP" % [cs.current_xp, cs.xp_to_next_level]
	points_label.text = "%d puntos para repartir" % cs.stat_points if cs.stat_points > 0 else ""

	_clear(bars_box)
	_add_resource_bar("Vida", cs.current_hp, cs.get_max_hp(), Color("#d84040"))
	_add_resource_bar("Maná", cs.current_mp, cs.get_max_mp(), Color("#3a6fd8"))
	_add_resource_bar("PT", cs.current_tp, cs.MAX_TP, UITheme.TYPE_COLORS["tecnica"])

	_clear(stats_box)
	for info in STAT_ROWS:
		stats_box.add_child(_build_stat_row(info))

	_clear(derived_box)
	_add_derived("Ataque", str(cs.get_attack()))
	_add_derived("Defensa", str(cs.get_defense()))
	_add_derived("Evasión", "%.1f%%" % cs.get_evasion())
	_add_derived("Crítico", "%.1f%%" % cs.get_crit_chance())

	_clear(passives_box)
	var passives := cs.get_active_passives()
	if not passives.is_empty():
		var title := Label.new()
		title.text = "Pasivas"
		UITheme.style_label(title, 16, UITheme.TEXT_SOFT)
		passives_box.add_child(title)
	for data in passives:
		var label := Label.new()
		label.text = "%s: %s" % [data.get("passive_name", ""), cs.describe_passive(data)]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		UITheme.style_label(label, 13, UITheme.GOLD)
		passives_box.add_child(label)

func _add_resource_bar(label_text: String, value: int, max_value: int, color: Color) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var label := Label.new()
	label.text = "%s %d/%d" % [label_text, value, max_value]
	label.custom_minimum_size = Vector2(140, 0)
	UITheme.style_label(label, 14)
	row.add_child(label)
	var bar := _make_bar(color, 14)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.max_value = max_value
	bar.value = value
	row.add_child(bar)
	bars_box.add_child(row)

func _build_stat_row(info: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)

	var chip := PanelContainer.new()
	chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chip.add_theme_stylebox_override("panel", UITheme.make_box(info["color"].darkened(0.6), 10, info["color"].darkened(0.1), 2))
	row.add_child(chip)

	var text_box := HBoxContainer.new()
	chip.add_child(text_box)
	var name_box := VBoxContainer.new()
	name_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_box.add_theme_constant_override("separation", 0)
	text_box.add_child(name_box)
	var name_label := Label.new()
	name_label.text = info["label"]
	UITheme.style_label(name_label, 16)
	name_box.add_child(name_label)
	var hint := Label.new()
	hint.text = info["hint"]
	UITheme.style_label(hint, 11, UITheme.TEXT_SOFT)
	name_box.add_child(hint)
	var value := Label.new()
	value.text = str(CharacterStats.get_stat_value(info["id"]))
	value.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UITheme.style_label(value, 22, info["color"].lightened(0.4))
	text_box.add_child(value)

	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(56, 52)
	plus.disabled = CharacterStats.stat_points <= 0
	UITheme.style_button(plus, UITheme.SAVE, 24)
	plus.pressed.connect(func(): CharacterStats.add_stat_point(info["id"]))
	row.add_child(plus)
	return row

func _add_derived(label_text: String, value_text: String) -> void:
	var label := Label.new()
	label.text = label_text
	UITheme.style_label(label, 14, UITheme.TEXT_SOFT)
	derived_box.add_child(label)
	var value := Label.new()
	value.text = value_text
	UITheme.style_label(value, 14)
	derived_box.add_child(value)

# --- Objetos ---
func _refresh_items() -> void:
	var items := InventoryManager.items
	items_title.text = "Objetos  ·  %d/%d espacios" % [items.size(), InventoryManager.max_slots]
	if selected_index >= items.size():
		selected_index = -1

	_clear(grid)
	for i in InventoryManager.max_slots:
		grid.add_child(_build_item_slot(i, items[i] if i < items.size() else {}))

func _build_item_slot(index: int, slot: Dictionary) -> Control:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 92)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	if slot.is_empty():
		btn.disabled = true
		UITheme.style_button(btn, UITheme.LOCKED.darkened(0.2))
		return btn

	var item: ItemData = slot["item"]
	btn.text = "%s\nx%d" % [item.name, int(slot["quantity"])]
	if item.icon:
		btn.icon = item.icon
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	var highlight := Color.WHITE if index == selected_index else Color(0, 0, 0, 0)
	UITheme.style_button(btn, UITheme.ITEM, 13, highlight)
	btn.pressed.connect(func():
		selected_index = index
		update_ui())
	return btn

func _refresh_details() -> void:
	_clear(details_box)
	if selected_index < 0 or selected_index >= InventoryManager.items.size():
		var hint := Label.new()
		hint.text = "Tocá un objeto para ver qué hace y usarlo." if not InventoryManager.items.is_empty() else "No tenés objetos."
		UITheme.style_label(hint, 15, UITheme.TEXT_SOFT)
		details_box.add_child(hint)
		return

	var slot: Dictionary = InventoryManager.items[selected_index]
	var item: ItemData = slot["item"]

	var name_label := Label.new()
	name_label.text = "%s  ·  x%d" % [item.name, int(slot["quantity"])]
	UITheme.style_label(name_label, 18, UITheme.TEXT)
	details_box.add_child(name_label)

	var effects: Array[String] = []
	if item.heal_amount > 0:
		effects.append("+%d Vida" % item.heal_amount)
	if item.mana_amount > 0:
		effects.append("+%d Maná" % item.mana_amount)
	var desc := Label.new()
	desc.text = item.description if item.description != "" else "Sin descripción."
	if not effects.is_empty():
		desc.text += "  (%s)" % ", ".join(effects)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_label(desc, 14, UITheme.TEXT_SOFT)
	details_box.add_child(desc)

	var use := Button.new()
	use.text = "Usar"
	use.custom_minimum_size = Vector2(150, 44)
	use.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var full_hp := CharacterStats.current_hp >= CharacterStats.get_max_hp()
	var full_mp := CharacterStats.current_mp >= CharacterStats.get_max_mp()
	use.disabled = (item.heal_amount <= 0 or full_hp) and (item.mana_amount <= 0 or full_mp)
	if use.disabled:
		use.tooltip_text = "Ya estás al máximo"
	UITheme.style_button(use, UITheme.SAVE, 16)
	use.pressed.connect(func(): InventoryManager.use_item(selected_index))
	details_box.add_child(use)
