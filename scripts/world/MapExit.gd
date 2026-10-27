extends Area2D

## Salida del mapa: al pisarla el jugador pasa a `target_map`, en el Marker2D `target_spawn`.

@export var target_map: String = "bosque_susurrante"
@export var target_spawn: String = "start"
## Tamaño del área en píxeles
@export var size: Vector2 = Vector2(16, 48)

var _armed := false

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	$CollisionShape2D.shape = shape
	body_entered.connect(_on_body_entered)
	# Si el jugador aparece encima de la salida, no la dispara hasta que se mueva
	await get_tree().create_timer(0.4).timeout
	_armed = true

func _on_body_entered(body: Node2D) -> void:
	if _armed and body.is_in_group("player"):
		_armed = false
		GameFlow.go_to_map(target_map, target_spawn)
