extends Node2D

## Raíz de cada mapa. Ubica al jugador (spawn o posición guardada), ajusta la cámara
## a los bordes del mapa y muestra el cartel con el nombre del lugar.

@export var map_id: String = "raiz_baja"
## Tamaño del mapa en tiles (lo completa el generador)
@export var map_size: Vector2i = Vector2i(40, 30)

const TILE: int = 16
const PropAnimator := preload("res://scripts/world/PropAnimator.gd")

@onready var player = %Player

func _ready() -> void:
	var props := PropAnimator.new()
	props.name = "PropAnimator"
	add_child(props)
	props.scan(get_node_or_null("Objects"))
	GameFlow.on_map_ready(map_id)
	AudioManager.play_music(str(GameFlow.MAPS.get(map_id, {}).get("music", map_id)))
	var spawn_name: String = GameFlow.pending_spawn
	var pos = GameFlow.pending_position
	if pos is Vector2 and pos != Vector2.ZERO:
		player.global_position = pos
	else:
		var marker := get_node_or_null("Spawns/" + (spawn_name if spawn_name != "" else "start")) as Node2D
		if marker == null:
			marker = get_node_or_null("Spawns/start") as Node2D
		if marker:
			player.global_position = marker.global_position
	GameFlow.pending_spawn = ""
	GameFlow.pending_position = null
	player.last_position = player.global_position
	var moco := get_node_or_null("Objects/Moco")
	if moco and moco.has_method("attach_to"):
		moco.attach_to(player)
	player.set_camera_limits(Rect2i(0, 0, map_size.x * TILE, map_size.y * TILE))
	player.show_toast(GameFlow.get_map_name(map_id))

	if not GameFlow.pending_message.is_empty():
		var lines: Array = GameFlow.pending_message
		GameFlow.pending_message = []
		await get_tree().create_timer(0.5).timeout
		await Dialog.say_lines(lines)
