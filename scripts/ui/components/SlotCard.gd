extends Button

## Casilla de un slot equipado (Básico, Técnica 1..4, Magia 1..4).

signal skill_pressed(skill_id: String)

@export var slot: String = "basic"
@export var label_text: String = "Básico"

@onready var selected_frame: Panel = $SelectedFrame

var skill_id: String = ""

func _ready() -> void:
	pressed.connect(func():
		if skill_id != "":
			skill_pressed.emit(skill_id))

func refresh(selected_id: String) -> void:
	skill_id = CharacterStats.equipped_skills.get(slot, "")
	var skill: Dictionary = DataManager.get_skill(skill_id)
	if not CharacterStats.is_slot_unlocked(slot):
		text = "%s\nNivel %d" % [label_text, CharacterStats.get_slot_unlock_level(slot)]
		disabled = true
		theme_type_variation = &"BtnLocked"
		skill_id = ""
	elif skill.is_empty():
		text = "%s\nVacío" % label_text
		disabled = false
		theme_type_variation = &"BtnEmpty"
		skill_id = ""
	else:
		text = "%s\n%s" % [label_text, skill.get("name", skill_id)]
		disabled = false
		theme_type_variation = UIStyle.TYPE_BUTTON.get(CharacterStats.SLOT_TYPES[slot], &"BtnLocked")
	selected_frame.visible = skill_id != "" and skill_id == selected_id
