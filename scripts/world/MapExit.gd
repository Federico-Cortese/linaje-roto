extends Area2D

## Salida del mapa: al pisarla el jugador pasa a `target_map`, en el Marker2D `target_spawn`.
## Si `required_defeated` tiene un jefe y todavía no lo venciste, la salida está cerrada:
## se dicen `locked_lines` ("Nombre|texto") y el jugador retrocede un poco (`push`).
## Con `required_quest`, está cerrada hasta que aceptes esa misión (camino oculto).

@export var target_map: String = "bosque_susurrante"
@export var target_spawn: String = "start"
## Tamaño del área en píxeles
@export var size: Vector2 = Vector2(16, 48)
@export var required_defeated: String = ""
@export var locked_lines: PackedStringArray = []
@export var push: Vector2 = Vector2.ZERO
@export var required_quest: String = ""

var _armed := false

func _ready() -> void:
	var shape := RectangleShape2D.new()
	shape.size = size
	$CollisionShape2D.shape = shape
	body_entered.connect(_on_body_entered)
	# Si el jugador aparece encima de la salida, no la dispara hasta que se mueva
	await get_tree().create_timer(0.4).timeout
	_armed = true

func is_locked() -> bool:
	if required_quest != "" and QuestManager.get_status(required_quest) in ["none", "locked", "available"]:
		return true
	return required_defeated != "" and not CharacterStats.has_defeated(required_defeated)

func _on_body_entered(body: Node2D) -> void:
	if not _armed or not body.is_in_group("player"):
		return
	_armed = false
	if is_locked():
		body.global_position += push
		if not locked_lines.is_empty():
			var pairs: Array = []
			for line in locked_lines:
				var parts := String(line).split("|", true, 1)
				pairs.append([parts[0], parts[1]] if parts.size() == 2 else ["", line])
			await Dialog.say_lines(pairs)
		await get_tree().create_timer(0.3).timeout
		_armed = true
		return
	GameFlow.go_to_map(target_map, target_spawn)
