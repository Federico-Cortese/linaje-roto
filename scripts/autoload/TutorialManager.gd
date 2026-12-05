extends CanvasLayer

## Tutoriales que salen UNA sola vez, justo cuando pasa algo por primera vez.
##   TutorialManager.trigger("bestiario")
## Lo visto se guarda en la partida (story_flags["tutoriales"]), así no se repite.
## Todos se pueden releer en el Inventario, pestaña Tutoriales (ver ORDER).

const TUTORIALS: Dictionary = {
	"combate": ["Combate por turnos",
		"Elegí una acción del anillo alrededor de tu personaje.\n\n• Ataque: no cuesta nada y te da PT (puntos de técnica).\n• Técnicas: gastan PT.  • Magias: gastan maná.\n• Después de usar una técnica o magia, se recarga 1 o 2 turnos (el número al lado del nombre).\n• Objetos: pociones. Usarlas también gasta tu turno.\n• Huir: no funciona contra los jefes.\n\nLos enemigos ahora aguantan más: pensá en qué orden usar tus habilidades."],
	"estados": ["Mejoras y males",
		"Las mejoras (Fuerza, Guardia...) y los males (Veneno, Debilitado...) duran TODO el combate, hasta que alguien los limpie.\n\nEl aturdir es la excepción: el enemigo pierde un solo turno.\n\nLas pociones de vida también curan el veneno y la quemadura. El Tónico purificador y las habilidades que limpian te sacan todos los males; el Polvo disipador y las que disipan le sacan las mejoras al enemigo."],
	"anulacion": ["Se anularon",
		"Una mejora y un mal opuestos se anulan entre sí.\n\nSi tenés Fuerza y el enemigo te baja el ataque, perdés la mejora, pero tampoco te queda el mal. Lo mismo con Guardia contra Defensa reducida, y con tus males sobre las mejoras del enemigo."],
	"inmunidad": ["Inmunidad",
		"Algunos enemigos no sufren ciertos males: las criaturas del pantano no se envenenan, los constructos no sangran...\n\nLos jefes nunca se aturden. Probá con otro tipo de habilidad."],
	"movimiento_enemigo": ["Movimientos especiales",
		"Los enemigos también tienen técnicas: pueden bajarte el ataque o la defensa, envenenarte, enfurecerse, curarse, limpiarse de tus males o quitarte tus mejoras.\n\nMirá la línea de estados arriba de cada barra para saber qué tiene cada uno."],
	"fase_jefe": ["Segunda fase",
		"Cuando un jefe baja a la mitad de su vida entra en su segunda fase: suelta su ataque definitivo y se vuelve más peligroso.\n\nTené vida de sobra y tus mejoras listas antes de llegar a ese punto."],
	"bestiario": ["Bestiario",
		"Cada enemigo que vencés queda anotado en el Bestiario (en tu menú).\n\nSi vencés muchas veces al mismo enemigo, lo dominás: desde ahí hacés más daño a TODA su familia (bestias, slimes, humanos...). Los bonus de varias familias dominadas se suman."],
	"dominio": ["¡Enemigo dominado!",
		"Dominaste a un enemigo: ahora hacés más daño a todos los de su familia. Lo ves en el nombre del enemigo al empezar el combate (+% daño) y en el Bestiario."],
	"nivel_habilidad": ["Tus habilidades suben de nivel",
		"Cada vez que usás una habilidad gana experiencia. Al subir de nivel pega más fuerte o sus efectos son mayores.\n\nUsá las que más te gusten: se van a ir haciendo más poderosas."],
	"nivel_rama": ["Ramas: Guerrero, Mago y Asesino",
		"Tus habilidades son de una rama: Guerrero, Mago o Asesino.\n\n• Cada vez que usás una habilidad en combate, suma un uso.\n• Con 5 usos sube al Nv 2 y con 10 más al Nv 3 (las básicas piden el doble).\n• Cada vez que una habilidad sube de nivel, su rama gana 1 punto.\n• Con 3 puntos la rama pasa al Nv 2, con 4 más al Nv 3, y así.\n\nSubir una rama desbloquea habilidades nuevas en el árbol (Inventario → Habilidades) y abre el camino a nuevas clases."],
	"clases": ["Elegir una clase",
		"Empezás como Marginado: no tenés clase, pero podés usar habilidades de todas las ramas.\n\nCuando cumplas los requisitos de una clase (nivel de rama y atributos) vas a poder evolucionar desde la pestaña Evolución de tu menú. Cada clase tiene sus pasivas, sus habilidades y su ulti. ¡Ya podés elegir una!"],
	"puntos": ["Subiste de nivel",
		"Cada nivel te da 4 puntos para repartir entre Fuerza, Mente y Agilidad desde tu menú.\n\n• Fuerza: daño de golpes y vida.\n• Mente: daño de magias y maná.\n• Agilidad: evasión y críticos.\n\nAlgunas clases piden un mínimo de cada uno."],
	"debilidades": ["¡Debilidad!",
		"Cada habilidad tiene un tipo de daño: contundente, cortante, perforante, fuego, hielo, rayo, sombra o luz (lo ves en el árbol de habilidades).\n\nSi el enemigo es débil a ese tipo, recibe +50% de daño. Las debilidades que descubrís quedan anotadas al lado de su nombre y en el Bestiario."],
	"fragmentos": ["Fragmentos del Cáliz",
		"Cada jefe suelta un Fragmento del Cáliz. Nunca se gastan, y sirven para tres cosas:\n\n• Evolucionar: algunas clases piden fragmentos (pestaña Evolución).\n• Hay algo en Raíz Baja que solo se abre con los cinco.\n• El Duque Varek no pelea con nadie que no los traiga todos."],
	"ulti": ["¡Ulti lista!",
		"Llegaste a 100 PT: tu ulti está disponible. Cuantos más PT tengas al usarla (hasta 200), más fuerte pega. Gasta todos tus PT."],
}

# Orden en que se muestran en la pestaña Tutoriales del inventario
const ORDER: Array[String] = ["combate", "estados", "anulacion", "inmunidad", "movimiento_enemigo", "debilidades", "fase_jefe", "ulti",
	"puntos", "nivel_habilidad", "nivel_rama", "clases", "bestiario", "dominio", "fragmentos"]

var _queue: Array[String] = []
var _showing := false
var _was_paused := false
var _root: Control
var _title: Label
var _text: Label
var _button: Button

func _ready() -> void:
	layer = 90
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	CharacterStats.skill_leveled_up.connect(func(_id, _lv): trigger("nivel_habilidad"))
	CharacterStats.branch_leveled_up.connect(func(_b, _lv): _on_branch_up())
	CharacterStats.enemy_mastered.connect(func(_id): trigger("dominio"))
	CharacterStats.fragment_obtained.connect(func(_id): trigger("fragmentos"))
	CharacterStats.tp_changed.connect(_on_tp_changed)
	CharacterStats.stats_changed.connect(_on_stats_changed)

## Muestra el tutorial la primera vez (si estás jugando). Si ya se vio, no hace nada.
func trigger(id: String) -> void:
	if not TUTORIALS.has(id) or has_seen(id) or _queue.has(id) or not _in_game():
		return
	_mark_seen(id)
	_queue.append(id)
	if not _showing:
		_show_next()

func has_seen(id: String) -> bool:
	var seen = CharacterStats.get_flag("tutoriales", {})
	return seen is Dictionary and bool(seen.get(id, false))

func _mark_seen(id: String) -> void:
	var seen = CharacterStats.get_flag("tutoriales", {})
	if not seen is Dictionary:
		seen = {}
	seen[id] = true
	CharacterStats.set_flag("tutoriales", seen)

# Solo en el mundo o en combate (no en el título ni al cargar la partida)
func _in_game() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var path := scene.scene_file_path
	return path.contains("/maps/") or path.contains("/combat/")

func _on_branch_up() -> void:
	trigger("nivel_rama")
	# ¿Ya se puede evolucionar a alguna clase?
	for option in CharacterStats.get_evolution_options():
		if CharacterStats.meets_evolution_requirements(option):
			trigger("clases")
			return

func _on_tp_changed(tp: int) -> void:
	if tp >= CharacterStats.ULTI_MIN_TP and not CharacterStats.get_class_ulti().is_empty():
		trigger("ulti")

func _on_stats_changed() -> void:
	if CharacterStats.stat_points > 0 and CharacterStats.level > 1:
		trigger("puntos")

# Mientras hay un tutorial en pantalla el juego queda en pausa (también el combate)
func _show_next() -> void:
	if _queue.is_empty():
		_showing = false
		_root.visible = false
		get_tree().paused = _was_paused
		return
	if not _showing:
		_was_paused = get_tree().paused
		get_tree().paused = true
	_showing = true
	var id: String = _queue.pop_front()
	_title.text = str(TUTORIALS[id][0])
	_text.text = str(TUTORIALS[id][1])
	_root.visible = true
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.2)
	AudioManager.play_sfx("ui_open", -4.0)
	_button.grab_focus.call_deferred()

func _on_ok() -> void:
	AudioManager.play_sfx("ui_confirm", -6.0)
	_show_next()

func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.55)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(center)

	var panel := PanelContainer.new()
	panel.theme_type_variation = &"PanelMain"
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)

	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	panel.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)

	var tag := Label.new()
	tag.text = "TUTORIAL"
	tag.theme_type_variation = &"LabelSoft"
	box.add_child(tag)

	_title = Label.new()
	_title.theme_type_variation = &"LabelGold"
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_title)

	_text = Label.new()
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(584, 0)
	box.add_child(_text)

	_button = Button.new()
	_button.text = "Entendido"
	_button.theme_type_variation = &"BtnSave"
	_button.custom_minimum_size = Vector2(220, 52)
	_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	_button.pressed.connect(_on_ok)
	box.add_child(_button)
