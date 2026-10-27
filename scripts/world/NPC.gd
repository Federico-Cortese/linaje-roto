extends StaticBody2D

## Personaje con el que se puede hablar. Según `action`:
##   talk   solo habla
##   shop   abre la tienda `shop_id` (los textos salen del backoffice, pestaña Tiendas)
##   rest   ofrece descansar por `rest_cost` de oro (vida y maná al máximo)
##   battle habla y empieza un combate contra `enemy_id`; si ya lo venciste no aparece

@export var npc_name: String = "Aldeano"
@export_multiline var lines: PackedStringArray = []
@export_enum("talk", "shop", "rest", "battle") var action: String = "talk"
@export var shop_id: String = ""
@export var rest_cost: int = 15
@export var enemy_id: String = ""
@export var interact_label: String = "Hablar"
@export var facing: String = "down"
## Apariencia (si queda vacía usa la de la escena)
@export var frames: SpriteFrames
@export var sprite_offset: Vector2 = Vector2(0, -12)
@export var collision_size: Vector2 = Vector2(12, 8)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var _busy := false

func _ready() -> void:
	add_to_group("interactable")
	if frames:
		sprite.sprite_frames = frames
	sprite.offset = sprite_offset
	var shape := RectangleShape2D.new()
	shape.size = collision_size
	$CollisionShape2D.shape = shape
	$CollisionShape2D.position = Vector2(0, -collision_size.y / 2.0 + 1)
	if action == "battle" and enemy_id != "" and CharacterStats.has_defeated(enemy_id):
		queue_free()
		return
	_face(facing)

func _face(direction: String) -> void:
	if sprite.sprite_frames.has_animation("idle_" + direction):
		sprite.play("idle_" + direction)
	elif sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

func interact(player: Node2D) -> void:
	if _busy:
		return
	_busy = true
	var dir := player.global_position - global_position
	if absf(dir.x) > absf(dir.y):
		_face("right" if dir.x > 0 else "left")
	else:
		_face("down" if dir.y > 0 else "up")

	match action:
		"shop":
			var shop: Dictionary = DataManager.get_shop(shop_id)
			var greeting := str(shop.get("greeting", "")) if not shop.is_empty() else ""
			if greeting != "":
				await Dialog.say(npc_name, greeting)
			elif not lines.is_empty():
				await Dialog.say_lines(_as_pairs(lines))
			if shop.is_empty():
				await Dialog.say(npc_name, "Hoy no tengo nada para vender. (No se cargaron las tiendas: ¿está prendido el servidor?)")
			else:
				await Shop.open(shop_id)
		"rest":
			if not lines.is_empty():
				await Dialog.say_lines(_as_pairs(lines))
			var choice: int = await Dialog.ask(npc_name, "¿Querés descansar? Cama limpia, sopa tibia: %d de oro." % rest_cost,
				["Descansar (%d oro)" % rest_cost, "No, gracias"])
			if choice == 0:
				if CharacterStats.spend_gold(rest_cost):
					await GameFlow.rest()
					await Dialog.say(npc_name, "¡Como nuevo! Vida y maná al máximo. Y guardé tu partida, por las dudas.")
				else:
					await Dialog.say(npc_name, "No te alcanza, che. Volvé con %d de oro." % rest_cost)
		"battle":
			if not lines.is_empty():
				await Dialog.say_lines(_as_pairs(lines))
			GameFlow.start_battle(enemy_id, player.global_position + (player.global_position - global_position).normalized() * 8.0)
		_:
			await Dialog.say_lines(_as_pairs(lines))
	_face(facing)
	_busy = false

# Cada línea puede ser "Nombre|texto" para que hable otro (ej. Moco); si no, habla este NPC
func _as_pairs(text_lines: PackedStringArray) -> Array:
	var result: Array = []
	for line in text_lines:
		var parts := line.split("|", true, 1)
		if parts.size() == 2:
			result.append([parts[0], parts[1]])
		else:
			result.append([npc_name, line])
	return result
