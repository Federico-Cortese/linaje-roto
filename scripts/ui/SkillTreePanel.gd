extends VBoxContainer

## Pestaña "Habilidades" del inventario: slots equipados + árbol en 3 columnas
## (Guerrero, Mago, Asesino) + detalle. El layout vive en skill_tree_panel.tscn.

const TYPE_LABELS: Dictionary = {"basico": "Básico", "tecnica": "Técnica", "magia": "Magia"}
const TYPE_ORDER: Array[String] = ["basico", "tecnica", "magia"]
const STAT_LABELS: Dictionary = {"fuerza": "Fuerza", "magia": "Mente", "mente": "Mente", "agilidad": "Agilidad"}
const SLOT_LABELS: Dictionary = {
	"basic": "Básico",
	"technique_1": "Técnica 1", "technique_2": "Técnica 2", "technique_3": "Técnica 3", "technique_4": "Técnica 4",
	"magic_1": "Magia 1", "magic_2": "Magia 2", "magic_3": "Magia 3", "magic_4": "Magia 4",
}

@onready var slots_box: HBoxContainer = %SlotsBox
@onready var columns: Array = [%ColGuerrero, %ColMago, %ColAsesino]
@onready var detail_name: Label = %DetailName
@onready var detail_info: Label = %DetailInfo
@onready var detail_desc: Label = %DetailDesc
@onready var detail_stats: Label = %DetailStats
@onready var detail_lock: Label = %DetailLock
@onready var detail_actions: HBoxContainer = %DetailActions

const BRANCH_HELP := "¿Cómo suben las ramas? Usá en combate las habilidades de esa rama. Cada habilidad sube de nivel con usos (5 para el Nv 2 y 10 más para el Nv 3; las básicas, el doble), y cada vez que una sube, su rama gana 1 punto. Cuando la barra de la rama se llena (los números al lado del nombre), la rama sube y desbloquea habilidades nuevas y clases."

var selected_skill_id: String = ""
var current_branch: String = "guerrero"
var _branch_buttons: Dictionary = {}
var _action_slots: Array[String] = [] # slot asignado a cada botón de %DetailActions

func _ready() -> void:
	for card in slots_box.get_children():
		card.skill_pressed.connect(_select_skill)
	for column in columns:
		column.skill_pressed.connect(_select_skill)
	for i in detail_actions.get_child_count():
		detail_actions.get_child(i).pressed.connect(_on_action_pressed.bind(i))

	_build_branch_tabs()
	CharacterStats.stats_changed.connect(_refresh_if_visible)
	CharacterStats.gear_changed.connect(_refresh_if_visible)
	CharacterStats.equipment_changed.connect(_on_equipment_changed)
	DataManager.skills_updated.connect(_refresh_if_visible)
	DataManager.classes_updated.connect(_refresh_if_visible)
	visibility_changed.connect(_refresh_if_visible)

func _refresh_if_visible() -> void:
	if is_visible_in_tree():
		refresh()

# Una rama a la vez, a lo ancho, para que el árbol tenga lugar para ramificarse
func _build_branch_tabs() -> void:
	var bar := HBoxContainer.new()
	bar.name = "BranchTabs"
	bar.add_theme_constant_override("separation", 8)
	add_child(bar)
	move_child(bar, %SlotsBox.get_index() + 1)
	for column in columns:
		var b := Button.new()
		b.text = column.title
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 18)
		b.pressed.connect(_show_branch.bind(column.branch_id))
		bar.add_child(b)
		_branch_buttons[column.branch_id] = b
	_show_branch(current_branch)

func _show_branch(branch_id: String) -> void:
	current_branch = branch_id
	for column in columns:
		column.visible = column.branch_id == branch_id
		var b: Button = _branch_buttons.get(column.branch_id)
		if b:
			b.theme_type_variation = &"BtnGold" if column.branch_id == branch_id else &"BtnItem"

# Rearma todo: al mostrarse o cuando cambian catálogos/stats
func refresh() -> void:
	for column in columns:
		column.rebuild(_get_branch_skills(column.branch_id), selected_skill_id)
	_refresh_slots()
	_refresh_details()

# Equipar/quitar: no hace falta rearmar el árbol, solo marcos y textos
func _on_equipment_changed() -> void:
	if not is_visible_in_tree():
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
		if skill.get("class_type", "") != branch_id or str(skill.get("skill_type", "")) == "ulti":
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
		detail_desc.text = BRANCH_HELP
		detail_stats.text = ""
		return

	var skill_type: String = skill.get("skill_type", "")
	detail_name.text = "%s  ·  %s" % [skill.get("name", selected_skill_id), TYPE_LABELS.get(skill_type, skill_type)]
	detail_name.theme_type_variation = UIStyle.TYPE_LABEL.get(skill_type, &"Label")

	var level := CharacterStats.get_skill_level(selected_skill_id)
	var info := "Nv %d/%d  ·  %s" % [level, CharacterStats.MAX_SKILL_LEVEL,
		"MAX" if level >= CharacterStats.MAX_SKILL_LEVEL else "%d/%d usos para subir (y +1 punto a su rama)" % [CharacterStats.get_skill_uses(selected_skill_id), CharacterStats.get_uses_to_next_level(skill)]]
	var req_class := str(skill.get("required_class_id", ""))
	info += "  ·  %s" % ("Exclusiva de %s" % DataManager.get_class_data(req_class).get("name", req_class) if req_class != "" else "General")
	detail_info.text = info
	detail_desc.text = str(skill.get("description", ""))

	var cost := "Sin costo"
	if skill_type == "tecnica":
		cost = "Costo %d PT" % int(skill.get("tp_cost", 0))
	elif skill_type == "magia":
		cost = "Costo %d PM" % int(skill.get("mp_cost", 0))
	var category := CharacterStats.get_skill_category(skill)
	var head := "%s  ·  %s  ·  Genera %d PT  ·  Escala con %s" % [
		CharacterStats.CATEGORY_LABELS.get(category, category), cost, int(skill.get("tp_generated", 0)),
		STAT_LABELS.get(skill.get("scaling_stat", ""), skill.get("scaling_stat", ""))]
	if category == "ofensiva":
		head += "  ·  Daño aprox. %d" % CharacterStats.get_skill_damage(skill)
	detail_stats.text = head + "\n" + CharacterStats.describe_skill_effect(skill)

	var lock_reason := CharacterStats.get_skill_lock_reason(skill)
	if lock_reason != "":
		detail_lock.text = ("Bloqueada: necesitás %s." % lock_reason) if lock_reason.begins_with("Rama") or lock_reason.begins_with("Clase") \
			else "Bloqueada: primero subí %s (es la que está arriba en el árbol)." % lock_reason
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
