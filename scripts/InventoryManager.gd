extends Node

signal inventory_updated

# Cada espacio: {"id": item_id, "item": ItemData, "quantity": int}
var items: Array[Dictionary] = []
var max_slots: int = 20
var _kit_pending: bool = false

# Kit inicial: lo de "equipped" va puesto, el resto a la mochila.
const STARTER_EQUIPPED: Dictionary = {"main_hand": "espada_oxidada", "chest": "tunica_lino"}
const STARTER_ITEMS: Dictionary = {"baston_aprendiz": 1, "daga_gastada": 1, "pocion_vida": 3, "pocion_mana": 1}

func _ready() -> void:
	DataManager.items_updated.connect(_resolve_all)

# --- Catálogo ---
func make_item(item_id: String) -> ItemData:
	var data: Dictionary = DataManager.get_item_by_id(item_id)
	if data.is_empty():
		return null
	return ItemData.from_dict(data)

# Cuando llega (o cambia) el catálogo, se rearman los ItemData con los datos nuevos
func _resolve_all() -> void:
	for slot in items:
		var id: String = slot.get("id", "")
		if id == "":
			var data: Dictionary = DataManager.find_item_by_name(slot["item"].name)
			if data.is_empty():
				continue
			id = str(data["id"])
			slot["id"] = id
		var fresh := make_item(id)
		if fresh:
			slot["item"] = fresh
	_merge_duplicates()
	if _kit_pending and not DataManager.items.is_empty():
		_kit_pending = false
		give_starter_kit()
	inventory_updated.emit()

func _merge_duplicates() -> void:
	var seen := {}
	var merged: Array[Dictionary] = []
	for slot in items:
		var key: String = slot["id"] if slot["id"] != "" else "name:" + slot["item"].name
		if seen.has(key):
			seen[key]["quantity"] += slot["quantity"]
		else:
			seen[key] = slot
			merged.append(slot)
	items = merged

# --- Altas y bajas ---
func add_item(item_data: ItemData, amount: int = 1) -> bool:
	var key := item_data.id
	for slot in items:
		if (key != "" and slot["id"] == key) or (key == "" and slot["item"].name == item_data.name):
			slot["quantity"] += amount
			inventory_updated.emit()
			return true
	if items.size() < max_slots:
		items.append({"id": key, "item": item_data, "quantity": amount})
		inventory_updated.emit()
		return true
	return false

func add_item_by_id(item_id: String, amount: int = 1) -> bool:
	var item := make_item(item_id)
	return item != null and add_item(item, amount)

func remove_at(index: int, amount: int = 1) -> void:
	if index < 0 or index >= items.size():
		return
	items[index]["quantity"] -= amount
	if items[index]["quantity"] <= 0:
		items.remove_at(index)
	inventory_updated.emit()

func find_index(item_id: String) -> int:
	for i in items.size():
		if items[i]["id"] == item_id:
			return i
	return -1

func is_full() -> bool:
	return items.size() >= max_slots

# --- Uso ---
func use_item(index: int) -> void:
	if index < 0 or index >= items.size():
		return
	var item: ItemData = items[index]["item"]
	if item.is_equippable():
		equip_from_inventory(index)
		return
	if item.is_material():
		return
	if item.restores_hp():
		CharacterStats.heal(item.heal_for(CharacterStats.get_max_hp()))
	if item.restores_mp():
		CharacterStats.current_mp = mini(CharacterStats.get_max_mp(), CharacterStats.current_mp + item.mana_for(CharacterStats.get_max_mp()))
		CharacterStats.stats_changed.emit()
	remove_at(index)

# Mejor poción para usar en combate: la que más cura lo que falta (vida primero)
func get_best_consumable_index() -> int:
	var missing_hp: int = CharacterStats.get_max_hp() - CharacterStats.current_hp
	var missing_mp: int = CharacterStats.get_max_mp() - CharacterStats.current_mp
	var best := -1
	var best_score := 0.0
	for i in items.size():
		var item: ItemData = items[i]["item"]
		if not item.is_consumable():
			continue
		var score: float = mini(item.heal_for(CharacterStats.get_max_hp()), missing_hp) * 1.0 + mini(item.mana_for(CharacterStats.get_max_mp()), missing_mp) * 0.8
		if score > best_score:
			best_score = score
			best = i
	return best

# --- Equipar ---
# Saca 1 de la mochila y lo pone en el espacio. Lo que estaba puesto vuelve a la mochila.
# Devuelve "" si salió bien, o el motivo si no se pudo.
func equip_from_inventory(index: int, target_slot: String = "") -> String:
	if index < 0 or index >= items.size():
		return "No existe ese objeto."
	var item: ItemData = items[index]["item"]
	var slot: String = target_slot if target_slot != "" else CharacterStats.get_default_slot_for(item)
	var reason: String = CharacterStats.get_equip_block_reason(item, slot)
	if reason != "":
		return reason
	var previous: String = CharacterStats.equipment.get(slot, "")
	remove_at(index)
	CharacterStats.set_equipment_slot(slot, item.id)
	if previous != "":
		add_item_by_id(previous)
	inventory_updated.emit()
	return ""

func unequip_to_inventory(slot: String) -> String:
	var current: String = CharacterStats.equipment.get(slot, "")
	if current == "":
		return ""
	if is_full() and find_index(current) < 0:
		return "La mochila está llena."
	CharacterStats.set_equipment_slot(slot, "")
	add_item_by_id(current)
	return ""

# --- Guardado ---
func to_array() -> Array:
	var result := []
	for slot in items:
		if slot.get("item") == null:
			continue
		var entry := {"quantity": slot["quantity"], "name": slot["item"].name}
		if slot["id"] != "":
			entry["id"] = slot["id"]
		else:
			entry["heal_amount"] = slot["item"].hp
		result.append(entry)
	return result

func from_array(data: Array) -> void:
	items.clear()
	for entry in data:
		if typeof(entry) != TYPE_DICTIONARY or not entry.has("quantity"):
			continue
		var qty := int(entry["quantity"])
		if qty <= 0:
			continue
		var item: ItemData = null
		var id := str(entry.get("id", ""))
		if id != "":
			item = make_item(id)
		if item == null and entry.has("name"):
			# Partidas viejas guardaban solo el nombre: lo buscamos en el catálogo
			var found: Dictionary = DataManager.find_item_by_name(str(entry["name"]))
			if not found.is_empty():
				item = ItemData.from_dict(found)
				id = item.id
		if item == null:
			item = ItemData.new()
			item.id = id
			item.name = str(entry.get("name", "Objeto"))
			item.hp = int(entry.get("heal_amount", 0))
		items.append({"id": item.id, "item": item, "quantity": qty})
	_merge_duplicates()
	if not CharacterStats.has_received_starter_kit():
		if DataManager.items.is_empty():
			_kit_pending = true # se entrega cuando llegue el catálogo
		else:
			give_starter_kit()
	inventory_updated.emit()

# Partida nueva: mochila vacía + kit inicial
func reset() -> void:
	items.clear()
	_kit_pending = false
	if DataManager.items.is_empty():
		_kit_pending = true
	else:
		give_starter_kit()
	inventory_updated.emit()

# Cantidad total de un ítem en la mochila
func count_item(item_id: String) -> int:
	var total := 0
	for slot in items:
		if slot["id"] == item_id:
			total += int(slot["quantity"])
	return total

# Saca `amount` unidades de un ítem (para entregar materiales en misiones)
func remove_item_by_id(item_id: String, amount: int) -> bool:
	if count_item(item_id) < amount:
		return false
	var left := amount
	for i in range(items.size() - 1, -1, -1):
		if left <= 0:
			break
		if items[i]["id"] != item_id:
			continue
		var take := mini(left, int(items[i]["quantity"]))
		items[i]["quantity"] = int(items[i]["quantity"]) - take
		left -= take
		if int(items[i]["quantity"]) <= 0:
			items.remove_at(i)
	inventory_updated.emit()
	return true

# Precio de venta: la mitad del valor (mínimo 1)
func get_sell_price(item: ItemData) -> int:
	return maxi(1, item.value / 2)

func give_starter_kit() -> void:
	for slot in STARTER_EQUIPPED:
		if CharacterStats.equipment.get(slot, "") == "":
			CharacterStats.set_equipment_slot(slot, STARTER_EQUIPPED[slot])
	for item_id in STARTER_ITEMS:
		add_item_by_id(item_id, STARTER_ITEMS[item_id])
	CharacterStats.mark_starter_kit_received()
