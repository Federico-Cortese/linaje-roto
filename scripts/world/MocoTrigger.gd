extends Area2D

## Zona donde Moco hace un comentario la primera vez que la pisás.
## Cada línea puede ser "Nombre|texto"; sin nombre habla Moco.

@export var trigger_id: String = "comentario"
@export_multiline var lines: PackedStringArray = []
## Tamaño del área en píxeles
@export var size: Vector2 = Vector2(48, 48)

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	$CollisionShape2D.shape = shape
	if CharacterStats.get_flag("seen_" + trigger_id, false):
		queue_free()
		return
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player") or CharacterStats.get_flag("seen_" + trigger_id, false):
		return
	CharacterStats.set_flag("seen_" + trigger_id, true)
	var pairs: Array = []
	for line in lines:
		var parts := line.split("|", true, 1)
		pairs.append([parts[0], parts[1]] if parts.size() == 2 else ["Moco", line])
	await Dialog.say_lines(pairs)
	queue_free()
