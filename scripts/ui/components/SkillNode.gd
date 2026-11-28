extends Button

## Botón de una habilidad en el árbol. Muestra nombre, nivel o bloqueo, y marcos de seleccionado/equipado.

signal skill_pressed(skill_id: String)

@onready var selected_frame: Panel = $SelectedFrame
@onready var equipped_frame: Panel = $EquippedFrame

var skill_id: String = ""
var _skill: Dictionary = {}

func _ready() -> void:
	pressed.connect(func(): skill_pressed.emit(skill_id))
	refresh()

func setup(skill: Dictionary) -> void:
	_skill = skill
	skill_id = str(skill.get("id", ""))
	if is_node_ready():
		refresh()

func refresh() -> void:
	if _skill.is_empty():
		return
	var lock_reason := CharacterStats.get_skill_lock_reason(_skill)
	var second_line := "Nv %d" % CharacterStats.get_skill_level(skill_id)
	if lock_reason != "":
		# La que pide otra habilidad antes dice "Falta la anterior"; el detalle explica cuál
		second_line = lock_reason if lock_reason.begins_with("Rama") or lock_reason.begins_with("Clase") else "Falta la anterior"
	elif str(_skill.get("required_class_id", "")) != "":
		second_line += " · Exclusiva"
	text = "%s\n%s" % [_skill.get("name", skill_id), second_line]
	tooltip_text = str(_skill.get("description", ""))

	var styles: Dictionary = UIStyle.TYPE_BUTTON_LOCKED if lock_reason != "" else UIStyle.TYPE_BUTTON
	theme_type_variation = styles.get(_skill.get("skill_type", ""), &"BtnLocked")
	equipped_frame.visible = CharacterStats.is_skill_equipped(skill_id)

func set_selected(is_selected: bool) -> void:
	selected_frame.visible = is_selected
