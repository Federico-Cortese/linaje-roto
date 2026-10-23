extends HBoxContainer

## Barra con etiqueta "Vida 120/150". El color sale de la variación del Theme puesta en %Bar.

@export var label_text: String = "Vida"
## Variación del Theme para la barra (BarHP, BarMP, BarTP, BarXP...)
@export var bar_style: StringName = &"BarHP"

@onready var value_label: Label = %Label
@onready var bar: ProgressBar = %Bar

func _ready() -> void:
	bar.theme_type_variation = bar_style

func set_value(value: int, max_value: int) -> void:
	value_label.text = "%s %d/%d" % [label_text, value, max_value]
	bar.max_value = max_value
	bar.value = value
