extends Node2D

## Moco, el slime que te sigue a todos lados. Va detrás del jugador siguiendo su camino
## y se le puede hablar: comenta según el mapa y lo que pasó en la historia.

const FOLLOW_DISTANCE: float = 22.0
const MAX_TRAIL: int = 120

@export var npc_name: String = "Moco"
@export var interact_label: String = "Hablar con Moco"

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _player: Node2D
var _trail: Array[Vector2] = []
var _talking := false
var _vx := 0.0

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("moco")
	sprite.play("idle")

# Lo llama el mapa al cargar: aparece al lado del jugador
func attach_to(player: Node2D) -> void:
	_player = player
	global_position = player.global_position + Vector2(-14, 4)
	_trail.clear()

func _physics_process(delta: float) -> void:
	if _player == null or get_tree().paused:
		return
	var head: Vector2 = _player.global_position
	if _trail.is_empty() or _trail[-1].distance_to(head) > 2.0:
		_trail.append(head)
		if _trail.size() > MAX_TRAIL:
			_trail.pop_front()
	var to_head := global_position.distance_to(head)
	# Muy lejos (ej. cambio de mapa raro): aparece al lado
	if to_head > 220.0:
		global_position = head + Vector2(-14, 4)
		_trail = [head]
		return
	var before := global_position
	# Si el jugador está cerca (o dando vueltas alrededor), Moco se queda quieto:
	# no persigue el camino viejo ni se da vuelta a cada rato.
	if to_head > FOLLOW_DISTANCE:
		var target := _point_behind(FOLLOW_DISTANCE)
		var speed := 92.0 if to_head < FOLLOW_DISTANCE * 2.5 else 170.0
		global_position = global_position.move_toward(target, speed * delta)
	# Mira para donde se mueve, pero solo si se mueve de verdad (sin titilar)
	var vx := (global_position.x - before.x) / maxf(delta, 0.001)
	_vx = lerpf(_vx, vx, 0.25)
	if _vx < -12.0:
		sprite.flip_h = true
	elif _vx > 12.0:
		sprite.flip_h = false
	sprite.speed_scale = 2.0 if to_head > FOLLOW_DISTANCE + 6 else 1.0

# Punto del camino del jugador que queda a `dist` píxeles por detrás de él
func _point_behind(dist: float) -> Vector2:
	var left := dist
	var i := _trail.size() - 1
	while i > 0:
		var seg := _trail[i].distance_to(_trail[i - 1])
		if seg >= left:
			return _trail[i].move_toward(_trail[i - 1], left)
		left -= seg
		i -= 1
	# El camino es más corto que la distancia: ir hacia el principio, sin pasarse
	if i == 0 and _trail.size() > 0:
		# recorta lo viejo para que no vuelva por donde ya no hace falta
		return _trail[0]
	return global_position

func interact(_by: Node2D) -> void:
	if _talking:
		return
	_talking = true
	await Dialog.say_lines(GameFlow.moco_lines())
	_talking = false
