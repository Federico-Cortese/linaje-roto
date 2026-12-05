extends Node

## Flujo del juego: menú principal, partida nueva/continuar, cambio de mapas,
## volver del combate y guardar. Los mapas viven en res://scenes/maps/.

signal map_changed(map_id: String)
signal toast(text: String)

const MAPS: Dictionary = {
	"raiz_baja": {"scene": "res://scenes/maps/raiz_baja.tscn", "name": "Raíz Baja"},
	"bosque_susurrante": {"scene": "res://scenes/maps/bosque_susurrante.tscn", "name": "Bosque Susurrante"},
	"pantano_lodazal": {"scene": "res://scenes/maps/pantano_lodazal.tscn", "name": "Pantano Lodazal"},
	"paso_del_cuervo": {"scene": "res://scenes/maps/paso_del_cuervo.tscn", "name": "Paso del Cuervo"},
	"minas_hierroviejo": {"scene": "res://scenes/maps/minas_hierroviejo.tscn", "name": "Minas de Hierroviejo"},
	"archivo_astro": {"scene": "res://scenes/maps/archivo_astro.tscn", "name": "Archivo del Astro"},
	"barrios_niebla": {"scene": "res://scenes/maps/barrios_niebla.tscn", "name": "Barrios de la Niebla"},
	"ciudadela_altalinaje": {"scene": "res://scenes/maps/ciudadela_altalinaje.tscn", "name": "Ciudadela Altalinaje"},
	"santuario_caliz": {"scene": "res://scenes/maps/santuario_caliz.tscn", "name": "Santuario del Cáliz", "music": "archivo_astro"},
	"veta_profunda": {"scene": "res://scenes/maps/veta_profunda.tscn", "name": "Veta Profunda", "music": "minas_hierroviejo"},
	"cumbre_cuervo": {"scene": "res://scenes/maps/cumbre_cuervo.tscn", "name": "Cumbre del Cuervo", "music": "paso_del_cuervo"},
}
const START_MAP: String = "raiz_baja"
const TITLE_SCENE: String = "res://scenes/ui/title_menu.tscn"
const INTRO_SCENE: String = "res://scenes/ui/intro.tscn"
const BATTLE_SCENE: String = "res://scenes/combat/battle.tscn"
const ENDING_SCENE: String = "res://scenes/ui/ending.tscn"
const DEFEAT_GOLD_LOSS: float = 0.1

var current_map: String = ""
# A dónde poner al jugador cuando cargue el próximo mapa: un Marker2D (spawn) o una posición
var pending_spawn: String = ""
var pending_position = null
# Mensaje para mostrar al llegar al mapa (ej. después de perder un combate)
var pending_message: Array = []
## "true" (venciste a Varek como Héroe) o "normal"; lo lee la escena del final
var ending_kind: String = "normal"

var _fade: ColorRect
var _busy: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.05, 0.04, 0.08, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)

# --- Transiciones ---
func change_scene(path: String) -> void:
	if _busy:
		return
	_busy = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.25)
	await t.finished
	get_tree().paused = false
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	t = create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.3)
	await t.finished
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false

# --- Partida ---
## Resumen de las partidas del usuario (lo trae el login y el menú): [{slot, level, ...}]
var save_slots: Array = []

## ¿Esa partida tiene algo jugado? (las que el server creó vacías no cuentan)
func slot_has_progress(summary: Dictionary) -> bool:
	return bool(summary.get("intro_done", false)) or int(summary.get("level", 1)) > 1 or int(summary.get("experience", 0)) > 0

func get_slot_summary(slot: int) -> Dictionary:
	for s in save_slots:
		if s is Dictionary and int(s.get("slot", 0)) == slot and slot_has_progress(s):
			return s
	return {}

## Texto para el menú: "Partida 1 · Nv 5 · Guerrero · Bosque Susurrante" o "Partida 2 · Vacía"
func slot_label(slot: int) -> String:
	var s := get_slot_summary(slot)
	if s.is_empty():
		return "Partida %d · Vacía" % slot
	var class_data: Dictionary = DataManager.get_class_data(str(s.get("current_class_id", "marginado")))
	var class_name_text := str(class_data.get("name", str(s.get("current_class_id", "")).capitalize()))
	var map_id := str(s.get("map", ""))
	return "Partida %d · Nv %d · %s · %s" % [slot, int(s.get("level", 1)), class_name_text, get_map_name(map_id if map_id != "" else START_MAP)]

func has_progress() -> bool:
	var cs := CharacterStats
	return bool(cs.get_flag("intro_done", false)) or cs.level > 1 or cs.current_xp > 0

func go_to_title() -> void:
	change_scene(TITLE_SCENE)

func new_game() -> void:
	DataManager.current_save_data = {}
	CharacterStats.reset_to_defaults()
	InventoryManager.reset()
	QuestManager.reset()
	EncounterManager.last_player_position = Vector2.ZERO
	CharacterStats.set_flag("map", START_MAP)
	save_game(Vector2.ZERO)
	change_scene(INTRO_SCENE)

func finish_intro() -> void:
	CharacterStats.set_flag("intro_done", true)
	save_game(Vector2.ZERO)
	pending_message = [["Moco", "¡Eh, vos! Sí, vos, el del linaje roto. Despertaste por fin."],
		["Moco", "Soy Moco. Un slime. No, no peleo. Pero desde hoy te sigo a todos lados: alguien tiene que opinar."],
		["Moco", "Antes de ir al Bosque, pasá por las tiendas de la plaza y por la taberna."],
		["Moco", "Si te acercás a alguien y tocás Hablar (o la tecla E), te habla. A mí también. Así funciona la gente."]]
	go_to_map(START_MAP, "start")

func continue_game() -> void:
	var map_id := str(CharacterStats.get_flag("map", START_MAP))
	if not MAPS.has(map_id):
		map_id = START_MAP
	var saved: Dictionary = DataManager.current_save_data
	var pos := Vector2(float(saved.get("position_x", 0)), float(saved.get("position_y", 0)))
	if pos == Vector2.ZERO:
		go_to_map(map_id, "start")
	else:
		go_to_map(map_id, "", pos)

func go_to_map(map_id: String, spawn: String = "", position = null) -> void:
	if not MAPS.has(map_id):
		push_warning("Mapa desconocido: " + map_id)
		return
	pending_spawn = spawn
	pending_position = position
	current_map = map_id
	CharacterStats.set_flag("map", map_id)
	CharacterStats.mark_visited(map_id)
	EncounterManager.exit_zone(EncounterManager.current_zone_id)
	change_scene(MAPS[map_id]["scene"])

# --- Moco ---
# Lo que dice Moco cuando le hablás, según dónde estás y qué pasó
func moco_lines() -> Array:
	var cs := CharacterStats
	var beat_king := cs.has_defeated("rey_gelatino")
	var lines: Array = []
	var caliz_pending := cs.fragments.size() >= 5 and str(cs.get_flag("arma_caliz", "")) == ""
	match current_map:
		"raiz_baja":
			if caliz_pending:
				lines = [["Moco", "Cinco fragmentos encima y estamos en casa. ¿Viste la losa al lado del pozo? La de los cinco huecos. Ahora brilla entera."],
					["Moco", "Yo que vos me acercaba. Yo que yo también, pero de atrás tuyo."]]
			elif beat_king:
				lines = [["Moco", "Todavía no puedo creer que le ganaste al Rey Gelatino. Yo lo intenté una vez. Bah, lo miré feo."],
					["Moco", "Ahora que tenés un fragmento del Cáliz, en el Inventario, pestaña Evolución, vas a ver qué podés llegar a ser."]]
			else:
				lines = [["Moco", "Las tiendas de la plaza venden cosas para cada rama: Orvan acero, Fen varas, Nilo cosas filosas y silenciosas."],
					["Moco", "Si volvés hecho puré, Bautista te deja dormir en la taberna. Yo duermo en un balde. Es cómodo."],
					["Moco", "El bosque está al este. Yo te sigo. A una distancia prudente."]]
		"bosque_susurrante":
			if beat_king:
				lines = [["Moco", "El bosque está más tranquilo sin el Rey. Los slimes ahora votan. Es un caos."],
					["Moco", "Igual seguí cazando: en el Bestiario se ve cuántas veces le ganaste a cada uno."]]
			else:
				lines = [["Moco", "En el pasto alto salen enemigos. Por el camino estás más tranquilo."],
					["Moco", "Si vencés muchas veces al mismo bicho, lo dominás: después les pegás más fuerte a todos los de su familia."],
					["Moco", "Al final del camino está mi ex rey. Gordo, con corona, cero sentido del humor."]]
		"pantano_lodazal":
			if cs.has_defeated("bruja_cenagosa"):
				lines = [["Moco", "Sin la Bruja, el pantano está más lindo. Sigue siendo barro, pero barro feliz."],
					["Moco", "Ilse dice que ahora quizás duerma. Yo la vi bostezar. Es un avance."]]
			else:
				lines = [["Moco", "Las ranas envenenan. Si te ponés verde, y no del lindo, tomá algo."],
					["Moco", "Los espantapájaros resisten los golpes: magia o paciencia. Yo tengo paciencia. Bah, no."],
					["Moco", "Ilse vive en la casita de la entrada. Si tiene un ! en la cabeza, tiene trabajo para vos."]]
		"paso_del_cuervo":
			if cs.has_defeated("capataz_brunn"):
				lines = [["Moco", "El pueblo está de fiesta. Bueno, de fiesta de montaña: todos tomando sopa en silencio."],
					["Moco", "Ya tenés tres fragmentos. Dicen que el próximo está en el Archivo del Astro, donde trabajaba Fen."]]
			else:
				lines = [["Moco", "Brida vende equipo para las tres ramas. Con lo que viene, te va a hacer falta."],
					["Moco", "Si llegaste a nivel 10, mirá la pestaña Evolución: con un fragmento ya podés cambiar de clase."],
					["Moco", "Aunque... hay leyendas de gente que nunca cambió de clase. No sé. Yo solo digo."]]
		"minas_hierroviejo":
			if cs.has_defeated("capataz_brunn"):
				lines = [["Moco", "Sin Brunn, la mina está tranquila. Los gólems siguen dando vueltas, pero sin ganas."]]
			else:
				lines = [["Moco", "Los gólems aguantan los golpes. Con magia caen más rápido."],
					["Moco", "Los murciélagos pegan dos veces. Los guardias pegan fuerte. Yo pego chicles. Bah, me pego."],
					["Moco", "El capataz está en la sala del fondo, al este. Seguí las vías."]]
		"archivo_astro":
			if cs.has_defeated("la_archivista"):
				lines = [["Moco", "El Archivo sin la Archivista es como una biblioteca normal. O sea, aburrido. Me encanta."],
					["Moco", "Fen dice que la Capitana Selene caza Marginados en los Barrios de la Niebla. La salida está al este."]]
			else:
				lines = [["Moco", "Las armaduras vacías resisten la magia. Los grimorios te comen los PT. Los espectros te maldicen. Un lugar encantador."],
					["Moco", "Fen trabajaba acá. Dice que la Archivista fue su maestra. Eso explica por qué Fen habla tan raro."],
					["Moco", "La Archivista está en la cúpula, al norte, pasando el vacío de estrellas."]]
		"barrios_niebla":
			if cs.has_defeated("capitana_selene"):
				lines = [["Moco", "La Niebla es libre. Bueno, sigue habiendo niebla. Pero libre."],
					["Moco", "Antes de ir con Varek... ¿te acordás de la losa del pozo de Raíz Baja? Tenía cinco huecos. Nosotros tenemos cinco fragmentos. Solo digo."] if caliz_pending else ["Moco", "Ya tenemos todo lo que hay que tener. Bueno, yo no tengo manos. Pero vos sí."],
					["Moco", "La puerta de la Ciudadela está al norte. Con la llave de Selene se abre. Varek nos espera. Yo no lo espero a él."]]
			else:
				lines = [["Moco", "¡Nilo! ¿Te acordás de Nilo, el de Raíz Baja? Resulta que era de la Niebla. Siempre supe que era raro. En el buen sentido."],
					["Moco", "Los ladrones esquivan mucho, los perros muerden dos veces y los alquimistas envenenan. Comprá antídotos. O pociones. O valor."],
					["Moco", "Selene está en la plaza del reloj, al norte. Dicen que antes era una de nosotros."]]
		"veta_profunda":
			if cs.has_defeated("coloso_ferrastral"):
				lines = [["Moco", "Sin el Coloso, la veta brilla tranquila. Es lindo. Violeta. Como un moretón, pero lindo."],
					["Moco", "Llevale el Ferrastral a Orvan, en Raíz Baja. Si no lo usás vos, lo uso yo de lámpara."]]
			else:
				lines = [["Moco", "Los murciélagos de acá son de cristal. Los gólems, de Ferrastral. Y los mineros... mejor no preguntes."],
					["Moco", "Los gólems resisten los golpes: rayo o maza. Los mineros perdidos odian la luz."],
					["Moco", "El Ferrastral lo cuida algo grande al fondo de la veta. Lo sé porque tiembla el piso. Y yo también."]]
		"cumbre_cuervo":
			if cs.has_defeated("la_centinela"):
				lines = [["Moco", "Desde acá se ve todo Valdoria. Raíz Baja es ese puntito. No, ese no, ese es una vaca."],
					["Moco", "La Centinela te espera arriba para darte lo prometido. Si ya lo tenés, a disfrutar la vista."]]
			else:
				lines = [["Moco", "Los lobos de acá son blancos para que no los veas. Muy considerado de su parte."],
					["Moco", "Los espíritus de la ventisca son de hielo: fuego o luz. Los bandidos, como todos los bandidos: palo."],
					["Moco", "La Centinela está en la cima. Dice que es una prueba. Yo digo que es una excusa para pegarte."]]
		"santuario_caliz":
			if caliz_pending:
				lines = [["Moco", "El altar del fondo es el Cáliz. Entero, salvo el corazón. Nunca lo vi así. Nadie lo vio así en veinte años."],
					["Moco", "Te ofrece un arma, pero una sola. Elegí la que vaya con cómo peleás. O la más brillante. Yo elegiría la más brillante."]]
			else:
				lines = [["Moco", "Ya elegiste. El Cáliz descansa. Nosotros no: falta Varek."],
					["Moco", "Cuando todo termine, me gustaría que el Cáliz vuelva a la plaza. Al lado del pozo. Donde cualquiera lo pueda ver."]]
		"ciudadela_altalinaje":
			if cs.current_class_id == "marginado":
				lines = [["Moco", "La Ciudadela de Varek. Todo rojo, todo dorado, todo feo."],
					["Moco", "¿Sabés qué? Nunca cambiaste de clase. Seguís siendo un Marginado. Algo me dice que eso importa acá."],
					["Moco", "Varek está en el salón del trono, al norte. Si te sentís listo, vamos. Si no, también. Pero con pociones."]]
			else:
				lines = [["Moco", "La Ciudadela de Varek. Todo rojo, todo dorado, todo feo."],
					["Moco", "Los caballeros resisten los golpes y los magos resisten la magia. Varek resiste el buen gusto."],
					["Moco", "Varek está en el salón del trono, al norte. Llevá pociones. Muchas."]]
		_:
			lines = [["Moco", "Yo acá no opino. Bueno, sí. Siempre opino."]]
	if cs.current_hp < cs.get_max_hp() * 0.35:
		lines.push_front(["Moco", "Che, estás medio verde. Y no del lindo verde, como yo. Tomate una poción."])
	return lines

# Lo que dice Moco al volver de vencer a un jefe
const BOSS_AFTER_LINES: Dictionary = {
	"rey_gelatino": [
		["Moco", "¡JA! ¡Le ganaste! ¡Al Rey Gelatino! ¡Mi ex rey!"],
		["Moco", "Me echó por ser 'demasiado sólido'. ¿Quién es sólido ahora, Majestad? Nadie. Está desparramado."],
		["Moco", "Ese brillo es un Fragmento del Cáliz. Guardalo bien: con fragmentos se evoluciona."],
	],
	"bruja_cenagosa": [
		["Moco", "¡Se derritió! Bueno, se embarró. En el pantano no se nota la diferencia."],
		["Moco", "Otro Fragmento del Cáliz. Tu linaje roto está cada vez menos roto. Un poco pegado con barro, pero bueno."],
		["Moco", "Andá a contarle a Ilse. Capaz que esta noche duerme. Capaz que nosotros también."],
		["Moco", "Ahora el sendero del norte quedó libre. Sube al Paso del Cuervo, en la montaña. Llevá abrigo. Yo no tengo, soy gelatina."],
	],
	"capataz_brunn": [
		["Moco", "¡Cayó el capataz! Y con él, el látigo. Ya era hora."],
		["Moco", "Tercer fragmento del Cáliz. Ya brillás tanto que podríamos ahorrar en faroles."],
		["Moco", "Nico está libre. Vamos a contarle a Tadeo, que seguro nos invita sopa. Otra vez sopa."],
		["Moco", "Nico dice que Brunn mandaba los fragmentos al Archivo del Astro, al este del Paso. Ahí tiene que estar el que sigue."],
	],
	"la_archivista": [
		["Moco", "¡Ganaste! Y la Archivista sigue entera. Fen te lo va a agradecer."],
		["Moco", "Ella dijo que Varek lleva el corazón del Cáliz en el pecho. Quiere juntar los fragmentos y beberlo otra vez."],
		["Moco", "O sea: cada fragmento que juntás, se lo estás llevando a domicilio. Genial. Bueno, no hay otra."],
		["Moco", "El quinto lo tiene la Capitana Selene, en los Barrios de la Niebla. La salida está al este del Archivo."],
	],
	"coloso_ferrastral": [
		["Moco", "¡Se desarmó! Pedacito por pedacito. Como mi dignidad cada lunes."],
		["Moco", "Y eso que brilla es Ferrastral. Llevémoselo a Orvan antes de que se nos ocurra venderlo."],
	],
	"la_centinela": [
		["Moco", "¡Le ganaste a la Centinela! La señora que nadie vencía hace cuarenta años. Yo te alenté. En silencio. Muy en silencio."],
		["Moco", "Hablale: ahora te debe algo. Bah, te lo prometió. Que es parecido."],
	],
	"capitana_selene": [
		["Moco", "Selene se fue sin decir nada. Te dejó su estoque. Y una llave con el escudo de Varek."],
		["Moco", "Cinco fragmentos. El Cáliz entero, menos el corazón. Y el corazón lo tiene Varek."],
		["Moco", "Y hablando de cinco: la losa al lado del pozo de Raíz Baja tiene cinco huecos. Siempre me pregunté para qué. Capaz que ahora lo sabemos."],
		["Moco", "La Ciudadela está al norte. Último tramo. Si querés despedirte de alguien, este es el momento. Yo ya me despedí de mi miedo. Mentira."],
	],
}

func get_map_name(map_id: String) -> String:
	return str(MAPS.get(map_id, {}).get("name", map_id))

# Lo llama cada mapa al cargar
func on_map_ready(map_id: String) -> void:
	current_map = map_id
	map_changed.emit(map_id)
	Logros.check.call_deferred()

# --- Combate ---
func start_battle(enemy_id: String, player_position: Vector2) -> void:
	EncounterManager.last_player_position = player_position
	EncounterManager.return_map = current_map
	EncounterManager.start_battle(enemy_id)

func queue_boss_comment(enemy_id: String) -> void:
	if Arena.rematch != "":
		return
	if BOSS_AFTER_LINES.has(enemy_id):
		pending_message = BOSS_AFTER_LINES[enemy_id].duplicate()

func return_from_battle() -> void:
	if Arena.in_progress():
		Arena.on_battle_won()
	var pos: Vector2 = EncounterManager.last_player_position
	EncounterManager.last_player_position = Vector2.ZERO
	go_to_map(EncounterManager.return_map if EncounterManager.return_map != "" else START_MAP, "", pos)

# Vencer a Varek: final verdadero si sos el Héroe (nunca cambiaste de clase), si no el normal
func final_victory() -> void:
	ending_kind = "true" if CharacterStats.current_class_id == "heroe" else "normal"
	CharacterStats.mark_defeated("duque_varek")
	CharacterStats.set_flag("ending", ending_kind)
	_give_ng_plus_reward()
	Logros.check()
	save_game(EncounterManager.last_player_position)
	change_scene(ENDING_SCENE)

func after_defeat() -> void:
	# En la Arena no se pierde oro: volvés a la arena con la mitad de la vida
	if Arena.in_progress():
		Arena.on_battle_lost()
		var pos: Vector2 = EncounterManager.last_player_position
		EncounterManager.last_player_position = Vector2.ZERO
		go_to_map(EncounterManager.return_map if EncounterManager.return_map != "" else START_MAP, "", pos)
		return
	var lost := int(CharacterStats.gold * DEFEAT_GOLD_LOSS)
	CharacterStats.add_gold(-lost)
	CharacterStats.current_hp = maxi(1, CharacterStats.get_max_hp() / 2)
	CharacterStats.current_mp = maxi(CharacterStats.current_mp, CharacterStats.get_max_mp() / 2)
	CharacterStats.stats_changed.emit()
	EncounterManager.last_player_position = Vector2.ZERO
	pending_message = [["Bautista", "Te trajeron desmayado desde el bosque. Tranquilo, acá nadie pregunta." + (" (Perdiste %d de oro.)" % lost if lost > 0 else "")]]
	go_to_map(START_MAP, "tavern")

# --- Nueva partida+ ---
## Lo que se conserva al empezar de nuevo (además de nivel, clase, atributos, habilidades, oro,
## equipo, mochila y bestiario): los logros, el contador y las recompensas únicas ya elegidas.
const NG_KEEP_FLAGS: Array[String] = ["puntos_4_por_nivel", "logros", "ng_plus", "arena_record", "revanchas", "arma_caliz",
	"armadura_ferrastral", "sello_centinela", "emblema_linaje"]
const NG_REWARD_ITEM := "emblema_linaje"

func ng_plus_level() -> int:
	return int(CharacterStats.get_flag("ng_plus", 0))

## Vencer a Varek en una Nueva partida+ da el Emblema del Linaje Eterno (una sola vez).
func _give_ng_plus_reward() -> void:
	if ng_plus_level() < 1 or bool(CharacterStats.get_flag("emblema_linaje", false)):
		return
	if DataManager.get_item_by_id(NG_REWARD_ITEM).is_empty():
		return
	if InventoryManager.add_item_by_id(NG_REWARD_ITEM, 1):
		CharacterStats.set_flag("emblema_linaje", true)

func start_new_game_plus() -> void:
	var cs := CharacterStats
	var keep := {}
	for k in NG_KEEP_FLAGS:
		if cs.story_flags.has(k):
			keep[k] = cs.story_flags[k]
	keep["ng_plus"] = ng_plus_level() + 1
	keep["intro_done"] = true
	keep["map"] = START_MAP
	cs.story_flags = keep
	cs.fragments.clear()
	cs.current_hp = cs.get_max_hp()
	cs.current_mp = cs.get_max_mp()
	cs.stats_changed.emit()
	QuestManager.reset()
	EncounterManager.last_player_position = Vector2.ZERO
	Logros.check()
	save_game(Vector2.ZERO)
	pending_message = [["Moco", "¿Otra vez? ¿En serio? Bueno... ahora todo está más fuerte. Pero vos también."],
		["Moco", "Nueva partida+ %d: los enemigos pegan más y dan más. Si le volvés a ganar a Varek, hay algo especial para vos." % ng_plus_level()]]
	go_to_map(START_MAP, "start")

# Descansar en la taberna: fundido a negro, vida y maná al máximo y guardar
func rest() -> void:
	var t := create_tween()
	t.tween_property(_fade, "color:a", 1.0, 0.4)
	await t.finished
	CharacterStats.current_hp = CharacterStats.get_max_hp()
	CharacterStats.current_mp = CharacterStats.get_max_mp()
	CharacterStats.stats_changed.emit()
	save_game()
	await get_tree().create_timer(0.6).timeout
	t = create_tween()
	t.tween_property(_fade, "color:a", 0.0, 0.4)
	await t.finished

# --- Guardado ---
func save_game(player_position = null) -> void:
	var data := CharacterStats.to_dictionary()
	data["inventory_data"] = InventoryManager.to_array()
	data["quests"] = QuestManager.to_dictionary()
	var pos: Vector2 = player_position if player_position is Vector2 else _player_position()
	data["position_x"] = int(pos.x)
	data["position_y"] = int(pos.y)
	DataManager.current_save_data.merge(data, true)
	APIService.save_game(data)

func _player_position() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	return player.global_position if player else Vector2.ZERO

func show_toast(text: String) -> void:
	toast.emit(text)
