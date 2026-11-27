class_name TouchJoystick
extends Control

## Joystick táctil (abajo a la izquierda). Apoyás el dedo en la zona izquierda de la pantalla,
## el aro aparece ahí y arrastrando movés al personaje en 8 direcciones sin levantar el dedo.
## No mueve nada por su cuenta: aprieta las acciones move_* con la fuerza del arrastre,
## así el jugador lee lo mismo que con el teclado (Input.get_vector).
## Los dibujos son assets/art/ui/joystick_*.png (tools/art/touch.py).

const ACTIONS := {"left": "move_left", "right": "move_right", "up": "move_up", "down": "move_down"}

## Cuánto se puede alejar la perilla del centro (en píxeles de pantalla)
@export var radius: float = 54.0
## Por debajo de esto (0 a 1) no se mueve
@export var dead_zone: float = 0.2
## Zona donde se puede empezar a tocar: fracción de la pantalla desde abajo a la izquierda
@export var zone: Vector2 = Vector2(0.45, 0.7)
## Dónde descansa el aro: margen desde la esquina de abajo a la izquierda
@export var margin: Vector2 = Vector2(36, 32)

@onready var base: TextureRect = $Base
@onready var knob: TextureRect = $Knob

var _finger := -1
var _rest_center: Vector2
var _center: Vector2
var output := Vector2.ZERO
var _pressed := {}  # acciones que apretó el joystick (para no soltar las del teclado)

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_rest()
	resized.connect(func():
		_update_rest()
		if _finger == -1:
			_center = _rest_center
			_place(Vector2.ZERO))
	_place(Vector2.ZERO)
	_set_idle_look(true)
	visibility_changed.connect(func(): if not is_visible_in_tree(): _release())

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or get_tree().paused:
		if _finger != -1:
			_release()
		return
	if event is InputEventScreenTouch:
		if event.pressed and _finger == -1 and _in_zone(event.position):
			_finger = event.index
			_center = _to_local(event.position)
			_set_idle_look(false)
			_update(event.position)
			get_viewport().set_input_as_handled()
		elif not event.pressed and event.index == _finger:
			_release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _finger:
		_update(event.position)
		get_viewport().set_input_as_handled()

func _update_rest() -> void:
	_rest_center = Vector2(margin.x + base.size.x / 2.0, size.y - margin.y - base.size.y / 2.0)
	_center = _rest_center

func _in_zone(screen_pos: Vector2) -> bool:
	var p := _to_local(screen_pos)
	return p.x >= 0.0 and p.x <= size.x * zone.x and p.y >= size.y * (1.0 - zone.y) and p.y <= size.y

func _to_local(screen_pos: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * screen_pos

func _update(screen_pos: Vector2) -> void:
	var offset := _to_local(screen_pos) - _center
	if offset.length() > radius:
		offset = offset.normalized() * radius
	_place(offset)
	var v := offset / radius
	output = Vector2.ZERO if v.length() < dead_zone else v
	_apply(output)

func _place(offset: Vector2) -> void:
	base.position = _center - base.size / 2.0
	knob.position = _center + offset - knob.size / 2.0

func _release() -> void:
	_finger = -1
	output = Vector2.ZERO
	_apply(Vector2.ZERO)
	_center = _rest_center
	_place(Vector2.ZERO)
	_set_idle_look(true)

func _apply(v: Vector2) -> void:
	_press("left", maxf(0.0, -v.x))
	_press("right", maxf(0.0, v.x))
	_press("up", maxf(0.0, -v.y))
	_press("down", maxf(0.0, v.y))

func _press(dir: String, strength: float) -> void:
	var action: String = ACTIONS[dir]
	if strength > 0.0:
		Input.action_press(action, strength)
		_pressed[action] = true
	elif _pressed.has(action):
		Input.action_release(action)
		_pressed.erase(action)

# Quieto se ve más transparente para no tapar el mapa
func _set_idle_look(idle: bool) -> void:
	modulate.a = 0.55 if idle else 1.0

func _exit_tree() -> void:
	_apply(Vector2.ZERO)
