extends CanvasLayer

## Menú de Habilidades (fuera de combate). El layout vive en skill_tree_menu.tscn;
## este script solo carga los datos y actualiza lo que cambia.
##   Pestaña 1: slots equipados + árbol en 3 columnas (Guerrero, Mago, Asesino)
##   Pestaña 2: evolución de clase

const EVOLUTION_CARD := preload("res://scenes/ui/components/evolution_card.tscn")
const TYPE_LABELS: Dictionary = {"basico": "Básico", "tecnica": "Técnica", "magia": "Magia"}
const TYPE_ORDER: Array[String] = ["basico", "tecnica", "magia"]
const STAT_LABELS: Dictionary = {"fuerza": "Fuerza", "magia": "Mente", "mente": "Mente", "agilidad": "Agilidad"}
const SLOT_LABELS: Dictionary = {
	"basic": "Básico",
	"technique_1": "Técnica 1", "technique_2": "Técnica 2", "technique_3": "Técnica 3", "technique_4": "Técnica 4",
	"magic_1": "Magia 1", "magic_2": "Magia 2", "magic_3": "Magia 3", "magic_4": "Magia 4",
}
const FINAL_TIER: int = 3

@onready var root: Control = %Root
@onready var panel: PanelContainer = %Panel
@onready var class_label: Label = %ClassLabel
@onready var btn_close: Button = %BtnClose
@onready var tabs: TabContainer = %Tabs
@onready var slots_box: HBoxContainer = %SlotsBox
@onready var columns: Array = [%ColGuerrero, %ColMago, %ColAsesino]

@onready var detail_name: Label = %DetailName
@onready var detail_info: Label = %DetailInfo
@onready var detail_desc: Label = %DetailDesc
@onready var detail_stats: Label = %DetailStats
@onready var detail_lock: Label = %DetailLock
@onready var detail_actions: HBoxContainer = %DetailActions

@onready var cur_name: Label = %CurName
@onready var cur_tier: Label = %CurTier
@onready var cur_desc: Label = %CurDesc
@onready var cur_path: Label = %CurPath
@onready var cur_passives_title: Label = %CurPassivesTitle
@onready var cur_passives: VBoxContainer = %CurPassives
@onready var evo_message: Label = %EvoMessage
@onready var evo_hint: Label = %EvoHint
@onready var evo_options: HBoxContainer = %EvoOptions
@onready var confirm_dialog: ConfirmationDialog = %ConfirmDialog

var selected_skill_id: String = ""
var pending_evolution_id: String = ""
var _action_slots: Array[String] = [] # slot asignado a cada botón de %DetailActions

func _ready() -> void:
	add_to_group("skill_tree_menu")
	root.visible = false
	tabs.set_tab_title(0, "Árbol de habilidades")
	tabs.set_tab_title(1, "Evolución de clase")

	btn_close.pressed.connect(close_menu)
	confirm_dialog.confirmed.connect(_confirm_evolution)
	for card in slots_box.get_children():
		card.skill_pressed.connect(_select_skill)
	for column in columns:
		column.skill_pressed.connect(_select_skill)
	for i in detail_actions.get_child_count():
		detail_actions.get_child(i).pressed.connect(_on_action_pressed.bind(i))

	CharacterStats.stats_changed.connect(_refresh_if_open)
	CharacterStats.equipment_changed.connect(_on_equipment_changed)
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
	evo_message.visible = false
	_refresh_all()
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

# --- Refrescos ---
func _refresh_if_open() -> void:
	if root.visible:
		_refresh_all()

# Rearma todo: solo al abrir o cuando cambian catálogos/stats
func _refresh_all() -> void:
	class_label.text = "Clase: %s" % CharacterStats.get_class_name()
	for column in columns:
		column.rebuild(_get_branch_skills(column.branch_id), selected_skill_id)
	_refresh_slots()
	_refresh_details()
	_refresh_evolution()

# Equipar/quitar: no hace falta rearmar el árbol, solo marcos y textos
func _on_equipment_changed() -> void:
	if not root.visible:
		return
	_refresh_slots()
	for column in columns:
		column.refresh_nodes()
	_refresh_details()

func _refresh_slots() -> void:
	for card in slots_box.get_children():
		card.refresh(selected_skill_id)

func _select_skill(skill_id: String) -> void:
	selected_skill_id = skill_id
	for column in columns:
		column.set_selected(skill_id)
	_refresh_slots()
	_refresh_details()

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

# --- Detalle ---
func _refresh_details() -> void:
	var skill: Dictionary = DataManager.get_skill(selected_skill_id)
	detail_lock.visible = false
	for button in detail_actions.get_children():
		button.visible = false
	_action_slots.clear()

	if skill.is_empty():
		detail_name.text = "Tocá una habilidad para ver sus detalles y equiparla." if not DataManager.skills.is_empty() \
			else "No se cargó el catálogo de habilidades. ¿Está corriendo el servidor?"
		detail_name.theme_type_variation = &"LabelSoft"
		detail_info.text = ""
		detail_desc.text = ""
		detail_stats.text = ""
		return

	var skill_type: String = skill.get("skill_type", "")
	detail_name.text = "%s  ·  %s" % [skill.get("name", selected_skill_id), TYPE_LABELS.get(skill_type, skill_type)]
	detail_name.theme_type_variation = UIStyle.TYPE_LABEL.get(skill_type, &"Label")

	var level := CharacterStats.get_skill_level(selected_skill_id)
	var info := "Nv %d/%d  ·  %s" % [level, CharacterStats.MAX_SKILL_LEVEL,
		"MAX" if level >= CharacterStats.MAX_SKILL_LEVEL else "%d/%d usos" % [CharacterStats.get_skill_uses(selected_skill_id), CharacterStats.USES_PER_SKILL_LEVEL]]
	var req_class := str(skill.get("required_class_id", ""))
	info += "  ·  %s" % ("Exclusiva de %s" % DataManager.get_class_data(req_class).get("name", req_class) if req_class != "" else "General")
	detail_info.text = info
	detail_desc.text = str(skill.get("description", ""))

	var cost := "Sin costo"
	if skill_type == "tecnica":
		cost = "Costo %d PT" % int(skill.get("tp_cost", 0))
	elif skill_type == "magia":
		cost = "Costo %d PM" % int(skill.get("mp_cost", 0))
	detail_stats.text = "%s  ·  Genera %d PT  ·  Poder %d (%s)  ·  Daño aprox. %d" % [
		cost, int(skill.get("tp_generated", 0)), int(skill.get("power", 0)),
		STAT_LABELS.get(skill.get("scaling_stat", ""), skill.get("scaling_stat", "")),
		CharacterStats.get_skill_damage(skill)]
	detail_stats.text += "  ·  %s" % CharacterStats.describe_skill_effect(skill)

	var lock_reason := CharacterStats.get_skill_lock_reason(skill)
	if lock_reason != "":
		detail_lock.text = "Bloqueada: necesitás %s." % lock_reason
		detail_lock.visible = true
		return

	# Un botón por slot compatible (hasta 4)
	var index := 0
	for slot in SLOT_LABELS.keys():
		if CharacterStats.SLOT_TYPES[slot] != skill_type or index >= detail_actions.get_child_count():
			continue
		var button: Button = detail_actions.get_child(index)
		var here: bool = CharacterStats.equipped_skills[slot] == selected_skill_id
		button.visible = true
		button.disabled = false
		if not CharacterStats.is_slot_unlocked(slot):
			button.text = "%s (Nv %d)" % [SLOT_LABELS[slot], CharacterStats.get_slot_unlock_level(slot)]
			button.disabled = true
			button.theme_type_variation = &"BtnLocked"
		elif here and not CharacterStats.is_required_slot(slot):
			button.text = "Quitar de %s" % SLOT_LABELS[slot]
			button.theme_type_variation = &"BtnFlee"
		elif here:
			button.text = "En %s" % SLOT_LABELS[slot]
			button.disabled = true
			button.theme_type_variation = &"BtnSave"
		else:
			button.text = "Equipar en %s" % SLOT_LABELS[slot]
			button.theme_type_variation = &"BtnSave"
		_action_slots.append(slot)
		index += 1

func _on_action_pressed(index: int) -> void:
	if index >= _action_slots.size():
		return
	var slot := _action_slots[index]
	if CharacterStats.equipped_skills[slot] == selected_skill_id:
		CharacterStats.unequip_slot(slot)
	else:
		CharacterStats.equip_skill(slot, selected_skill_id)

# --- Evolución ---
func _refresh_evolution() -> void:
	for child in evo_options.get_children():
		evo_options.remove_child(child)
		child.queue_free()
	for child in cur_passives.get_children():
		cur_passives.remove_child(child)
		child.queue_free()

	if DataManager.classes.is_empty():
		cur_name.text = "Sin datos de clases"
		cur_tier.text = ""
		cur_desc.text = "No se cargó el catálogo de clases. ¿Está corriendo el servidor?"
		cur_path.text = ""
		cur_passives_title.visible = false
		evo_hint.visible = false
		return

	var current := CharacterStats.get_current_class()
	var tier := int(current.get("tier", 0))
	cur_name.text = CharacterStats.get_class_name()
	cur_tier.text = "Evolución %d de %d" % [tier, FINAL_TIER]
	cur_desc.text = str(current.get("description", ""))
	cur_path.text = _lineage_path(tier)

	var passives := CharacterStats.get_active_passives()
	cur_passives_title.visible = not passives.is_empty()
	for data in passives:
		var label := Label.new()
		label.text = "•  %s (%s): %s" % [data.get("passive_name", ""), data.get("name", ""), CharacterStats.describe_passive(data)]
		label.add_theme_font_size_override("font_size", 14)
		cur_passives.add_child(label)

	var options := CharacterStats.get_evolution_options()
	evo_hint.visible = true
	if tier >= FINAL_TIER or options.is_empty():
		evo_hint.text = "Llegaste a la evolución final." if tier >= FINAL_TIER else "Todavía no hay evoluciones cargadas para esta clase."
		evo_hint.theme_type_variation = &"LabelSoft"
		return
	evo_hint.text = "Elegí tu próxima evolución. No hay vuelta atrás."
	evo_hint.theme_type_variation = &""
	for data in options:
		var card := EVOLUTION_CARD.instantiate()
		evo_options.add_child(card)
		card.setup(data)
		card.evolve_requested.connect(_ask_evolution)

func _lineage_path(tier: int) -> String:
	var names: Array[String] = []
	var lineage := CharacterStats.get_class_lineage()
	lineage.reverse()
	for class_id in lineage:
		names.append(str(DataManager.get_class_data(class_id).get("name", class_id)))
	for i in maxi(0, FINAL_TIER - tier):
		names.append("?")
	return "Camino: " + "  →  ".join(names)

func _ask_evolution(class_id: String) -> void:
	pending_evolution_id = class_id
	var data: Dictionary = DataManager.get_class_data(class_id)
	confirm_dialog.dialog_text = "¿Evolucionar a %s?\nPasiva: %s\n\nUna vez elegida no hay vuelta atrás." % [
		data.get("name", class_id), CharacterStats.describe_passive(data)]
	confirm_dialog.popup_centered()

func _confirm_evolution() -> void:
	if pending_evolution_id == "" or not CharacterStats.evolve_to(pending_evolution_id):
		return
	pending_evolution_id = ""
	# Guardamos enseguida: la evolución es irreversible
	get_tree().call_group("player", "save_to_server")
	_refresh_all()
	evo_message.text = "¡Ahora sos %s!" % CharacterStats.get_class_name()
	evo_message.visible = true
