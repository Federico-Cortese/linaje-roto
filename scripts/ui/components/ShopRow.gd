extends Button

## Fila de la tienda: ícono, nombre, detalle corto y precio.

signal row_pressed(index: int)

@onready var item_icon: TextureRect = %ItemIcon
@onready var item_name: Label = %ItemName
@onready var detail_label: Label = %DetailLabel
@onready var price_label: Label = %PriceLabel
@onready var selected_frame: Panel = %SelectedFrame

var index: int = -1

func _ready() -> void:
	pressed.connect(func(): row_pressed.emit(index))

func setup(row_index: int, item: ItemData, detail: String, price: int, affordable: bool, warn: String = "") -> void:
	index = row_index
	item_icon.texture = item.icon
	item_name.text = item.name
	if warn != "":
		detail_label.text = warn
		detail_label.theme_type_variation = &"LabelMissing"
	else:
		detail_label.text = detail
		detail_label.theme_type_variation = &"LabelOk" if detail.begins_with("+") else &"LabelSoft"
	price_label.text = "%d oro" % price
	price_label.theme_type_variation = &"LabelGold" if affordable else &"LabelMissing"
	UIStyle.fit_row(self, 60.0)

func set_selected(is_selected: bool) -> void:
	selected_frame.visible = is_selected
