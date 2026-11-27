class_name UniqueRewards
extends RefCounted

## Recompensas únicas que se eligen pieza por pieza (una vez por partida):
##   armadura_ferrastral: Orvan forja casco, pechera, pantalones y botas; de cada uno elegís
##                        la versión de caballero, mago o asesino.
##   sello_centinela:     la Centinela te da uno de tres sellos (guerrero, mago o asesino).
## Lo elegido queda en story_flags[flag] = {índice de pieza: id del ítem}. Si dejás algo para
## después, la próxima vez que hables sigue desde la pieza que faltaba.

const SETS: Dictionary = {
	"armadura_ferrastral": {
		"flag": "armadura_ferrastral",
		"speaker": "Maese Orvan",
		"intro": [
			["Maese Orvan", "¡Ferrastral! Mirá cómo brilla. Hierro que cayó del cielo hace mil años y se quedó dormido bajo la montaña."],
			["Maese Orvan", "Con esto te hago una armadura que no existe en todo Valdoria. Pero vos me decís cómo peleás, pieza por pieza."],
			["Moco", "Yo quiero una armadura también. Para gelatinas. Se llama tupper."]],
		"pieces": [
			{"label": "el casco", "options": [["casco_ferrastral_caballero", "Caballero"], ["casco_ferrastral_mago", "Mago"], ["casco_ferrastral_asesino", "Asesino"]]},
			{"label": "la pechera", "options": [["pechera_ferrastral_caballero", "Caballero"], ["pechera_ferrastral_mago", "Mago"], ["pechera_ferrastral_asesino", "Asesino"]]},
			{"label": "los pantalones", "options": [["pantalones_ferrastral_caballero", "Caballero"], ["pantalones_ferrastral_mago", "Mago"], ["pantalones_ferrastral_asesino", "Asesino"]]},
			{"label": "las botas", "options": [["botas_ferrastral_caballero", "Caballero"], ["botas_ferrastral_mago", "Mago"], ["botas_ferrastral_asesino", "Asesino"]]},
		],
		"outro": [
			["Maese Orvan", "Listo. La mejor armadura que forjé en mi vida. Y forjé muchas. Casi todas feas."],
			["Moco", "Ahora sí estás para Varek. Bueno, casi. Falta que te peines."]],
	},
	"sello_centinela": {
		"flag": "sello_centinela",
		"speaker": "La Centinela",
		"intro": [
			["La Centinela", "Hace cuarenta años que nadie me ganaba. Ya me había olvidado de cómo se siente. Duele. Pero es lindo."],
			["La Centinela", "Tengo tres sellos. Uno para cada forma de pelear. Llevate el que te sirva: los otros dos se quedan acá, en la cumbre, conmigo."]],
		"pieces": [
			{"label": "el sello", "options": [["sello_centinela_guerrero", "Guerrero"], ["sello_centinela_mago", "Mago"], ["sello_centinela_asesino", "Asesino"]]},
		],
		"outro": [
			["La Centinela", "Que te dure. Y si algún día perdés, acordate de esta montaña: acá se aprende a levantarse."],
			["Moco", "Linda señora. Da miedo, pero linda."]],
	},
}

static func is_pending(set_id: String) -> bool:
	var data: Dictionary = SETS.get(set_id, {})
	if data.is_empty():
		return false
	return _chosen(set_id).size() < (data["pieces"] as Array).size()

static func _chosen(set_id: String) -> Dictionary:
	var v = CharacterStats.get_flag(str(SETS[set_id]["flag"]), {})
	return v.duplicate() if v is Dictionary else {}

## Ofrece lo que falte elegir. Devuelve cuando terminás o lo dejás para después.
static func offer(set_id: String) -> void:
	var data: Dictionary = SETS.get(set_id, {})
	if data.is_empty() or not is_pending(set_id):
		return
	var speaker := str(data["speaker"])
	var seen_key := "visto_" + set_id
	if not bool(CharacterStats.get_flag(seen_key, false)):
		CharacterStats.set_flag(seen_key, true)
		await Dialog.say_lines(data["intro"])
	var pieces: Array = data["pieces"]
	for i in pieces.size():
		var chosen := _chosen(set_id)
		if chosen.has(str(i)):
			continue
		var piece: Dictionary = pieces[i]
		var items: Array[ItemData] = []
		for opt in piece["options"]:
			var item := InventoryManager.make_item(str(opt[0]))
			if item == null:
				await Dialog.say(speaker, "Uy, no encuentro los planos. (No se cargó el catálogo de objetos: ¿está prendido el servidor?)")
				return
			items.append(item)
		var picked := -1
		while picked < 0:
			var names: Array = []
			for k in items.size():
				names.append("%s (%s)" % [items[k].name, piece["options"][k][1]])
			names.append("Más tarde")
			var choice: int = await Dialog.ask(speaker, "¿Cómo querés %s? Elegí una sola versión." % piece["label"], names)
			if choice < 0 or choice >= items.size():
				await Dialog.say(speaker, "Cuando quieras. Acá voy a estar.")
				return
			var item := items[choice]
			var info := " · ".join(item.get_bonus_lines())
			var confirm: int = await Dialog.ask(speaker, "%s\n%s\nNivel %d." % [item.name, info, item.required_level], ["Sí, esta", "Ver las otras"])
			if confirm == 0:
				picked = choice
		if InventoryManager.is_full():
			await Dialog.say(speaker, "Tenés la mochila llena. Hacé lugar y volvé, que no se va a ningún lado.")
			return
		var got := items[picked]
		InventoryManager.add_item(got)
		chosen[str(i)] = got.id
		CharacterStats.set_flag(str(data["flag"]), chosen)
		AudioManager.play_sfx("fragment")
		await Dialog.say("", "Obtuviste %s. (Está en tu mochila: equipalo desde el Inventario.)" % got.name)
		GameFlow.save_game()
	await Dialog.say_lines(data["outro"])
