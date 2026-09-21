extends Node

signal inventory_updated

var items: Array[Dictionary] = []
var max_slots: int = 20

func _ready() -> void:
	# Si no hay ítems cargados previa o externamente, colocamos los iniciales
	if items.size() == 0:
		_add_default_items()

func _add_default_items() -> void:
	var hp_potion = ItemData.new()
	hp_potion.name = "Poción de Vida"
	hp_potion.heal_amount = 30
	add_item(hp_potion, 3)

func add_item(item_data: ItemData, amount: int = 1) -> bool:
	for slot in items:
		if slot["item"].name == item_data.name:
			slot["quantity"] += amount
			inventory_updated.emit()
			return true

	if items.size() < max_slots:
		items.append({"item": item_data, "quantity": amount})
		inventory_updated.emit()
		return true

	return false

func use_item(index: int) -> void:
	if index >= 0 and index < items.size():
		var slot = items[index]
		var item: ItemData = slot["item"]

		if "heal_amount" in item and item.heal_amount > 0:
			CharacterStats.heal(item.heal_amount)
		if "mana_amount" in item and item.mana_amount > 0:
			CharacterStats.current_mp = min(CharacterStats.get_max_mp(), CharacterStats.current_mp + item.mana_amount)

		slot["quantity"] -= 1
		if slot["quantity"] <= 0:
			items.remove_at(index)

		inventory_updated.emit()

func to_array() -> Array:
	var result := []
	for slot in items:
		if slot.has("item") and slot["item"] != null:
			result.append({
				"name": slot["item"].name,
				"heal_amount": slot["item"].heal_amount if "heal_amount" in slot["item"] else 0,
				"quantity": slot["quantity"]
			})
	return result

func from_array(data: Array) -> void:
	# Si el servidor no devolvió ítems o devolvió un arreglo vacío, devolvemos los iniciales
	if data.size() == 0:
		items.clear()
		_add_default_items()
		return

	items.clear()
	for slot_dict in data:
		if typeof(slot_dict) == TYPE_DICTIONARY and slot_dict.has("name") and slot_dict.has("quantity"):
			var new_item = ItemData.new()
			new_item.name = str(slot_dict["name"])
			if "heal_amount" in new_item:
				new_item.heal_amount = int(slot_dict.get("heal_amount", 30))
			
			items.append({
				"item": new_item,
				"quantity": int(slot_dict["quantity"])
			})
	
	inventory_updated.emit()
