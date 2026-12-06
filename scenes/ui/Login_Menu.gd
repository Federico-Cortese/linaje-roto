class_name LoginMenu
extends Control

## Pantalla de arranque de Linaje Roto (versión sin internet).
## Ya no hay inicio de sesión: muestra el título, carga el catálogo que viene adentro del juego,
## busca las partidas guardadas en el dispositivo y pasa al menú principal.

@onready var title_label: Label = %Title
@onready var subtitle_label: Label = %Subtitle
@onready var card: PanelContainer = %Card
@onready var status_label: Label = %Status

func _ready() -> void:
	AudioManager.play_music("title")
	# La tarjeta de inicio de sesión ya no hace falta
	card.visible = false
	status_label.visible = false
	for node in [title_label, subtitle_label]:
		node.modulate.a = 0.0
	title_label.pivot_offset = title_label.size / 2.0
	title_label.scale = Vector2(0.9, 0.9)
	var tween := create_tween()
	tween.tween_property(title_label, "modulate:a", 1.0, 0.6)
	tween.parallel().tween_property(title_label, "scale", Vector2.ONE, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(subtitle_label, "modulate:a", 1.0, 0.4)
	tween.tween_interval(0.6)
	tween.finished.connect(_enter)
	APIService.load_catalog()

func _enter() -> void:
	GameFlow.save_slots = APIService.list_saves()
	GameFlow.go_to_title()

func _unhandled_input(event: InputEvent) -> void:
	# Tocar o apretar una tecla saltea la animación
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch) and event.is_pressed():
		get_viewport().set_input_as_handled()
		_enter()

## Compatibilidad con la versión online (ya no hay sesión que olvidar).
static func forget_native_login() -> void:
	pass
