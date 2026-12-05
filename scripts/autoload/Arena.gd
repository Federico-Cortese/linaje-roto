extends Node

## La Arena de Raíz Baja: oleadas de enemigos una atrás de la otra, sin curarte en el medio.
## Cada oleada que ganás da oro extra; podés retirarte entre oleadas. Cada 5, un campeón.
## Si caés en la arena no perdés oro: volvés a la arena con la mitad de la vida.
## El récord queda en story_flags["arena_record"].

const NPC_NAME := "Bruno, el de la arena"

var active := false
var wave := 0
var earned := 0
var fled := false
var _awaiting := ""       # "win" o "loss": qué decir cuando vuelva el mapa
var _return_pos := Vector2.ZERO

func _ready() -> void:
	GameFlow.map_changed.connect(_on_map_changed)

func record() -> int:
	return int(CharacterStats.get_flag("arena_record", 0))

## Hablar con Bruno.
func talk(npc_pos: Vector2, player_pos: Vector2) -> void:
	var best := record()
	await Dialog.say(NPC_NAME, "¡Bienvenido a la Arena! Oleadas de bichos, una atrás de la otra, y no te curás en el medio. Cada 5 sale un campeón.")
	var pick: int = await Dialog.ask(NPC_NAME, "Tu récord: %s. ¿Entrás?" % ("oleada %d" % best if best > 0 else "todavía nada"),
		["Entrar a la arena", "Ahora no"])
	if pick != 0:
		return
	active = true
	wave = 0
	earned = 0
	_return_pos = player_pos
	await Dialog.say(NPC_NAME, "Si te cansás, entre oleada y oleada te podés retirar con lo ganado. Si caés, no perdés nada. ¡Suerte!")
	_next_wave()

func _next_wave() -> void:
	wave += 1
	fled = false
	var id := _pick_enemy()
	if id == "":
		active = false
		return
	GameFlow.start_battle(id, _return_pos)

## Multiplicador de vida y ataque de la oleada actual (lo usa EncounterManager).
func scale() -> float:
	return 1.0 + 0.07 * (wave - 1) + (0.8 if is_champion() else 0.0)

func is_champion() -> bool:
	return active and wave % 5 == 0

## Un enemigo común cerca de tu nivel (un poco más fuerte a medida que avanzás).
func _pick_enemy() -> String:
	var target := CharacterStats.level + int(wave / 3)
	var close: Array = []
	var best_id := ""
	var best_lvl := -1
	for id in DataManager.enemies:
		var e: Dictionary = DataManager.enemies[id]
		if bool(e.get("is_boss", false)):
			continue
		var lvl := int(e.get("level", 1))
		if lvl <= target and lvl > best_lvl:
			best_lvl = lvl
			best_id = str(id)
		if lvl <= target and lvl >= target - 6:
			close.append(str(id))
	if not close.is_empty():
		return close.pick_random()
	return best_id

## Después de ganar (lo llama GameFlow al volver del combate).
func on_battle_won() -> void:
	if fled:
		_awaiting = "fled"
	else:
		_awaiting = "win"

func on_battle_lost() -> void:
	_awaiting = "loss"
	CharacterStats.current_hp = maxi(1, CharacterStats.get_max_hp() / 2)
	CharacterStats.stats_changed.emit()

func _on_map_changed(_id: String) -> void:
	if not active or _awaiting == "":
		return
	var what := _awaiting
	_awaiting = ""
	await get_tree().create_timer(0.7).timeout
	while Dialog.is_open():
		await get_tree().process_frame
	match what:
		"win":
			var bonus := 20 * wave + CharacterStats.level * 5 + (150 if wave % 5 == 0 else 0)
			earned += bonus
			CharacterStats.add_gold(bonus)
			_save_record(wave)
			var pick: int = await Dialog.ask(NPC_NAME, "¡Oleada %d superada! +%d de oro (llevás %d). Vida %d/%d. ¿Seguís?" % [
				wave, bonus, earned, CharacterStats.current_hp, CharacterStats.get_max_hp()],
				["Siguiente oleada" + (" (¡campeón!)" if (wave + 1) % 5 == 0 else ""), "Retirarme"])
			if pick == 0:
				_next_wave()
			else:
				await _end("Te retirás después de %d oleadas con %d de oro. ¡Bien jugado!" % [wave, earned])
		"fled":
			_save_record(wave - 1)
			await _end("Saliste corriendo en la oleada %d. Te llevás los %d de oro que ganaste." % [wave, earned])
		"loss":
			_save_record(wave - 1)
			await _end("Caíste en la oleada %d. Tranquilo, acá no se pierde oro: te llevás %d. Te curamos un poco." % [wave, earned])

func _save_record(w: int) -> void:
	if w > record():
		CharacterStats.set_flag("arena_record", w)

func _end(text: String) -> void:
	active = false
	await Dialog.say(NPC_NAME, text + "  Récord: oleada %d." % record())
	Logros.check()
	GameFlow.save_game()
