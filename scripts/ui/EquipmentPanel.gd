extends HBoxContainer

## Pestaña "Equipo" del inventario. Izquierda: lo que tenés puesto (8 espacios).
## Derecha: lo de la mochila que entra en el espacio elegido, con la diferencia de estadísticas.
## El layout vive en equipment_panel.tscn.

const EQUIP_OPTION := preload("res://scenes/ui/components/equip_option.tscn")
const DIFF_FIELDS: Array = [["atk", "ATQ"], ["def", "DEF"], ["fuerza", "FUE"], ["mente", "MEN"], ["agilidad", "AGI"], ["hp", "VID"], ["mp", "MAN"]]

@onready var gear_summary: Label = %GearSummary
@onready var slot_grid: GridContainer = %SlotGrid
@onready var options_title: Label = %OptionsTitle
@onready var option_list: VBoxContainer = %OptionList
@onready var gear_name: Label = %GearName
@onready var gear_desc: Label = %GearDesc
@onready var gear_message: Label = %GearMessage
@onready var btn_equip: Button = %BtnEquip
@onready var btn_unequip: Button = %BtnUnequip

var selected_slot: String = "main_hand"
var selected_option: int = -1 # índice en InventoryManager.items

func _ready() -> void:
	for card in slot_grid.get_children():
		card.slot_pressed.connect(_select_slot)
	btn_equip.pressed.connect(_on_equip_pressed)
	btn_unequip.pressed.connect(_on_unequip_pressed)
	CharacterStats.gear_changed.connect(_refresh_if_visible)
	CharacterStats.stats_changed.connect(_refresh_if_visible)
	InventoryManager.inventory_updated.connect(_refresh_if_visible)
	DataManager.items_updated.connect(_refresh_if_visible)
	visibility_changed.connect(_refresh_if_visible)

func _refresh_if_visible() -> void:
	if is_visible_in_tree():
		refresh()

func refresh() -> void:
	var cs := CharacterStats
	gear_summary.text = "Ataque %d  ·  Defensa %d  ·  Vida %d  ·  Maná %d" % [cs.get_attack(), cs.get_defense(), cs.get_max_hp(), cs.get_max_mp()]
	for card in slot_grid.get_children():
		card.refresh()
		card.set_selected(card.slot_id == selected_slot)
	if selected_option >= InventoryManager.items.size():
		selected_option = -1
	_refresh_options()
	_refresh_details()

func _select_slot(slot_id: String) -> void:
	selected_slot = slot_id
	selected_option = -1
	gear_message.text = ""
	refresh()

func _select_option(index: int) -> void:
	selected_option = index
	gear_message.text = ""
	for row in option_list.get_children():
		row.set_selected(row.inventory_index == index)
	_refresh_details()

# --- Lista de opciones para el espacio elegido ---
func _refresh_options() -> void:
	for child in option_list.get_children():
		option_list.remove_child(child)
		child.queue_free()
	var slot_label: String = CharacterStats.EQUIP_SLOT_LABELS.get(selected_slot, selected_slot)
	var count := 0
	var current: ItemData = CharacterStats.get_equipped_item(selected_slot)
	for i in InventoryManager.items.size():
		var entry: Dictionary = InventoryManager.items[i]
		var item: ItemData = entry["item"]
		if not CharacterStats.get_slots_for(item).has(selected_slot):
			continue
		var row := EQUIP_OPTION.instantiate()
		option_list.add_child(row)
		var reason: String = "Nivel %d" % item.required_level if CharacterStats.level < item.required_level else ""
		row.setup(i, item, int(entry["quantity"]), _diff_text(item, current), reason)
		row.set_selected(i == selected_option)
		row.option_pressed.connect(_select_option)
		count += 1
	options_title.text = "Para %s  ·  %d en la mochila" % [slot_label.to_lower(), count]
	if count == 0:
		var empty := Label.new()
		empty.text = "No tenés nada para este espacio."
		empty.theme_type_variation = &"LabelSoft"
		option_list.add_child(empty)

func _diff_text(item: ItemData, current: ItemData) -> String:
	var parts: Array[String] = []
	for pair in DIFF_FIELDS:
		var field: String = pair[0]
		var delta := int(item.get(field)) - (int(current.get(field)) if current else 0)
		if delta != 0:
			parts.append("%s%d %s" % ["+" if delta > 0 else "", delta, pair[1]])
	if item.is_weapon() and item.scaling_stat != "":
		parts.append("escala %s" % ItemData.SCALING_LABELS.get(item.scaling_stat, item.scaling_stat))
	return "  ".join(parts)

# --- Detalle y acciones ---
func _refresh_details() -> void:
	var equipped: ItemData = CharacterStats.get_equipped_item(selected_slot)
	btn_unequip.visible = equipped != null
	btn_unequip.text = "Quitar"
	if selected_option >= 0 and selected_option < InventoryManager.items.size():
		var item: ItemData = InventoryManager.items[selected_option]["item"]
		gear_name.text = item.name
		gear_name.theme_type_variation = &"LabelGold"
		gear_desc.text = item.get_summary()
		var reason: String = CharacterStats.get_equip_block_reason(item, selected_slot)
		btn_equip.visible = true
		btn_equip.disabled = reason != ""
		btn_equip.text = reason if reason != "" else ("Cambiar" if equipped else "Equipar")
		return
	btn_equip.visible = false
	if equipped:
		gear_name.text = equipped.name
		gear_name.theme_type_variation = &"LabelGold"
		gear_desc.text = equipped.get_summary()
	else:
		gear_name.text = "%s vacío" % CharacterStats.EQUIP_SLOT_LABELS.get(selected_slot, selected_slot)
		gear_name.theme_type_variation = &"LabelSoft"
		gear_desc.text = "Elegí algo de la lista para ponértelo."

func _on_equip_pressed() -> void:
	if selected_option < 0:
		return
	var reason: String = InventoryManager.equip_from_inventory(selected_option, selected_slot)
	selected_option = -1
	gear_message.text = reason
	refresh()

func _on_unequip_pressed() -> void:
	gear_message.text = InventoryManager.unequip_to_inventory(selected_slot)
	selected_option = -1
	refresh()
