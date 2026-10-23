extends CanvasLayer

## Menú de Habilidades (fuera de combate).
## Pestaña 1: slots equipados + árbol en 3 columnas (Guerrero, Mago, Asesino),
##            con una fila por nivel de rama (los movimientos iniciales al fondo).
## Pestaña 2: evolución de clase (Marginado -> 3 evoluciones -> ...).
## La UI se arma por código para que se adapte sola a los catálogos del backoffice.

const BRANCH_INFO: Array[Dictionary] = [
	{"id": "guerrero", "title": "Guerrero"},
	{"id": "mago", "title": "Mago"},
	{"id": "asesino", "title": "Asesino"},
]

const SLOT_INFO: Array[Dictionary] = [
	{"slot": "basic", "label": "Básico"},
	{"slot": "technique_1", "label": "Técnica 1"},
	{"slot": "technique_2", "label": "Técnica 2"},
	{"slot": "technique_3", "label": "Técnica 3"},
	{"slot": "technique_4", "label": "Técnica 4"},
	{"slot": "magic_1", "label": "Magia 1"},
	{"slot": "magic_2", "label": "Magia 2"},
	{"slot": "magic_3", "label": "Magia 3"},
	{"slot": "magic_4", "label": "Magia 4"},
]

const TYPE_LABELS: Dictionary = {"basico": "Básico", "tecnica": "Técnica", "magia": "Magia"}
const TYPE_ORDER: Array[String] = ["basico", "tecnica", "magia"]
const STAT_LABELS: Dictionary = {"fuerza": "Fuerza", "magia": "Mente", "mente": "Mente", "agilidad": "Agilidad"}
const BRANCH_NAMES: Dictionary = {"guerrero": "Guerrero", "mago": "Mago", "asesino": "Asesino"}
const FINAL_TIER: int = 3
const OK_COLOR := Color("#6fdc7c")
const MISSING_COLOR := Color("#ff7a6b")

var root: Control
var panel: PanelContainer
var tabs: TabContainer
var class_label: Label
var slots_box: HBoxContainer
var columns_box: HBoxContainer
var details_box: VBoxContainer
var evo_box: VBoxContainer
var confirm_dialog: ConfirmationDialog

var selected_skill_id: String = ""
var pending_evolution_id: String = ""
var evolution_message: String = ""

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS # sigue funcionando con el juego en pausa
	add_to_group("skill_tree_menu")
	_build_layout()
	root.visible = false

	CharacterStats.stats_changed.connect(_refresh_if_open)
	CharacterStats.equipment_changed.connect(_refresh_if_open)
	DataManager.skills_updated.connect(_refresh_if_open)
	DataManager.classes_updated.connect(_refresh_if_open)

func _unhandled_input(event: InputEvent) -> void:
	if root.visible and event.is_action_pressed("ui_cancel"):
		close_menu()
		get_viewport().set_input_as_handled()

# --- API pública ---
func toggle_menu() -> void:
	if root.visible:
		close_menu()
	else:
		open_menu()

func open_menu() -> void:
	evolution_message = ""
	_refresh()
	root.visible = true
	get_tree().paused = true
	get_tree().call_group("player", "set_hud_visible", false)
	root.modulate.a = 0.0
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(root, "modulate:a", 1.0, 0.15)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func close_menu() -> void:
	root.visible = false
	get_tree().paused = false
	get_tree().call_group("player", "set_hud_visible", true)

func _refresh_if_open() -> void:
	if root.visible:
		_refresh()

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
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 16)
	panel.add_theme_stylebox_override("panel", UITheme.make_panel())
	root.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	vbox.add_child(header)

	var title := Label.new()
	title.text = "Habilidades"
	UITheme.style_label(title, 26)
	header.add_child(title)

	class_label = Label.new()
	UITheme.style_label(class_label, 17, UITheme.GOLD)
	class_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(class_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(spacer)

	var btn_close := Button.new()
	btn_close.text = "X"
	btn_close.custom_minimum_size = Vector2(56, 48)
	UITheme.style_button(btn_close, UITheme.ATTACK, 22)
	btn_close.pressed.connect(close_menu)
	header.add_child(btn_close)

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tabs.add_theme_font_size_override("font_size", 18)
	vbox.add_child(tabs)

	# Pestaña 1: árbol
	var tree_tab := VBoxContainer.new()
	tree_tab.name = "Arbol"
	tree_tab.add_theme_constant_override("separation", 8)
	tabs.add_child(tree_tab)

	slots_box = HBoxContainer.new()
	slots_box.add_theme_constant_override("separation", 6)
	tree_tab.add_child(slots_box)

	columns_box = HBoxContainer.new()
	columns_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns_box.add_theme_constant_override("separation", 12)
	tree_tab.add_child(columns_box)

	var details_panel := PanelContainer.new()
	details_panel.custom_minimum_size = Vector2(0, 104)
	details_panel.add_theme_stylebox_override("panel", UITheme.make_panel(UITheme.PANEL_BG.lightened(0.06), UITheme.PANEL_BORDER, 14))
	tree_tab.add_child(details_panel)

	details_box = VBoxContainer.new()
	details_box.add_theme_constant_override("separation", 4)
	details_panel.add_child(details_box)

	# Pestaña 2: evolución
	var evo_scroll := ScrollContainer.new()
	evo_scroll.name = "Evolucion"
	evo_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(evo_scroll)

	evo_box = VBoxContainer.new()
	evo_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	evo_box.add_theme_constant_override("separation", 12)
	evo_scroll.add_child(evo_box)

	tabs.set_tab_title(0, "Árbol de habilidades")
	tabs.set_tab_title(1, "Evolución de clase")

	confirm_dialog = ConfirmationDialog.new()
	confirm_dialog.process_mode = Node.PROCESS_MODE_ALWAYS
	confirm_dialog.title = "Evolucionar"
	confirm_dialog.ok_button_text = "Evolucionar"
	confirm_dialog.cancel_button_text = "Cancelar"
	confirm_dialog.confirmed.connect(_confirm_evolution)
	add_child(confirm_dialog)

# --- Refresco ---
func _refresh() -> void:
	class_label.text = "Clase: %s" % CharacterStats.get_class_name()
	_build_slots()
	_build_columns()
	_build_details()
	_build_evolution()

func _clear(node: Node) -> void:
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()

func _new_label(text: String, font_size: int, color: Color = UITheme.TEXT, wrap: bool = false) -> Label:
	var label := Label.new()
	label.text = text
	if wrap:
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UITheme.style_label(label, font_size, color)
	return label

# --- Slots equipados ---
func _build_slots() -> void:
	_clear(slots_box)
	for info in SLOT_INFO:
		var slot: String = info["slot"]
		var skill_id: String = CharacterStats.equipped_skills.get(slot, "")
		var skill: Dictionary = DataManager.get_skill(skill_id)

		var card := Button.new()
		card.custom_minimum_size = Vector2(0, 54)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_text = true

		if not CharacterStats.is_slot_unlocked(slot):
			card.text = "%s\nNivel %d" % [info["label"], CharacterStats.get_slot_unlock_level(slot)]
			card.disabled = true
			UITheme.style_button(card, UITheme.LOCKED, 12)
		elif skill.is_empty():
			card.text = "%s\nVacío" % info["label"]
			UITheme.style_button(card, UITheme.LOCKED.lightened(0.1), 12)
		else:
			card.text = "%s\n%s" % [info["label"], skill.get("name", skill_id)]
			var color: Color = UITheme.TYPE_COLORS.get(CharacterStats.SLOT_TYPES[slot], UITheme.LOCKED)
			var highlight := UITheme.GOLD if skill_id == selected_skill_id else Color(0, 0, 0, 0)
			UITheme.style_button(card, color, 12, highlight)
			card.pressed.connect(_select_skill.bind(skill_id))
		slots_box.add_child(card)

# --- Columnas del árbol ---
func _build_columns() -> void:
	_clear(columns_box)
	for branch in BRANCH_INFO:
		columns_box.add_child(_build_branch_column(branch))

func _build_branch_column(branch: Dictionary) -> Control:
	var branch_id: String = branch["id"]
	var color: Color = UITheme.BRANCH_COLORS[branch_id]
	var level := CharacterStats.get_branch_level(branch_id)
	var exp_now := int(CharacterStats.branches[branch_id]["exp"])
	var exp_needed := CharacterStats.get_branch_exp_to_next(level)

	var column := PanelContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_stylebox_override("panel", UITheme.make_panel(color.darkened(0.78), color.darkened(0.2), 14))

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	column.add_child(vbox)

	var title := _new_label("%s · Nv %d" % [branch["title"], level], 19, color.lightened(0.35))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var bar := ProgressBar.new()
	bar.max_value = exp_needed
	bar.value = exp_now
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 8)
	bar.tooltip_text = "%d / %d exp" % [exp_now, exp_needed]
	bar.add_theme_stylebox_override("background", UITheme.make_box(Color(0, 0, 0, 0.4), 4))
	bar.add_theme_stylebox_override("fill", UITheme.make_box(color, 4))
	vbox.add_child(bar)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	var tree := VBoxContainer.new()
	tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tree.alignment = BoxContainer.ALIGNMENT_END
	tree.add_theme_constant_override("separation", 6)
	scroll.add_child(tree)

	var rows := _group_by_branch_level(_get_branch_skills(branch_id))
	if rows.is_empty():
		var soon := _new_label("Próximamente", 16, UITheme.TEXT_SOFT)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		soon.size_flags_vertical = Control.SIZE_EXPAND_FILL
		soon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tree.add_child(soon)
		return column

	# Fila "siguiente nivel" como adelanto, y luego las filas de mayor a menor nivel
	var levels: Array = rows.keys()
	levels.sort()
	levels.reverse()
	for req_level in levels:
		var unlocked: bool = level >= int(req_level)
		var row_title := _new_label("Rama Nv %d%s" % [req_level, "" if unlocked else "  (bloqueado)"], 12,
			color.lightened(0.2) if unlocked else UITheme.TEXT_SOFT.darkened(0.2))
		tree.add_child(row_title)

		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		for skill in rows[req_level]:
			flow.add_child(_build_skill_node(skill))
		tree.add_child(flow)

	# Arranca mostrando el fondo (movimientos iniciales)
	_scroll_to_bottom.call_deferred(scroll)
	return column

func _scroll_to_bottom(scroll: ScrollContainer) -> void:
	if is_instance_valid(scroll):
		scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

func _build_skill_node(skill: Dictionary) -> Button:
	var skill_id: String = skill["id"]
	var lock_reason := CharacterStats.get_skill_lock_reason(skill)
	var exclusive := str(skill.get("required_class_id", "")) != ""

	var btn := Button.new()
	var second_line := "Nv %d" % CharacterStats.get_skill_level(skill_id)
	if lock_reason != "":
		second_line = lock_reason
	elif exclusive:
		second_line += " · Exclusiva"
	btn.text = "%s\n%s" % [skill.get("name", skill_id), second_line]
	btn.tooltip_text = skill.get("description", "")
	btn.custom_minimum_size = Vector2(112, 58)
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var color: Color = UITheme.TYPE_COLORS.get(skill.get("skill_type", ""), UITheme.LOCKED)
	if lock_reason != "":
		color = color.darkened(0.55)
	var highlight := Color(0, 0, 0, 0)
	if skill_id == selected_skill_id:
		highlight = Color.WHITE
	elif CharacterStats.is_skill_equipped(skill_id):
		highlight = UITheme.GOLD
	UITheme.style_button(btn, color, 12, highlight)
	btn.pressed.connect(_select_skill.bind(skill_id))
	return btn

# Habilidades de una rama. Las exclusivas de clases secretas no se muestran hasta tenerlas.
func _get_branch_skills(branch_id: String) -> Array[Dictionary]:
	var lineage := CharacterStats.get_class_lineage()
	var result: Array[Dictionary] = []
	for skill in DataManager.skills.values():
		if skill.get("class_type", "") != branch_id:
			continue
		var req_class := str(skill.get("required_class_id", ""))
		if req_class != "" and bool(DataManager.get_class_data(req_class).get("is_secret", false)) and not lineage.has(req_class):
			continue
		result.append(skill)
	result.sort_custom(func(a, b):
		return TYPE_ORDER.find(a.get("skill_type", "")) < TYPE_ORDER.find(b.get("skill_type", "")))
	return result

func _group_by_branch_level(skills: Array[Dictionary]) -> Dictionary:
	var rows := {}
	for skill in skills:
		var req := maxi(1, int(skill.get("required_branch_level", 1)))
		if not rows.has(req):
			rows[req] = []
		rows[req].append(skill)
	return rows

# --- Detalle y equipamiento ---
func _select_skill(skill_id: String) -> void:
	selected_skill_id = skill_id
	_refresh()

func _build_details() -> void:
	_clear(details_box)
	var skill: Dictionary = DataManager.get_skill(selected_skill_id)
	if skill.is_empty():
		details_box.add_child(_new_label(
			"Tocá una habilidad para ver sus detalles y equiparla." if not DataManager.skills.is_empty()
			else "No se cargó el catálogo de habilidades. ¿Está corriendo el servidor?", 15, UITheme.TEXT_SOFT))
		return

	var skill_type: String = skill.get("skill_type", "")
	var skill_id: String = skill["id"]
	var lock_reason := CharacterStats.get_skill_lock_reason(skill)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	details_box.add_child(top)
	top.add_child(_new_label("%s  ·  %s" % [skill.get("name", skill_id), TYPE_LABELS.get(skill_type, skill_type)], 19,
		UITheme.TYPE_COLORS.get(skill_type, UITheme.TEXT).lightened(0.3)))

	var level := CharacterStats.get_skill_level(skill_id)
	var info := "Nv %d/%d  ·  %s" % [level, CharacterStats.MAX_SKILL_LEVEL,
		"MAX" if level >= CharacterStats.MAX_SKILL_LEVEL else "%d/%d usos" % [CharacterStats.get_skill_uses(skill_id), CharacterStats.USES_PER_SKILL_LEVEL]]
	var req_class := str(skill.get("required_class_id", ""))
	info += "  ·  %s" % ("Exclusiva de %s" % DataManager.get_class_data(req_class).get("name", req_class) if req_class != "" else "General")
	var info_label := _new_label(info, 14, UITheme.TEXT_SOFT)
	info_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(info_label)

	details_box.add_child(_new_label(skill.get("description", ""), 14, UITheme.TEXT, true))

	var cost := "Sin costo"
	if skill_type == "tecnica":
		cost = "Costo %d PT" % int(skill.get("tp_cost", 0))
	elif skill_type == "magia":
		cost = "Costo %d PM" % int(skill.get("mp_cost", 0))
	details_box.add_child(_new_label("%s  ·  Genera %d PT  ·  Poder %d (%s)  ·  Daño aprox. %d  ·  Efecto aprox. %d" % [
		cost, int(skill.get("tp_generated", 0)), int(skill.get("power", 0)),
		STAT_LABELS.get(skill.get("scaling_stat", ""), skill.get("scaling_stat", "")),
		CharacterStats.get_skill_damage(skill), CharacterStats.get_skill_effect_power(skill)], 13, UITheme.TEXT_SOFT))

	if lock_reason != "":
		details_box.add_child(_new_label("Bloqueada: necesitás %s." % lock_reason, 14, MISSING_COLOR))
		return

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 8)
	details_box.add_child(actions)
	for slot_info in SLOT_INFO:
		var slot: String = slot_info["slot"]
		if CharacterStats.SLOT_TYPES[slot] != skill_type:
			continue
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 40)
		var here: bool = CharacterStats.equipped_skills[slot] == skill_id
		if not CharacterStats.is_slot_unlocked(slot):
			btn.text = "%s (Nv %d)" % [slot_info["label"], CharacterStats.get_slot_unlock_level(slot)]
			btn.disabled = true
			UITheme.style_button(btn, UITheme.LOCKED, 14)
		elif here and not CharacterStats.is_required_slot(slot):
			btn.text = "Quitar de %s" % slot_info["label"]
			UITheme.style_button(btn, UITheme.FLEE, 14)
			btn.pressed.connect(func(): CharacterStats.unequip_slot(slot))
		elif here:
			btn.text = "En %s" % slot_info["label"]
			btn.disabled = true
			UITheme.style_button(btn, UITheme.SAVE, 14)
		else:
			btn.text = "Equipar en %s" % slot_info["label"]
			UITheme.style_button(btn, UITheme.SAVE, 14)
			btn.pressed.connect(func(): CharacterStats.equip_skill(slot, skill_id))
		actions.add_child(btn)

# --- Evolución de clase ---
func _build_evolution() -> void:
	_clear(evo_box)
	if DataManager.classes.is_empty():
		evo_box.add_child(_new_label("No se cargó el catálogo de clases. ¿Está corriendo el servidor?", 16, UITheme.TEXT_SOFT))
		return

	var current := CharacterStats.get_current_class()
	var tier := int(current.get("tier", 0))

	# Tarjeta de la clase actual
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UITheme.make_panel(UITheme.PANEL_BG.lightened(0.06), UITheme.GOLD.darkened(0.3), 14))
	evo_box.add_child(card)
	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 4)
	card.add_child(card_box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 14)
	card_box.add_child(head)
	head.add_child(_new_label(CharacterStats.get_class_name(), 24, UITheme.GOLD))
	var tier_label := _new_label("Evolución %d de %d" % [tier, FINAL_TIER], 15, UITheme.TEXT_SOFT)
	tier_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(tier_label)

	card_box.add_child(_new_label(str(current.get("description", "")), 14, UITheme.TEXT, true))
	card_box.add_child(_new_label(_lineage_path(tier), 14, UITheme.TEXT_SOFT))

	var passives := CharacterStats.get_active_passives()
	if not passives.is_empty():
		card_box.add_child(_new_label("Pasivas activas", 14, UITheme.TEXT_SOFT))
		for data in passives:
			card_box.add_child(_new_label("•  %s (%s): %s" % [data.get("passive_name", ""), data.get("name", ""), CharacterStats.describe_passive(data)], 14))

	if evolution_message != "":
		evo_box.add_child(_new_label(evolution_message, 18, OK_COLOR))

	# Opciones de evolución
	var options := CharacterStats.get_evolution_options()
	if tier >= FINAL_TIER or options.is_empty():
		evo_box.add_child(_new_label("Llegaste a la evolución final." if tier >= FINAL_TIER else "Todavía no hay evoluciones cargadas para esta clase.", 17, UITheme.TEXT_SOFT))
		return

	evo_box.add_child(_new_label("Elegí tu próxima evolución. No hay vuelta atrás.", 17, UITheme.TEXT))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	evo_box.add_child(row)
	for data in options:
		row.add_child(_build_evolution_card(data))

func _lineage_path(tier: int) -> String:
	var names: Array[String] = []
	var lineage := CharacterStats.get_class_lineage()
	lineage.reverse()
	for class_id in lineage:
		names.append(str(DataManager.get_class_data(class_id).get("name", class_id)))
	for i in maxi(0, FINAL_TIER - tier):
		names.append("?")
	return "Camino: " + "  →  ".join(names)

func _build_evolution_card(data: Dictionary) -> Control:
	var branch := str(data.get("focus_branch", ""))
	var secret := bool(data.get("is_secret", false))
	var color: Color = UITheme.GOLD if secret else UITheme.BRANCH_COLORS.get(branch, UITheme.SKILLS)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UITheme.make_panel(color.darkened(0.78), color.darkened(0.1), 14))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	card.add_child(box)

	box.add_child(_new_label(str(data.get("name", data["id"])), 22, color.lightened(0.35)))
	box.add_child(_new_label("Clase secreta" if secret else "Destaca en %s" % BRANCH_NAMES.get(branch, "ninguna rama"), 13, UITheme.TEXT_SOFT))
	box.add_child(_new_label(str(data.get("description", "")), 13, UITheme.TEXT, true))
	box.add_child(_new_label("Pasiva: %s" % data.get("passive_name", "-"), 15, UITheme.GOLD))
	box.add_child(_new_label(CharacterStats.describe_passive(data), 13, UITheme.TEXT, true))

	box.add_child(_new_label("Requisitos", 13, UITheme.TEXT_SOFT))
	for check in CharacterStats.get_evolution_checks(data):
		box.add_child(_new_label("%s  %s" % ["✓" if check["ok"] else "✗", check["label"]], 13, OK_COLOR if check["ok"] else MISSING_COLOR))

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)

	var btn := Button.new()
	btn.text = "Evolucionar"
	btn.custom_minimum_size = Vector2(0, 48)
	btn.disabled = not CharacterStats.meets_evolution_requirements(data)
	UITheme.style_button(btn, UITheme.SAVE if not secret else UITheme.GOLD.darkened(0.3), 17)
	btn.pressed.connect(_ask_evolution.bind(str(data["id"])))
	box.add_child(btn)
	return card

func _ask_evolution(class_id: String) -> void:
	pending_evolution_id = class_id
	var data: Dictionary = DataManager.get_class_data(class_id)
	confirm_dialog.dialog_text = "¿Evolucionar a %s?\nPasiva: %s\n\nUna vez elegida no hay vuelta atrás." % [
		data.get("name", class_id), CharacterStats.describe_passive(data)]
	confirm_dialog.popup_centered()

func _confirm_evolution() -> void:
	if pending_evolution_id == "" or not CharacterStats.evolve_to(pending_evolution_id):
		return
	evolution_message = "¡Ahora sos %s!" % CharacterStats.get_class_name()
	pending_evolution_id = ""
	# Guardamos enseguida: la evolución es irreversible
	get_tree().call_group("player", "save_to_server")
	_refresh()
