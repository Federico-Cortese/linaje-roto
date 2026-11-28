extends Node

signal items_updated
signal skills_updated
signal classes_updated
signal enemies_updated
signal shops_updated
signal save_data_updated(save_data: Dictionary)

var items: Array = []
var current_save_data: Dictionary = {}

# Catálogo de habilidades indexado por id: { "warrior_basic": {...}, ... }
var skills: Dictionary = {}

# Catálogo de enemigos indexado por id
var enemies: Dictionary = {}

# Catálogo de clases indexado por id: { "marginado": {...}, "escudero": {...} }
var classes: Dictionary = {}

# Tiendas indexadas por id: { "forja_orvan": {name, keeper, greeting, items: [{item_id, price}]} }
var shops: Dictionary = {}

# --- GESTIÓN DE ÍTEMS ---
func set_items(new_items: Array) -> void:
	items = new_items
	emit_signal("items_updated")
	# Los bonus del equipo salen del catálogo
	if CharacterStats:
		CharacterStats.stats_changed.emit()

func get_item_by_id(item_id: String) -> Dictionary:
	for item in items:
		if item is Dictionary and str(item.get("id", "")) == item_id:
			return item
	return {}

# Las partidas viejas guardaban los ítems por nombre
func find_item_by_name(item_name: String) -> Dictionary:
	var wanted := item_name.strip_edges().to_lower()
	for item in items:
		if item is Dictionary and str(item.get("name", "")).strip_edges().to_lower() == wanted:
			return item
	return {}

# --- GESTIÓN DE HABILIDADES ---
const SKILL_INT_FIELDS: Array[String] = ["mp_cost", "tp_cost", "tp_generated", "power", "required_skill_level"]

func set_skills(new_skills: Array) -> void:
	skills.clear()
	for raw in new_skills:
		if typeof(raw) != TYPE_DICTIONARY or not raw.has("id"):
			continue
		var skill: Dictionary = raw.duplicate()
		# JSON entrega los números como float: los normalizamos a int
		for field in SKILL_INT_FIELDS:
			skill[field] = int(skill.get(field, 0))
		skills[str(skill["id"])] = skill
	emit_signal("skills_updated")

func get_skill(skill_id: String) -> Dictionary:
	return skills.get(skill_id, {})

# --- GESTIÓN DE ENEMIGOS ---
func set_enemies(new_enemies: Array) -> void:
	enemies.clear()
	for raw in new_enemies:
		if typeof(raw) == TYPE_DICTIONARY and raw.has("id"):
			enemies[str(raw["id"])] = raw
	emit_signal("enemies_updated")

func get_enemy(enemy_id: String) -> Dictionary:
	return enemies.get(enemy_id, {})

func get_zone_enemies(zone_id: String, include_bosses: bool = false) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for data in enemies.values():
		if str(data.get("zone_id", "")) == zone_id and (include_bosses or not bool(data.get("is_boss", false))):
			result.append(data)
	return result

# --- TIENDAS ---
func set_shops(new_shops: Array) -> void:
	shops.clear()
	for raw in new_shops:
		if raw is Dictionary and raw.has("id"):
			shops[str(raw["id"])] = raw
	emit_signal("shops_updated")

func get_shop(shop_id: String) -> Dictionary:
	return shops.get(shop_id, {})

# --- GESTIÓN DE CLASES ---
const CLASS_INT_FIELDS: Array[String] = ["tier", "passive_value", "req_level", "req_branch_level", "req_fuerza", "req_magia", "req_agilidad"]

func set_classes(new_classes: Array) -> void:
	classes.clear()
	for raw in new_classes:
		if typeof(raw) != TYPE_DICTIONARY or not raw.has("id"):
			continue
		var data: Dictionary = raw.duplicate()
		for field in CLASS_INT_FIELDS:
			data[field] = int(data.get(field, 0))
		classes[str(data["id"])] = data
	emit_signal("classes_updated")
	# Las pasivas pueden cambiar vida/maná máximos
	if CharacterStats:
		CharacterStats.stats_changed.emit()

func get_class_data(class_id: String) -> Dictionary:
	return classes.get(class_id, {})

func get_child_classes(parent_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for data in classes.values():
		if str(data.get("parent_class_id", "")) == parent_id:
			result.append(data)
	# Orden fijo: guerrero, mago, asesino y al final las sin rama (secretas)
	var order := ["guerrero", "mago", "asesino", ""]
	result.sort_custom(func(a, b): return order.find(str(a.get("focus_branch", ""))) < order.find(str(b.get("focus_branch", ""))))
	return result

# --- GESTIÓN DE PARTIDA / SAVE ---
func set_save_data(data: Dictionary) -> void:
	current_save_data = data
	
	# Sincronizamos las estadísticas del personaje si CharacterStats está disponible
	if CharacterStats:
		CharacterStats.load_from_dictionary(data)
	var inventory = data.get("inventory_data", [])
	InventoryManager.from_array(inventory if inventory is Array else [])
	QuestManager.load_from(data.get("quests", {}))

	emit_signal("save_data_updated", current_save_data)

func get_save_data() -> Dictionary:
	if CharacterStats:
		var updated_stats = CharacterStats.to_dictionary()
		for key in updated_stats:
			current_save_data[key] = updated_stats[key]
	return current_save_data
