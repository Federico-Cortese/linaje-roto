extends Node

# Lista de objetos (Almacena Diccionarios: {"item": Item, "quantity": int})
var items: Array[Dictionary] = []
var max_slots: int = 20

# Agregar un objeto al inventario
func add_item(item: Item, quantity: int = 1) -> bool:
	# Buscar si el objeto ya existe para apilarlo
	for slot in items:
		if slot["item"].id == item.id:
			slot["quantity"] += quantity
			return true
	
	# Si no existe, revisar si hay espacio en el inventario
	if items.size() < max_slots:
		items.append({"item": item, "quantity": quantity})
		return true
		
	return false # Inventario lleno

# Usar un objeto por su índice en la lista
func use_item(index: int) -> bool:
	if index < 0 or index >= items.size():
		return false
		
	var slot = items[index]
	var item: Item = slot["item"]
	
	if item.use():
		slot["quantity"] -= 1
		if slot["quantity"] <= 0:
			items.remove_at(index)
		return true
		
	return false
