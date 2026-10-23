extends Button

## Casilla del inventario.

signal item_pressed(index: int)

@onready var selected_frame: Panel = $SelectedFrame

var index: int = -1

func _ready() -> void:
	pressed.connect(func(): item_pressed.emit(index))

func setup(slot_index: int, slot: Dictionary) -> void:
	index = slot_index
	if slot.is_empty():
		text = ""
		icon = null
		disabled = true
		theme_type_variation = &"BtnSlotEmpty"
		return
	var item: ItemData = slot["item"]
	text = "%s\nx%d" % [item.name, int(slot["quantity"])]
	icon = item.icon
	disabled = false
	theme_type_variation = &"BtnItem"

func set_selected(is_selected: bool) -> void:
	selected_frame.visible = is_selected
