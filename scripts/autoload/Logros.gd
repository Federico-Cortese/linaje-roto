extends Node

## Logros: se revisan al volver al mapa, al terminar un combate y al cambiar de clase.
## Cada uno da oro una sola vez. Quedan en story_flags["logros"] y pasan a la Nueva partida+.

signal unlocked(id: String)

## id: [nombre, descripción, oro]
const DEFS: Dictionary = {
	"rey": ["Primer fragmento", "Vencé al Rey Gelatino.", 100],
	"bruja": ["Pantano limpio", "Vencé a la Bruja Cenagosa.", 150],
	"brunn": ["Mina tomada", "Vencé al Capataz Brunn.", 200],
	"archivista": ["Silencio en el Archivo", "Vencé a La Archivista.", 250],
	"selene": ["Niebla disipada", "Vencé a la Capitana Selene.", 300],
	"varek": ["El linaje se rompe", "Vencé al Duque Varek.", 500],
	"heroe": ["El Héroe despierta", "Convertite en el Héroe.", 300],
	"clase1": ["Primera evolución", "Evolucioná a una clase de nivel 1.", 100],
	"clase2": ["Segunda evolución", "Evolucioná a una clase de nivel 2.", 200],
	"clase3": ["Clase final", "Llegá a una clase final.", 300],
	"caliz": ["El Cáliz completo", "Juntá los 5 fragmentos del Cáliz.", 200],
	"arma_caliz": ["Arma del Cáliz", "Reclamá un arma en el Santuario del Cáliz.", 300],
	"coloso": ["Corazón de Ferrastral", "Vencé al Coloso de Ferrastral.", 300],
	"centinela": ["La última lección", "Vencé a La Centinela.", 300],
	"rama4": ["Maestro de rama", "Subí una rama al Nv 4.", 200],
	"cazador": ["Cazador", "Derrotá 100 enemigos.", 200],
	"bestiario": ["Bestiario completo", "Derrotá al menos una vez a cada enemigo.", 500],
	"rico": ["Bolsillo lleno", "Juntá 5000 de oro.", 200],
	"arena5": ["Gladiador", "Superá 5 oleadas en la Arena.", 200],
	"arena10": ["Campeón de la Arena", "Superá 10 oleadas en la Arena.", 400],
	"ngplus": ["Otra vez, más fuerte", "Empezá una Nueva partida+.", 300],
	"revancha1": ["Sin rencores", "Ganá una revancha de jefe en la Arena.", 200],
	"revancha8": ["Ajuste de cuentas", "Ganá la revancha contra los 8 jefes.", 800],
}

func unlocked_list() -> Array:
	var v = CharacterStats.get_flag("logros", [])
	return v if v is Array else []

func is_unlocked(id: String) -> bool:
	return unlocked_list().has(id)

func _done(id: String) -> bool:
	var cs := CharacterStats
	match id:
		"rey": return cs.has_defeated("rey_gelatino")
		"bruja": return cs.has_defeated("bruja_cenagosa")
		"brunn": return cs.has_defeated("capataz_brunn")
		"archivista": return cs.has_defeated("la_archivista")
		"selene": return cs.has_defeated("capitana_selene")
		"varek": return cs.has_defeated("duque_varek")
		"heroe": return cs.current_class_id == "heroe"
		"clase1": return _tier() >= 1
		"clase2": return _tier() >= 2
		"clase3": return _tier() >= 3 and cs.current_class_id != "heroe"
		"caliz": return cs.fragments.size() >= 5
		"arma_caliz": return str(cs.get_flag("arma_caliz", "")) != ""
		"coloso": return cs.has_defeated("coloso_ferrastral")
		"centinela": return cs.has_defeated("la_centinela")
		"rama4": return cs.get_highest_branch_level() >= 4
		"cazador": return _kills() >= 100
		"bestiario": return _bestiary_complete()
		"rico": return cs.gold >= 5000
		"arena5": return Arena.record() >= 5
		"arena10": return Arena.record() >= 10
		"ngplus": return int(cs.get_flag("ng_plus", 0)) >= 1
		"revancha1": return Arena.rematches_won() >= 1
		"revancha8": return Arena.rematches_won() >= Arena.REMATCH_BOSSES.size()
	return false

func _tier() -> int:
	var c: Dictionary = DataManager.get_class_data(CharacterStats.current_class_id)
	return int(c.get("tier", 0))

func _kills() -> int:
	var total := 0
	for k in CharacterStats.bestiary:
		total += int(CharacterStats.bestiary[k])
	return total

func _bestiary_complete() -> bool:
	if DataManager.enemies.is_empty():
		return false
	for id in DataManager.enemies:
		if int(CharacterStats.bestiary.get(str(id), 0)) <= 0:
			return false
	return true

## Revisa todos y entrega los nuevos (oro + aviso).
func check() -> void:
	if GameFlow.current_map == "" and not get_tree().current_scene is Node2D:
		return
	var list := unlocked_list().duplicate()
	var fresh: Array = []
	for id in DEFS:
		if not list.has(id) and _done(id):
			list.append(id)
			fresh.append(id)
	if fresh.is_empty():
		return
	CharacterStats.set_flag("logros", list)
	for id in fresh:
		var d: Array = DEFS[id]
		CharacterStats.add_gold(int(d[2]))
		AudioManager.play_sfx("quest_claim")
		GameFlow.toast.emit("¡Logro: %s!  +%d de oro" % [d[0], int(d[2])])
		unlocked.emit(id)
