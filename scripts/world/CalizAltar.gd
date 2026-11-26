extends StaticBody2D

## Altar del Santuario del Cáliz. Con los cinco fragmentos ofrece tres armas únicas
## (una por rama) y te deja quedarte con UNA sola, una vez por partida.
## Lo elegido queda en story_flags[FLAG]. No cambia tu clase: un Marginado sigue siéndolo.

const FLAG: String = "arma_caliz"
## [id del ítem en el backoffice, rama]
const WEAPONS: Array = [["caliz_yunque", "Fuerza"], ["caliz_astro", "Mente"], ["caliz_niebla", "Agilidad"]]

@export var interact_label: String = "Tocar el altar"

var _busy := false

func _ready() -> void:
	add_to_group("interactable")

func interact(_player: Node2D) -> void:
	if _busy:
		return
	_busy = true
	await _interact()
	_busy = false

func _interact() -> void:
	var chosen := str(CharacterStats.get_flag(FLAG, ""))
	if chosen != "":
		var had := InventoryManager.make_item(chosen)
		await Dialog.say("", "El altar está en silencio. El Cáliz ya te dio %s." % (had.name if had else "su arma"))
		return
	if CharacterStats.fragments.size() < 5:
		await Dialog.say("", "El altar no responde. Le faltan fragmentos.")
		return
	var items: Array[ItemData] = []
	for w in WEAPONS:
		var item := InventoryManager.make_item(str(w[0]))
		if item == null:
			await Dialog.say("", "El altar brilla apenas y se apaga. (No se cargó el catálogo de objetos: ¿está prendido el servidor?)")
			return
		items.append(item)
	if not bool(CharacterStats.get_flag("altar_visto", false)):
		CharacterStats.set_flag("altar_visto", true)
		await Dialog.say_lines([
			["", "En el centro del santuario está el Cáliz, entero, como antes de la Quiebra. Solo le falta el corazón."],
			["", "Los cinco fragmentos que llevás laten al mismo ritmo. Sobre el altar se encienden tres armas de luz."],
			["Moco", "Tres armas y una sola elección. El Cáliz es generoso, pero no tanto."]])
	while true:
		var options: Array = []
		for i in items.size():
			options.append("%s (%s)" % [items[i].name, WEAPONS[i][1]])
		options.append("Pensarlo")
		var pick: int = await Dialog.ask("", "El Cáliz te ofrece una sola. Las otras dos se apagan para siempre.", options)
		if pick < 0 or pick >= items.size():
			await Dialog.say("Moco", "Bien pensado. Elegir apurado es de gente con apellido.")
			return
		var item := items[pick]
		var info := " · ".join(item.get_bonus_lines())
		if item.description != "":
			info = "%s\n%s" % [item.description, info]
		var confirm: int = await Dialog.ask("", "%s\n%s\nNivel %d.\n\n¿Te quedás con esta?" % [item.name, info, item.required_level], ["Sí, esta", "Ver las otras"])
		if confirm != 0:
			continue
		if InventoryManager.is_full():
			await Dialog.say("", "Tu mochila está llena. Hacé lugar y volvé: el altar te espera.")
			return
		InventoryManager.add_item(item)
		CharacterStats.set_flag(FLAG, item.id)
		AudioManager.play_sfx("fragment")
		GameFlow.save_game()
		var lines: Array = [["", "Las otras dos armas se apagan. %s queda en tus manos. (Está en tu mochila: equipala desde el Inventario.)" % item.name]]
		if CharacterStats.current_class_id == "marginado":
			lines.append(["Moco", "Tranqui: elegir un arma no es elegir una línea. Seguís siendo un Marginado. Lo digo yo, que soy experto en no encajar."])
		else:
			lines.append(["Moco", "Te queda pintada. Ahora sí, Varek. Bueno, después de una siesta."])
		await Dialog.say_lines(lines)
		return
