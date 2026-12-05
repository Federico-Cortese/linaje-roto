extends Control

## Final del juego. GameFlow.ending_kind elige cuál:
##   "true"   vencer a Varek como Héroe (nunca cambiaste de clase): el Cáliz se rearma.
##   "normal" vencer a Varek habiendo cambiado de clase: termina con una pista para otra partida.
## Tocá / Enter para seguir. El layout es el mismo de la intro (ending.tscn).

const SLIDES_TRUE: Array = [
	["res://assets/art/ui/intro_2.png", "Varek cayó de rodillas. El corazón del Cáliz se le escapó del pecho y se partió en el aire, como hace veinte años."],
	["res://assets/art/ui/intro_1.png", "Pero esta vez no estalló. Los cinco fragmentos que llevabas empezaron a brillar... y tu linaje roto los llamó."],
	["res://assets/art/ui/ending_true.png", "El Cáliz se rearmó en tus manos. No eligió una línea: tenía las tres. Y ninguna. Como vos."],
	["res://assets/art/ui/ending_true.png", "Desde ese día el poder no se hereda. El Cáliz quedó en la plaza de Raíz Baja, al lado del pozo, para el que lo necesite."],
	["res://assets/art/ui/ending_true.png", "Fen reconstruyó el Archivo, abierto a todos. Selene y Nilo cuidan los Barrios. Nico pica piedra, pero porque quiere. E Ilse, por fin, duerme."],
	["res://assets/art/ui/ending_true.png", "Y Moco volvió al Reino Gelatina. Como rey. Dice que es demasiado sólido para el cargo. Nadie le cree."],
	["res://assets/art/ui/ending_true.png", "FIN\n\nGracias por jugar Linaje Roto."],
]

const SLIDES_NORMAL: Array = [
	["res://assets/art/ui/intro_2.png", "Varek cayó. El corazón del Cáliz se le escapó del pecho y se partió en mil pedazos."],
	["res://assets/art/ui/ending_normal.png", "Los fragmentos que llevabas se apagaron uno por uno. Habías elegido una línea... y una sola línea no alcanza para unir las tres."],
	["res://assets/art/ui/ending_normal.png", "Valdoria quedó libre de Varek. Pero el poder siguió roto y repartido, y los nobles volvieron a pelearse por los pedazos."],
	["res://assets/art/ui/ending_normal.png", "Fen, Nilo y Selene siguen protegiendo a los Marginados. Moco dice que está bien así. No le creas: Moco nunca está bien así."],
	["res://assets/art/ui/ending_normal.png", "La leyenda del héroe dice que el Cáliz solo se rearma en manos de quien nunca renegó de su linaje roto. De quien llegó al final siendo el que era al principio."],
	["res://assets/art/ui/ending_normal.png", "FIN... ¿o no?\n\nQuizás, en otra partida, el linaje roto despierte."],
]
const CHARS_PER_SECOND: float = 32.0

@onready var picture: SheetAnimation = %Picture
@onready var text_label: Label = %TextLabel
@onready var hint_label: Label = %HintLabel
@onready var btn_skip: Button = %BtnSkip

var slides: Array = SLIDES_NORMAL
var index := -1
var _typing: Tween
var _done := false

func _ready() -> void:
	var is_true := GameFlow.ending_kind == "true"
	slides = SLIDES_TRUE if is_true else SLIDES_NORMAL
	AudioManager.play_music("ending" if is_true else "intro", 2.0)
	btn_skip.text = "Terminar  ▸▸"
	btn_skip.pressed.connect(_finish)
	gui_input.connect(_on_gui_input)
	_next()

func _next() -> void:
	index += 1
	if index >= slides.size():
		_finish()
		return
	var slide: Array = slides[index]
	if picture.slide_path != slide[0]:
		picture.modulate.a = 0.0
		picture.show_slide(slide[0])  # si hay hoja "_anim", la viñeta queda animada en loop
		create_tween().tween_property(picture, "modulate:a", 1.0, 0.8)
	text_label.text = slide[1]
	text_label.visible_ratio = 0.0
	hint_label.visible = false
	_typing = create_tween()
	_typing.tween_property(text_label, "visible_ratio", 1.0, str(slide[1]).length() / CHARS_PER_SECOND)
	_typing.finished.connect(func(): hint_label.visible = true)

func _advance() -> void:
	if _typing and _typing.is_running():
		_typing.kill()
		text_label.visible_ratio = 1.0
		hint_label.visible = true
	else:
		_next()

func _finish() -> void:
	if _done:
		return
	_done = true
	# Después del final: ¿Nueva partida+?
	var ng := GameFlow.ng_plus_level() + 1
	var pick: int = await Dialog.ask("Linaje Roto", "¿Querés seguir con una Nueva partida+ %d? Conservás nivel, clase, habilidades, equipo y oro, y los enemigos se vuelven más fuertes." % ng,
		["Empezar Nueva partida+ %d" % ng, "Volver al menú"])
	if pick == 0:
		GameFlow.start_new_game_plus()
	else:
		GameFlow.go_to_title()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
