extends HBoxContainer

## Fila de un atributo (Fuerza, Mente, Agilidad) con su botón "+".

@export var stat_id: String = "fuerza"
@export var label_text: String = "Fuerza"
@export var hint_text: String = ""

@onready var chip: PanelContainer = %Chip
@onready var name_label: Label = %Name
@onready var hint_label: Label = %Hint
@onready var value_label: Label = %Value
@onready var btn_plus: Button = %BtnPlus

const VALUE_STYLES: Dictionary = {"fuerza": &"LabelGuerrero", "magia": &"LabelMago", "agilidad": &"LabelAsesino"}

func _ready() -> void:
	chip.theme_type_variation = UIStyle.stat("PanelChip", stat_id)
	value_label.theme_type_variation = VALUE_STYLES.get(stat_id, &"Label")
	name_label.text = label_text
	hint_label.text = hint_text
	btn_plus.pressed.connect(func(): CharacterStats.add_stat_point(stat_id))
	refresh()

func refresh() -> void:
	value_label.text = str(CharacterStats.get_stat_value(stat_id))
	btn_plus.disabled = CharacterStats.stat_points <= 0
