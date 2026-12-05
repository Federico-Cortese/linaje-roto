extends StaticBody2D

## Personaje con el que se puede hablar. Según `action`:
##   talk   solo habla
##   shop   abre la tienda `shop_id` (los textos salen del backoffice, pestaña Tiendas)
##   rest   ofrece descansar por `rest_cost` de oro (vida y maná al máximo)
##   battle habla y empieza un combate contra `enemy_id`; si ya lo venciste no aparece.
##          Con `required_fragments` > 0 no pelea hasta que tengas esos Fragmentos del Cáliz
##          (dice `locked_lines` y listo).

@export var npc_name: String = "Aldeano"
@export_multiline var lines: PackedStringArray = []
@export_enum("talk", "shop", "rest", "battle", "arena") var action: String = "talk"
@export var shop_id: String = ""
@export var rest_cost: int = 15
@export var enemy_id: String = ""
@export var required_fragments: int = 0
@export_multiline var locked_lines: PackedStringArray = []
@export var interact_label: String = "Hablar"
@export var facing: String = "down"
## Si da misiones: su id en el backoffice (pestaña Misiones, "Quién la da")
@export var quest_giver: String = ""
## Si tiene un jefe, este personaje aparece recién después de vencerlo (ej. un prisionero liberado)
@export var show_after_defeated: String = ""
## ...o desaparece después de vencerlo (ej. la Centinela del Paso, que después espera en la cumbre)
@export var hide_after_defeated: String = ""
## Recompensa única para elegir (UniqueRewards) cuando la misión `reward_quest` está completada
@export var reward_set: String = ""
@export var reward_quest: String = ""
## Si no está vacío y nunca cambiaste de clase (seguís siendo Marginado), dice esto en vez de `lines`
@export_multiline var lines_if_marginado: PackedStringArray = []
## Apariencia (si queda vacía usa la de la escena)
@export var frames: SpriteFrames
@export var sprite_offset: Vector2 = Vector2(0, -12)
@export var collision_size: Vector2 = Vector2(12, 8)

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var quest_mark: Sprite2D = $QuestMark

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
	if show_after_defeated != "" and not CharacterStats.has_defeated(show_after_defeated):
		queue_free()
		return
	if hide_after_defeated != "" and CharacterStats.has_defeated(hide_after_defeated):
		queue_free()
		return
	_face(facing)
	quest_mark.position = Vector2(0, sprite_offset.y * 2 - 10)
	QuestManager.quests_changed.connect(_refresh_mark)
	CharacterStats.stats_changed.connect(_refresh_mark)
	_refresh_mark()
	# la marca flota un poco
	var t := create_tween().set_loops()
	t.tween_property(quest_mark, "offset", Vector2(0, -2), 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(quest_mark, "offset", Vector2.ZERO, 0.5).set_trans(Tween.TRANS_SINE)

# ! amarillo: tiene una misión para vos · ? amarillo: ya la cumpliste · ? gris: la estás haciendo
func _refresh_mark() -> void:
	var mark := QuestManager.marker_for(quest_giver) if quest_giver != "" else ""
	# Una recompensa única esperando (ej. Orvan con el Ferrastral) se marca como misión para reclamar
	if reward_set != "" and QuestManager.get_status(reward_quest) == "done" and UniqueRewards.is_pending(reward_set):
		mark = "ready"
	quest_mark.visible = mark != ""
	quest_mark.frame = {"available": 0, "ready": 1, "active": 2}.get(mark, 0)

## ¿Tiene algo de misiones para hablar ahora? (ofrecer, reclamar o preguntar cómo vas)
## El jugador ve el botón "Misión" solo si esto da true.
func has_quest_option() -> bool:
	return quest_giver != "" and QuestManager.marker_for(quest_giver) != ""

## Botón "Misión": solo la charla de misiones, sin abrir la tienda ni nada más
func quest_interact(player: Node2D) -> void:
	if _busy or not has_quest_option():
		return
	_busy = true
	_look_at(player)
	await _handle_quests()
	_face(facing)
	_busy = false

# Habla de sus misiones. Devuelve true si hubo algo que decir.
func _handle_quests() -> bool:
	if quest_giver == "":
		return false
	var ids := QuestManager.quests_of(quest_giver)
	for id in ids:
		if QuestManager.get_status(id) == "ready":
			var q := QuestManager.get_quest(id)
			await Dialog.say(npc_name, str(q.get("complete_text", "¡Gracias!")))
			var rewards := QuestManager.claim(id)
			if rewards != "":
				await Dialog.say("", "Misión completada: %s\nRecompensa: %s" % [q.get("name", id), rewards])
			elif QuestManager.get_status(id) == "done":
				await Dialog.say("", "Misión completada: %s" % q.get("name", id))
			if id == reward_quest and reward_set != "":
				await UniqueRewards.offer(reward_set)
			return true
	for id in ids:
		if QuestManager.get_status(id) == "available":
			var q := QuestManager.get_quest(id)
			var choice: int = await Dialog.ask(npc_name, "%s\n\n%s  ·  Recompensa: %s" % [q.get("offer_text", q.get("description", "")), QuestManager.objective_text(id), QuestManager.reward_text(id)],
				["Aceptar misión", "No aceptar"])
			if choice == 0:
				QuestManager.accept(id)
				await Dialog.say("", "Misión aceptada: %s. La ves en Inventario → Misiones." % q.get("name", id))
			return true
	for id in ids:
		if QuestManager.get_status(id) == "active":
			var q := QuestManager.get_quest(id)
			await Dialog.say(npc_name, "%s\n(%s)" % [q.get("progress_text", "¿Ya está?"), QuestManager.objective_text(id)])
			return true
	return false

func _face(direction: String) -> void:
	if sprite.sprite_frames.has_animation("idle_" + direction):
		sprite.play("idle_" + direction)
	elif sprite.sprite_frames.has_animation("idle"):
		sprite.play("idle")

func _look_at(player: Node2D) -> void:
	var dir := player.global_position - global_position
	if absf(dir.x) > absf(dir.y):
		_face("right" if dir.x > 0 else "left")
	else:
		_face("down" if dir.y > 0 else "up")

## Botón "Hablar" (o "Comprar", "Enfrentar"...): lo de siempre, sin misiones
func interact(player: Node2D) -> void:
	if _busy:
		return
	_busy = true
	_look_at(player)
	# Recompensa única pendiente (ej. Orvan con el Ferrastral): primero eso
	if reward_set != "" and QuestManager.get_status(reward_quest) == "done" and UniqueRewards.is_pending(reward_set):
		await UniqueRewards.offer(reward_set)
		_face(facing)
		_busy = false
		return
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
					AudioManager.play_sfx("heal")
					await GameFlow.rest()
					await Dialog.say(npc_name, "¡Como nuevo! Vida y maná al máximo. Y guardé tu partida, por las dudas.")
				else:
					await Dialog.say(npc_name, "No te alcanza, che. Volvé con %d de oro." % rest_cost)
		"arena":
			await Arena.talk(global_position, player.global_position + (player.global_position - global_position).normalized() * 8.0)
		"battle":
			if CharacterStats.fragments.size() < required_fragments:
				if not locked_lines.is_empty():
					await Dialog.say_lines(_as_pairs(locked_lines))
				_face(facing)
				_busy = false
				return
			var said: PackedStringArray = lines
			if not lines_if_marginado.is_empty() and CharacterStats.current_class_id == "marginado":
				said = lines_if_marginado
			if not said.is_empty():
				await Dialog.say_lines(_as_pairs(said))
			GameFlow.start_battle(enemy_id, player.global_position + (player.global_position - global_position).normalized() * 8.0)
		_:
			if not lines.is_empty():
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
