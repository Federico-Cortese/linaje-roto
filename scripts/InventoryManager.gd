extends Node

# Emitir esta señal avisa a la UI que debe redibujarse cuando cambia el inventario
signal inventory_updated

# Estructura del inventario: Lista de diccionarios [{"item": ItemResource, "quantity": int}]
var items: Array[Dictionary] = []
var max_slots: int = 20

func _ready() -> void:
	# Carga inicial de prueba para tener objetos al abrir el menú
	var hp_potion = ItemData.new()
	hp_potion.name = "Poción de Vida"
	hp_potion.heal_amount = 30
	
	add_item(hp_potion, 3)

# Agregar un objeto al inventario (apila si ya existe)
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

	return false # Inventario lleno

# Usar un objeto desde el menú según su índice en la lista
func use_item(index: int) -> void:
	if index >= 0 and index < items.size():
		var slot = items[index]
		var item: ItemData = slot["item"]

		# Aplicar efectos del objeto sobre las estadísticas
		if item.heal_amount > 0:
			CharacterStats.heal(item.heal_amount)
		if item.mana_amount > 0:
			CharacterStats.current_mp = min(CharacterStats.get_max_mp(), CharacterStats.current_mp + item.mana_amount)

		# Reducir cantidad o remover de la lista si llega a 0
		slot["quantity"] -= 1
		if slot["quantity"] <= 0:
			items.remove_at(index)

		inventory_updated.emit()
