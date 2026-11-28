extends Button

## Fila de la lista de misiones: nombre y progreso.

const QuestPanelNames := preload("res://scripts/ui/QuestPanelNames.gd")

signal entry_pressed(quest_id: String)

@onready var quest_name: Label = %QuestName
@onready var sub_label: Label = %SubLabel
@onready var selected_frame: Panel = %SelectedFrame

var quest_id: String = ""

func _ready() -> void:
	pressed.connect(func(): entry_pressed.emit(quest_id))

func setup(id: String) -> void:
	quest_id = id
	var q: Dictionary = QuestManager.get_quest(id)
	quest_name.text = str(q.get("name", id))
	match QuestManager.get_status(id):
		"ready":
			sub_label.text = "¡Cumplida! Volvé con %s" % QuestPanelNames.giver_name(str(q.get("giver", "")))
			sub_label.theme_type_variation = &"LabelGold"
		"done":
			sub_label.text = "Completada"
			sub_label.theme_type_variation = &"LabelOk"
		_:
			sub_label.text = QuestManager.objective_text(id)
			sub_label.theme_type_variation = &"LabelSoft"
	UIStyle.fit_row(self, 58.0)

func set_selected(is_selected: bool) -> void:
	selected_frame.visible = is_selected
