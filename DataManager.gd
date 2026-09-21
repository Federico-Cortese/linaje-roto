extends Node

signal items_updated
signal save_data_updated(save_data: Dictionary)

var items: Array = []
var current_save_data: Dictionary = {}

# --- GESTIÓN DE ÍTEMS ---
func set_items(new_items: Array) -> void:
	items = new_items
	emit_signal("items_updated")

func get_item_by_id(item_id: int) -> Dictionary:
	for item in items:
		if int(item.get("id", -1)) == item_id:
			return item
	return {}

# --- GESTIÓN DE PARTIDA / SAVE ---
func set_save_data(data: Dictionary) -> void:
	current_save_data = data
	
	# Sincronizamos las estadísticas del personaje si CharacterStats está disponible
	if CharacterStats:
		CharacterStats.load_from_dictionary(data)
		
	emit_signal("save_data_updated", current_save_data)

func get_save_data() -> Dictionary:
	if CharacterStats:
		var updated_stats = CharacterStats.to_dictionary()
		for key in updated_stats:
			current_save_data[key] = updated_stats[key]
	return current_save_data
