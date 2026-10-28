extends Node

## Misiones. El catálogo viene del servidor (pestaña Misiones del backoffice);
## el progreso del jugador se guarda en la partida.
##   Estados: available (se puede aceptar) · active (en curso) · ready (cumplida, falta reclamar) · done (completada)

signal quests_changed
signal quest_ready(quest_id: String)

# Catálogo: { id: {...} } en el orden del backoffice
var catalog: Dictionary = {}
var order: Array[String] = []
# Progreso: { id: {"status": "active" | "done", "progress": int} }
var state: Dictionary = {}

func _ready() -> void:
	InventoryManager.inventory_updated.connect(_on_inventory_changed)

# --- Catálogo ---
func set_quests(data: Array) -> void:
	catalog.clear()
	order.clear()
	for raw in data:
		if raw is Dictionary and raw.has("id"):
			catalog[str(raw["id"])] = raw
			order.append(str(raw["id"]))
	quests_changed.emit()

func get_quest(quest_id: String) -> Dictionary:
	return catalog.get(quest_id, {})

# --- Estado ---
func get_status(quest_id: String) -> String:
	var q := get_quest(quest_id)
	if q.is_empty():
		return "none"
	var s: Dictionary = state.get(quest_id, {})
	match str(s.get("status", "")):
		"done":
			return "done"
		"active":
			return "ready" if is_complete(quest_id) else "active"
	var req := str(q.get("required_quest_id", ""))
	if req != "" and get_status(req) != "done":
		return "locked"
	if CharacterStats.level < int(q.get("min_level", 1)):
		return "locked"
	return "available"

func get_progress(quest_id: String) -> int:
	var q := get_quest(quest_id)
	if str(q.get("objective", "kill")) == "collect":
		return InventoryManager.count_item(str(q.get("target_id", "")))
	return int(state.get(quest_id, {}).get("progress", 0))

func get_amount(quest_id: String) -> int:
	return maxi(1, int(get_quest(quest_id).get("amount", 1)))

func is_complete(quest_id: String) -> bool:
	return get_progress(quest_id) >= get_amount(quest_id)

func quests_of(giver: String) -> Array[String]:
	var result: Array[String] = []
	for id in order:
		if str(catalog[id].get("giver", "")) == giver:
			result.append(id)
	return result

func quests_with_status(status: String) -> Array[String]:
	var result: Array[String] = []
	for id in order:
		if get_status(id) == status:
			result.append(id)
	return result

# Lo que muestra la marca sobre la cabeza del NPC: ready > available > active > ""
func marker_for(giver: String) -> String:
	var statuses := quests_of(giver).map(func(id): return get_status(id))
	for s in ["ready", "available", "active"]:
		if statuses.has(s):
			return s
	return ""

# --- Acciones ---
func accept(quest_id: String) -> void:
	if get_status(quest_id) != "available":
		return
	state[quest_id] = {"status": "active", "progress": 0}
	AudioManager.play_sfx("quest_accept")
	quests_changed.emit()

# Entrega la misión: saca los materiales (si es de juntar) y da la recompensa.
# Devuelve el texto de las recompensas o "" si no se pudo.
func claim(quest_id: String) -> String:
	if get_status(quest_id) != "ready":
		return ""
	var q := get_quest(quest_id)
	if str(q.get("objective", "kill")) == "collect":
		if not InventoryManager.remove_item_by_id(str(q.get("target_id", "")), get_amount(quest_id)):
			return ""
	state[quest_id] = {"status": "done", "progress": get_amount(quest_id)}
	AudioManager.play_sfx("quest_claim")
	var parts: Array[String] = []
	var gold := int(q.get("reward_gold", 0))
	if gold > 0:
		CharacterStats.add_gold(gold)
		parts.append("%d de oro" % gold)
	var xp := int(q.get("reward_xp", 0))
	if xp > 0:
		CharacterStats.add_xp(xp)
		parts.append("%d de XP" % xp)
	var item_id := str(q.get("reward_item_id", ""))
	if item_id != "":
		var qty := maxi(1, int(q.get("reward_item_qty", 1)))
		var item := InventoryManager.make_item(item_id)
		if item:
			InventoryManager.add_item(item, qty)
			parts.append("%s x%d" % [item.name, qty] if qty > 1 else item.name)
	quests_changed.emit()
	GameFlow.save_game()
	return ", ".join(parts)

func reward_text(quest_id: String) -> String:
	var q := get_quest(quest_id)
	var parts: Array[String] = []
	if int(q.get("reward_gold", 0)) > 0:
		parts.append("%d de oro" % int(q["reward_gold"]))
	if int(q.get("reward_xp", 0)) > 0:
		parts.append("%d XP" % int(q["reward_xp"]))
	var item_id := str(q.get("reward_item_id", ""))
	if item_id != "":
		var data: Dictionary = DataManager.get_item_by_id(item_id)
		var qty := maxi(1, int(q.get("reward_item_qty", 1)))
		var item_name := str(data.get("name", item_id))
		parts.append("%s x%d" % [item_name, qty] if qty > 1 else item_name)
	return ", ".join(parts)

# "Slime 3/5" o "Gel de slime 2/4"
func objective_text(quest_id: String) -> String:
	var q := get_quest(quest_id)
	var target := str(q.get("target_id", ""))
	var name := target
	if str(q.get("objective", "kill")) == "collect":
		name = str(DataManager.get_item_by_id(target).get("name", target))
		return "Juntá %s: %d/%d" % [name, mini(get_progress(quest_id), get_amount(quest_id)), get_amount(quest_id)]
	name = str(DataManager.get_enemy(target).get("name", target))
	return "Vencé a %s: %d/%d" % [name, mini(get_progress(quest_id), get_amount(quest_id)), get_amount(quest_id)]

# --- Eventos del juego ---
func on_enemy_killed(enemy_id: String) -> void:
	var changed := false
	for id in order:
		var q: Dictionary = catalog[id]
		if str(q.get("objective", "kill")) != "kill" or str(q.get("target_id", "")) != enemy_id:
			continue
		var s: Dictionary = state.get(id, {})
		if str(s.get("status", "")) != "active":
			continue
		var before := int(s.get("progress", 0))
		s["progress"] = mini(before + 1, get_amount(id))
		state[id] = s
		changed = true
		if before < get_amount(id) and int(s["progress"]) >= get_amount(id):
			quest_ready.emit(id)
			AudioManager.play_sfx("quest_ready")
	if changed:
		quests_changed.emit()

func _on_inventory_changed() -> void:
	for id in order:
		if str(catalog[id].get("objective", "")) == "collect" and str(state.get(id, {}).get("status", "")) == "active":
			quests_changed.emit()
			return

# --- Guardado ---
func to_dictionary() -> Dictionary:
	return state.duplicate(true)

func load_from(data) -> void:
	state.clear()
	if data is Dictionary:
		for k in data:
			if data[k] is Dictionary:
				state[str(k)] = {"status": str(data[k].get("status", "active")), "progress": int(data[k].get("progress", 0))}
	quests_changed.emit()

func reset() -> void:
	state.clear()
	quests_changed.emit()
