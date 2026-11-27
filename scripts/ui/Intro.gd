extends Control

## Intro de la historia: viñetas con texto que se escribe solo.
## Tocá / Enter para seguir; "Saltar" termina la intro. El layout vive en intro.tscn.

const SLIDES: Array = [
	["res://assets/art/ui/intro_1.png", "En el reino de Valdoria, el poder se hereda. Durante siglos, el Cáliz del Linaje bendijo a cada casa noble con una de tres líneas."],
	["res://assets/art/ui/intro_1.png", "El Yunque, para los fuertes. El Astro, para los que dominan la magia. La Niebla, para los rápidos y precisos. La gente común no tenía ninguna."],
	["res://assets/art/ui/intro_2.png", "Hace veinte años, el Duque Varek Altalinaje quiso beber el Cáliz entero para tener las tres líneas. El Cáliz estalló. Lo llamaron la Quiebra."],
	["res://assets/art/ui/intro_2.png", "Sus fragmentos se dispersaron por el reino y el poder empezó a despertar en gente sin apellido. Los nobles los llaman Marginados. Varek los caza."],
	["res://assets/art/ui/intro_3.png", "En Raíz Baja, una aldea donde nunca pasa nada, vive un mozo de cuadra sin linaje... o con uno roto."],
	["res://assets/art/ui/intro_3.png", "Hoy, eso va a cambiar."],
]
const CHARS_PER_SECOND: float = 40.0

@onready var picture: SheetAnimation = %Picture
@onready var text_label: Label = %TextLabel
@onready var hint_label: Label = %HintLabel
@onready var btn_skip: Button = %BtnSkip

var index := -1
var _typing: Tween
var _done := false

func _ready() -> void:
	AudioManager.play_music("intro", 1.5)
	btn_skip.pressed.connect(_finish)
	gui_input.connect(_on_gui_input)
	_next()

func _next() -> void:
	index += 1
	if index >= SLIDES.size():
		_finish()
		return
	var slide: Array = SLIDES[index]
	if picture.slide_path != slide[0]:
		picture.modulate.a = 0.0
		picture.show_slide(slide[0])  # si hay hoja "_anim", la viñeta queda animada en loop
		create_tween().tween_property(picture, "modulate:a", 1.0, 0.6)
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
	GameFlow.finish_intro()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance()

func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
