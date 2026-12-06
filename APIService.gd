extends Node

## Versión sin internet: todo vive adentro del juego y del dispositivo.
##  - El catálogo (ítems, habilidades, clases, enemigos, tiendas y misiones) viene en res://data/*.json,
##    exportado de la base con tools/offline (mismo formato que respondía el servidor).
##  - Las partidas (hasta 3) se guardan en user://partidas/partida_N.json.
## Mantiene las mismas señales y funciones que la versión online, así el resto del juego no cambia.

signal game_loaded(save_data: Dictionary)
signal load_failed(response_code: int)
signal items_loaded(items_data: Array)
signal skills_loaded(skills_data: Array)
signal classes_loaded(classes_data: Array)
signal enemies_loaded(enemies_data: Array)
signal shops_loaded(shops_data: Array)
signal quests_loaded(quests_data: Array)
signal game_saved(ok: bool)
signal account_deleted(ok: bool, response_code: int)
## Partidas guardadas (resumen de cada una), para elegir cuál jugar
signal saves_listed(saves: Array)
signal save_deleted(ok: bool)

const MAX_SLOTS := 3
const DATA_DIR := "res://data/"
const SAVE_DIR := "user://partidas/"

## Partida que se está jugando (1, 2 o 3): ahí se carga y se guarda
var current_slot: int = 1

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)

# ---------------- Catálogo ----------------
func _read_catalog(name: String) -> Array:
	var path := DATA_DIR + name + ".json"
	if not FileAccess.file_exists(path):
		push_error("Falta el catálogo: " + path)
		return []
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Array else []

## Carga todo el catálogo de una vez (lo que antes eran 6 pedidos al servidor).
func load_catalog() -> void:
	DataManager.set_items(_read_catalog("items"))
	DataManager.set_skills(_read_catalog("skills"))
	DataManager.set_classes(_read_catalog("classes"))
	DataManager.set_enemies(_read_catalog("enemies"))
	DataManager.set_shops(_read_catalog("shops"))
	QuestManager.set_quests(_read_catalog("quests"))

func fetch_items() -> void: items_loaded.emit.call_deferred(_read_catalog("items"))
func fetch_skills() -> void: skills_loaded.emit.call_deferred(_read_catalog("skills"))
func fetch_classes() -> void: classes_loaded.emit.call_deferred(_read_catalog("classes"))
func fetch_enemies() -> void: enemies_loaded.emit.call_deferred(_read_catalog("enemies"))
func fetch_shops() -> void: shops_loaded.emit.call_deferred(_read_catalog("shops"))
func fetch_quests() -> void: quests_loaded.emit.call_deferred(_read_catalog("quests"))

# ---------------- Partidas ----------------
func _slot_path(slot: int) -> String:
	return SAVE_DIR + "partida_%d.json" % clampi(slot, 1, MAX_SLOTS)

func _read_slot(slot: int) -> Dictionary:
	var path := _slot_path(slot)
	if not FileAccess.file_exists(path):
		# Si el último guardado se cortó a la mitad, queda la copia anterior
		path += ".bak"
		if not FileAccess.file_exists(path):
			return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data if data is Dictionary else {}

## La misma partida vacía que creaba el servidor (Marginado, nivel 1).
func _default_save(slot: int) -> Dictionary:
	return {
		"slot": slot, "level": 1, "experience": 0, "fuerza": 10, "magia": 10, "agilidad": 10, "stat_points": 0,
		"position_x": 0, "position_y": 0, "inventory_data": [], "current_class_id": "marginado",
		"warrior_level": 1, "warrior_exp": 0, "mage_level": 1, "mage_exp": 0, "assassin_level": 1, "assassin_exp": 0,
		"current_tp": 0, "fragments": [], "equipment": {}, "gold": 60, "story_flags": {}, "bestiary": {}, "quests": {},
		"equipped_basic_id": "", "equipped_technique_1_id": "", "equipped_magic_1_id": "", "skill_progress": [],
	}

## Carga la partida (1 a 3). Si no existe, la crea vacía (como hacía el servidor).
func load_game(slot: int = current_slot) -> void:
	current_slot = clampi(slot, 1, MAX_SLOTS)
	var save := _read_slot(current_slot)
	if save.is_empty():
		save = _default_save(current_slot)
		_write_slot(current_slot, save)
	save["slot"] = current_slot
	game_loaded.emit.call_deferred(save)

## Escribe primero un archivo temporal y después lo cambia por el bueno: si el juego se cierra
## justo mientras guarda, la partida anterior queda entera (y además hay una copia .bak).
func _write_slot(slot: int, data: Dictionary) -> bool:
	var path := _slot_path(slot)
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("No se pudo guardar en " + tmp)
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK

func save_game(save_data: Dictionary) -> void:
	var data := save_data.duplicate(true)
	data["slot"] = current_slot
	data["updated_at"] = Time.get_datetime_string_from_system(true) + "Z"
	game_saved.emit.call_deferred(_write_slot(current_slot, data))

## Resumen de las partidas que existen (mismos campos que mandaba el servidor).
func list_saves() -> Array:
	var out: Array = []
	for slot in range(1, MAX_SLOTS + 1):
		var s := _read_slot(slot)
		if s.is_empty():
			continue
		var flags = s.get("story_flags", {})
		if not flags is Dictionary:
			flags = {}
		out.append({
			"slot": slot, "level": int(s.get("level", 1)), "experience": int(s.get("experience", 0)),
			"current_class_id": str(s.get("current_class_id", "marginado")), "map": str(flags.get("map", "")),
			"intro_done": bool(flags.get("intro_done", false)), "gold": int(s.get("gold", 0)),
			"updated_at": str(s.get("updated_at", "")),
		})
	return out

func fetch_saves() -> void:
	saves_listed.emit.call_deferred(list_saves())

func delete_save(slot: int) -> void:
	var path := _slot_path(slot)
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	save_deleted.emit.call_deferred(true)

## No hay cuenta: borra las 3 partidas del dispositivo.
func delete_account() -> void:
	for slot in range(1, MAX_SLOTS + 1):
		delete_save(slot)
	account_deleted.emit.call_deferred(true, 200)

## Compatibilidad con la versión online (ya no se usa).
func set_jwt_token(_token: String) -> void:
	pass
