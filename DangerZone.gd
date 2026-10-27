extends Area2D

## Zona del mapa donde pueden aparecer enemigos. `zone_id` debe coincidir con el
## "Zona (id)" de los enemigos cargados en el Backoffice.

@export var zone_id: String = "bosque_susurrante"

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		EncounterManager.enter_zone(zone_id)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		EncounterManager.exit_zone(zone_id)
