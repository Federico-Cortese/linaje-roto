extends PanelContainer

## Menú de objetos en combate: lista los consumibles de la mochila.
## Elegir uno lo usa y gasta el turno; "Volver" regresa al anillo de acciones.
## El layout vive en battle_item_menu.tscn.

signal item_chosen(inventory_index: int)
signal cancelled

const OPTION := preload("res://scenes/ui/components/equip_option.tscn")

@onready var list: VBoxContainer = %List
@onready var empty_label: Label = %EmptyLabel
@onready var btn_back: Button = %BtnBack

func _ready() -> void:
	visible = false
	btn_back.pressed.connect(func():
		visible = false
		cancelled.emit())

func has_consumables() -> bool:
	for slot in InventoryManager.items:
		if (slot["item"] as ItemData).is_consumable():
			return true
	return false

func open() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var full_hp := CharacterStats.current_hp >= CharacterStats.get_max_hp()
	var full_mp := CharacterStats.current_mp >= CharacterStats.get_max_mp()
	var count := 0
	for i in InventoryManager.items.size():
		var slot: Dictionary = InventoryManager.items[i]
		var item: ItemData = slot["item"]
		if not item.is_consumable():
			continue
		var useless := (not item.restores_hp() or full_hp) and (not item.restores_mp() or full_mp) and not item.cleanses and not item.dispels
		var row := OPTION.instantiate()
		list.add_child(row)
		row.setup(i, item, int(slot["quantity"]), "  ·  ".join(item.get_bonus_lines()), "Ya estás al máximo" if useless else "")
		row.disabled = useless
		row.option_pressed.connect(_choose)
		count += 1
	empty_label.visible = count == 0
	visible = true

func _choose(index: int) -> void:
	visible = false
	item_chosen.emit(index)
