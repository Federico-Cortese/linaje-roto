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

func _ready() -> void:
	add_to_group("interactable")
	add_to_group("moco")
	sprite.play("idle")

# Lo llama el mapa al cargar: aparece al lado del jugador
func attach_to(player: Node2D) -> void:
	_player = player
	global_position = player.global_position + Vector2(-14, 4)
	_trail.clear()

func _physics_process(_delta: float) -> void:
	if _player == null or get_tree().paused:
		return
	var head: Vector2 = _player.global_position
	if _trail.is_empty() or _trail[-1].distance_to(head) > 2.0:
		_trail.append(head)
		if _trail.size() > MAX_TRAIL:
			_trail.pop_front()
	# Avanza por el camino del jugador hasta quedar a FOLLOW_DISTANCE
	while _trail.size() > 1 and _trail[0].distance_to(head) > FOLLOW_DISTANCE and global_position.distance_to(head) > FOLLOW_DISTANCE:
		var target: Vector2 = _trail[0]
		var step := global_position.distance_to(target)
		if step < 1.5:
			_trail.pop_front()
			continue
		var before := global_position
		global_position = global_position.move_toward(target, 1.6)
		if absf(global_position.x - before.x) > 0.2:
			sprite.flip_h = global_position.x < before.x
		break
	sprite.speed_scale = 2.0 if global_position.distance_to(head) > FOLLOW_DISTANCE + 2 else 1.0

func interact(_by: Node2D) -> void:
	if _talking:
		return
	_talking = true
	await Dialog.say_lines(GameFlow.moco_lines())
	_talking = false
