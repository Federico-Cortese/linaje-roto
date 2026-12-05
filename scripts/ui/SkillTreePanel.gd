extends VBoxContainer

## Pestaña "Habilidades" del inventario: slots equipados + árbol en 3 columnas
## (Guerrero, Mago, Asesino) + detalle. El layout vive en skill_tree_panel.tscn.

const TYPE_LABELS: Dictionary = {"basico": "Básico", "tecnica": "Técnica", "magia": "Magia"}
const TYPE_ORDER: Array[String] = ["basico", "tecnica", "magia"]
const STAT_LABELS: Dictionary = {"fuerza": "Fuerza", "magia": "Mente", "mente": "Mente", "agilidad": "Agilidad"}
const SLOT_LABELS: Dictionary = {
	"basic": "Básico",
	"technique_1": "Espacio 1", "magic_1": "Espacio 2", "technique_2": "Espacio 3",
	"magic_2": "Espacio 4", "technique_3": "Espacio 5", "magic_3": "Espacio 6",
}

@onready var slots_box: HBoxContainer = %SlotsBox
@onready var columns: Array = [%ColGuerrero, %ColMago, %ColAsesino]
@onready var detail_name: Label = %DetailName
@onready var detail_info: Label = %DetailInfo
@onready var detail_desc: Label = %DetailDesc
@onready var detail_stats: Label = %DetailStats
@onready var detail_lock: Label = %DetailLock
@onready var detail_actions: HFlowContainer = %DetailActions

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
	# hasta 6 botones (uno por espacio, para cambiar cuando están todos ocupados)
	while detail_actions.get_child_count() < CharacterStats.FREE_SLOTS.size():
		var extra: Button = detail_actions.get_child(0).duplicate()
		extra.name = "Action%d" % (detail_actions.get_child_count() + 1)
		detail_actions.add_child(extra)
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
	var cd := CharacterStats.get_skill_cooldown(skill)
	if cd > 0:
		head += "  ·  Recarga %d turno%s" % [cd, "" if cd == 1 else "s"]
	detail_stats.text = head + "\n" + CharacterStats.describe_skill_effect(skill)

	var lock_reason := CharacterStats.get_skill_lock_reason(skill)
	if lock_reason != "":
		detail_lock.text = ("Bloqueada: necesitás %s." % lock_reason) if lock_reason.begins_with("Rama") or lock_reason.begins_with("Clase") \
			else "Bloqueada: primero subí %s (es la que está arriba en el árbol)." % lock_reason
		detail_lock.visible = true
		return

	# El básico va en su lugar fijo; las técnicas y magias, en cualquiera de los 6 espacios
	if skill_type == "basico":
		var here_b: bool = CharacterStats.equipped_skills["basic"] == selected_skill_id
		_add_action("basic", "En Básico" if here_b else "Equipar como básico", here_b, &"BtnSave")
		return
	var at := ""
	for slot in CharacterStats.FREE_SLOTS:
		if CharacterStats.equipped_skills[slot] == selected_skill_id:
			at = slot
	if at != "":
		if CharacterStats.is_required_slot(at):
			_add_action(at, "En %s" % SLOT_LABELS[at], true, &"BtnSave")
		else:
			_add_action(at, "Quitar de %s" % SLOT_LABELS[at], false, &"BtnFlee")
		return
	var empty := CharacterStats.first_empty_slot()
	if empty != "":
		_add_action(empty, "Equipar en %s" % SLOT_LABELS[empty], false, &"BtnSave")
		return
	# todos ocupados: elegí cuál reemplazar
	for slot in CharacterStats.unlocked_free_slots():
		var cur: Dictionary = DataManager.get_skill(CharacterStats.equipped_skills[slot])
		_add_action(slot, "Cambiar por %s" % str(cur.get("name", SLOT_LABELS[slot])), false, &"BtnSave")

func _add_action(slot: String, text: String, disabled: bool, variation: StringName) -> void:
	var index := _action_slots.size()
	if index >= detail_actions.get_child_count():
		return
	var button: Button = detail_actions.get_child(index)
	button.visible = true
	button.disabled = disabled
	button.text = text
	button.theme_type_variation = variation
	_action_slots.append(slot)

func _on_action_pressed(index: int) -> void:
	if index >= _action_slots.size():
		return
	var slot := _action_slots[index]
	if CharacterStats.equipped_skills[slot] == selected_skill_id:
		CharacterStats.unequip_slot(slot)
	else:
		CharacterStats.equip_skill(slot, selected_skill_id)
