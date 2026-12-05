extends Node

## La Arena de Raíz Baja: oleadas de enemigos una atrás de la otra, sin curarte en el medio.
## Cada oleada que ganás da oro extra; podés retirarte entre oleadas. Cada 5, un campeón.
## Si caés en la arena no perdés oro: volvés a la arena con la mitad de la vida.
## El récord queda en story_flags["arena_record"].
##
## Revancha de jefes (también con Bruno): volvés a pelear contra un jefe que ya venciste, pero a tu
## altura (escala con tu nivel). Sin historia, sin fragmentos y sin perder oro si caés. La primera
## vez que le ganás a cada uno te llevás su trofeo (accesorio único). story_flags["revanchas"].

const NPC_NAME := "Bruno, el de la arena"

var active := false
var wave := 0
var earned := 0
var fled := false
var _awaiting := ""       # "win" o "loss": qué decir cuando vuelva el mapa
var _return_pos := Vector2.ZERO
var rematch := ""         # id del jefe en revancha ("" si no hay)

## Orden de la historia (los que ya venciste aparecen para la revancha)
const REMATCH_BOSSES := ["rey_gelatino", "bruja_cenagosa", "capataz_brunn", "la_archivista", "la_centinela",
	"capitana_selene", "coloso_ferrastral", "duque_varek"]

func _ready() -> void:
	GameFlow.map_changed.connect(_on_map_changed)

func record() -> int:
	return int(CharacterStats.get_flag("arena_record", 0))

## Hablar con Bruno.
func talk(npc_pos: Vector2, player_pos: Vector2) -> void:
	var best := record()
	await Dialog.say(NPC_NAME, "¡Bienvenido a la Arena! Oleadas de bichos, una atrás de la otra, y no te curás en el medio. Cada 5 sale un campeón.")
	var options := ["Entrar a la arena", "Ahora no"]
	var can_rematch := not rematch_available().is_empty()
	if can_rematch:
		options = ["Entrar a la arena", "Revancha de jefes", "Ahora no"]
	var pick: int = await Dialog.ask(NPC_NAME, "Tu récord: %s. ¿Entrás?" % ("oleada %d" % best if best > 0 else "todavía nada"), options)
	if can_rematch and pick == 1:
		await _choose_rematch(player_pos)
		return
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

## Arena o revancha en curso (GameFlow pregunta esto al volver de un combate)
func in_progress() -> bool:
	return active or rematch != ""

# ---------------- Revancha de jefes ----------------
func rematch_available() -> Array:
	return REMATCH_BOSSES.filter(func(id): return CharacterStats.has_defeated(id) and not DataManager.get_enemy(id).is_empty())

func rematch_wins(id: String) -> int:
	var d = CharacterStats.get_flag("revanchas", {})
	return int(d.get(id, 0)) if d is Dictionary else 0

func rematches_won() -> int:
	var d = CharacterStats.get_flag("revanchas", {})
	return d.size() if d is Dictionary else 0

func _choose_rematch(player_pos: Vector2) -> void:
	var list := rematch_available()
	await Dialog.say(NPC_NAME, "¿Revancha? Los jefes que ya bajaste vuelven a tu altura. Acá no hay historia: pelea y listo. La primera vez que le ganás a cada uno, te llevás su trofeo.")
	var page := 0
	while true:
		var shown := list.slice(page * 4, page * 4 + 4)
		var opts: Array = []
		for id in shown:
			var nm := str(DataManager.get_enemy(id).get("name", id))
			opts.append(nm + ("  (trofeo ganado)" if rematch_wins(id) > 0 else "  (trofeo en juego)"))
		var has_more := list.size() > 4
		if has_more:
			opts.append("Ver más jefes")
		opts.append("Volver")
		var pick: int = await Dialog.ask(NPC_NAME, "¿Contra quién?", opts)
		if pick < shown.size():
			await _start_rematch(str(shown[pick]), player_pos)
			return
		if has_more and pick == shown.size():
			page = (page + 1) % int(ceil(list.size() / 4.0))
			continue
		return

func _start_rematch(id: String, player_pos: Vector2) -> void:
	var e := DataManager.get_enemy(id)
	var lvl := _rematch_level(int(e.get("level", 1)))
	var pick: int = await Dialog.ask(NPC_NAME, "%s, nivel %d. ¿Listo? Si caés, no perdés oro." % [str(e.get("name", id)), lvl],
		["¡A pelear!", "Mejor no"])
	if pick != 0:
		return
	rematch = id
	_return_pos = player_pos
	GameFlow.start_battle(id, _return_pos)

func _rematch_level(base_level: int) -> int:
	return maxi(base_level, CharacterStats.level + 2)

## Pone al jefe a tu altura: usa al más fuerte de los jefes de la historia hasta ese nivel
## (+4% por cada nivel de diferencia) como piso, y le saca todo lo de la historia.
func apply_rematch(e: EnemyData) -> void:
	var target := _rematch_level(e.level)
	var hp := 0.0
	var atk := 0.0
	var def := 0.0
	var xp := 0.0
	for id in REMATCH_BOSSES:
		var b := DataManager.get_enemy(id)
		if b.is_empty() or bool(b.get("is_final_boss", false)) or int(b.get("level", 1)) > target:
			continue
		var k := 1.0 + 0.04 * (target - int(b.get("level", 1)))
		hp = maxf(hp, float(b.get("max_hp", 0)) * k)
		atk = maxf(atk, float(b.get("attack", 0)) * k)
		def = maxf(def, float(b.get("defense", 0)) * k)
		xp = maxf(xp, float(b.get("xp_reward", 0)) * k)
	e.level = target
	e.max_hp = int(maxf(e.max_hp, hp) * 1.1)
	e.attack = int(maxf(e.attack, atk) * 1.05)
	e.defense = int(maxf(e.defense, def))
	e.xp_reward = int(maxf(e.xp_reward, xp) * 0.8)
	e.gold_reward = maxi(e.gold_reward, 30 * target)
	e.is_final_boss = false
	e.drops_fragment = false
	e.drops = []
	e.name += " (revancha)"

func _trophy_id(id: String) -> String:
	return "trofeo_" + id

func _on_rematch_end(won: bool) -> void:
	var id := rematch
	rematch = ""
	var nm := str(DataManager.get_enemy(id).get("name", id))
	if not won:
		await Dialog.say(NPC_NAME, "%s te dio vuelta. Pasa. Acá no perdiste nada; te curamos un poco y cuando quieras, de nuevo." % nm)
		return
	var first := rematch_wins(id) == 0
	var d = CharacterStats.get_flag("revanchas", {})
	if not d is Dictionary:
		d = {}
	d[id] = int(d.get(id, 0)) + 1
	CharacterStats.set_flag("revanchas", d)
	if first and not DataManager.get_item_by_id(_trophy_id(id)).is_empty():
		InventoryManager.add_item_by_id(_trophy_id(id), 1)
		AudioManager.play_sfx("item_get")
		var item_name := str(DataManager.get_item_by_id(_trophy_id(id)).get("name", "su trofeo"))
		await Dialog.say(NPC_NAME, "¡Le ganaste a %s otra vez! Esto es tuyo: %s. Va a la mochila; equipalo como accesorio." % [nm, item_name])
	else:
		await Dialog.say(NPC_NAME, "¡%s, al suelo de nuevo! El trofeo ya lo tenés, pero la gloria nunca sobra." % nm)
	Logros.check()
	GameFlow.save_game()

## Después de ganar (lo llama GameFlow al volver del combate).
func on_battle_won() -> void:
	if rematch != "":
		_awaiting = "rematch_win"
		return
	if fled:
		_awaiting = "fled"
	else:
		_awaiting = "win"

func on_battle_lost() -> void:
	_awaiting = "rematch_loss" if rematch != "" else "loss"
	CharacterStats.current_hp = maxi(1, CharacterStats.get_max_hp() / 2)
	CharacterStats.stats_changed.emit()

func _on_map_changed(_id: String) -> void:
	if not in_progress() or _awaiting == "":
		return
	var what := _awaiting
	_awaiting = ""
	await get_tree().create_timer(0.7).timeout
	while Dialog.is_open():
		await get_tree().process_frame
	match what:
		"rematch_win":
			await _on_rematch_end(true)
		"rematch_loss":
			await _on_rematch_end(false)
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
