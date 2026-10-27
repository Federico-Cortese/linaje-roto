extends Button

## Casilla de equipo (casco, pechera, manos...). Muestra el ítem puesto en ese espacio.

signal slot_pressed(slot_id: String)

@export var slot_id: String = "main_hand"

@onready var item_icon: TextureRect = %ItemIcon
@onready var slot_name: Label = %SlotName
@onready var item_name: Label = %ItemName
@onready var selected_frame: Panel = %SelectedFrame

func _ready() -> void:
	pressed.connect(func(): slot_pressed.emit(slot_id))
	refresh()

func refresh() -> void:
	if not is_node_ready():
		return
	slot_name.text = CharacterStats.EQUIP_SLOT_LABELS.get(slot_id, slot_id)
	var item: ItemData = CharacterStats.get_equipped_item(slot_id)
	if item == null:
		item_name.text = "Vacío"
		item_name.theme_type_variation = &"LabelSoft"
		item_icon.texture = null
		theme_type_variation = &"BtnSlotEmpty"
	else:
		item_name.text = item.name
		item_name.theme_type_variation = &""
		item_icon.texture = item.icon
		theme_type_variation = &"BtnItem"

func set_selected(is_selected: bool) -> void:
	selected_frame.visible = is_selected
