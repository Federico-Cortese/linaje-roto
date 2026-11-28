extends Button

## Fila de la lista "qué puedo ponerme acá": ícono, nombre y cuánto cambia cada estadística.

signal option_pressed(inventory_index: int)

@onready var item_icon: TextureRect = %ItemIcon
@onready var item_name: Label = %ItemName
@onready var diff_label: Label = %DiffLabel
@onready var selected_frame: Panel = %SelectedFrame

var inventory_index: int = -1

func _ready() -> void:
	pressed.connect(func(): option_pressed.emit(inventory_index))

func setup(index: int, item: ItemData, quantity: int, diff_text: String, blocked_reason: String) -> void:
	inventory_index = index
	item_icon.texture = item.icon
	item_name.text = item.name if quantity <= 1 else "%s  x%d" % [item.name, quantity]
	if blocked_reason != "":
		diff_label.text = blocked_reason
		diff_label.theme_type_variation = &"LabelMissing"
	else:
		diff_label.text = diff_text if diff_text != "" else "Sin cambios"
		diff_label.theme_type_variation = &"LabelOk" if diff_text.begins_with("+") else &"LabelSoft"
	UIStyle.fit_row(self, 58.0)

func set_selected(is_selected: bool) -> void:
	selected_frame.visible = is_selected
