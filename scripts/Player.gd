extends CharacterBody2D

## Jugador en el mapa: movimiento en 8 direcciones (teclado o joystick), encuentros aleatorios,
## hablar con NPCs y HUD (vida, oro, botones). El layout vive en player.tscn.

const INTERACT_DISTANCE: float = 26.0

@export var speed: float = 78.0
@export var encounter_chance: float = 0.12
@export var distance_threshold: float = 24.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var camera: Camera2D = $Camera2D
@onready var hud: CanvasLayer = $PlayerHUD
@onready var btn_open_inventory: Button = %BtnOpenInventory
@onready var btn_save_game: Button = %BtnSaveGame
@onready var btn_options: Button = %BtnOptions
@onready var btn_interact: Button = %BtnInteract
@onready var btn_quest: Button = %BtnQuest
@onready var touch_controls: Control = %TouchControls
@onready var info_label: Label = %InfoLabel
@onready var hp_bar = %HPBar
@onready var xp_bar = %XPBar
@onready var gold_label: Label = %GoldLabel
@onready var toast_label: Label = %ToastLabel

var last_direction: String = "down"
var step_distance: float = 0.0
var last_position: Vector2
var _nearby: Node2D = null
var _toast_tween: Tween

func _ready() -> void:
	add_to_group("player")
	last_position = global_position
	btn_open_inventory.pressed.connect(_on_inventory_button_pressed)
	btn_save_game.pressed.connect(_on_save_button_pressed)
	btn_options.pressed.connect(func(): OptionsPanel.open(get_tree()))
	btn_interact.pressed.connect(interact)
	btn_quest.pressed.connect(quest_interact)
	btn_interact.visible = false
	btn_quest.visible = false
	touch_controls.visible = Settings.touch_controls
	Settings.changed.connect(func(): touch_controls.visible = Settings.touch_controls)
	toast_label.modulate.a = 0.0

	CharacterStats.stats_changed.connect(_refresh_hud)
	CharacterStats.gold_changed.connect(func(_g): _refresh_hud())
	APIService.game_saved.connect(_on_game_saved)
	GameFlow.toast.connect(show_toast)
	QuestManager.quest_ready.connect(func(id):
		show_toast("¡Misión cumplida: %s! Volvé a reclamarla" % QuestManager.get_quest(id).get("name", id)))
	_refresh_hud()

func _physics_process(_delta: float) -> void:
	if get_tree().paused:
		return
	var input_vector := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	# 8 direcciones a velocidad pareja (en diagonal no va más rápido; el joystick a medias, tampoco más lento)
	if input_vector != Vector2.ZERO:
		input_vector = input_vector.normalized()

	velocity = input_vector * speed
	move_and_slide()

	_handle_animations(input_vector)
	_check_encounter_steps()
	_update_nearby()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") and _nearby and not get_tree().paused:
		get_viewport().set_input_as_handled()
		interact()
	elif event.is_action_pressed("quest") and btn_quest.visible and not get_tree().paused:
		get_viewport().set_input_as_handled()
		quest_interact()

func _handle_animations(input: Vector2) -> void:
	if input != Vector2.ZERO:
		# En diagonal mira hacia el eje que más pesa (los sprites tienen 4 direcciones);
		# si pesan igual, sigue mirando para donde miraba
		var horiz := "right" if input.x > 0 else "left"
		var vert := "down" if input.y > 0 else "up"
		if absf(input.x) > absf(input.y) + 0.1:
			last_direction = horiz
		elif absf(input.y) > absf(input.x) + 0.1:
			last_direction = vert
		elif last_direction != horiz and last_direction != vert:
			last_direction = horiz
		animated_sprite.play("walk_" + last_direction)
	else:
		animated_sprite.play("idle_" + last_direction)

func face(direction: String) -> void:
	last_direction = direction
	animated_sprite.play("idle_" + direction)

# --- Encuentros ---
func _check_encounter_steps() -> void:
	if velocity != Vector2.ZERO:
		step_distance += global_position.distance_to(last_position)
		last_position = global_position
		if step_distance >= distance_threshold:
			step_distance = 0.0
			if EncounterManager.can_encounter and randf() <= encounter_chance:
				EncounterManager.last_player_position = global_position
				EncounterManager.trigger_encounter()
	else:
		last_position = global_position

# --- Hablar / interactuar ---
func _update_nearby() -> void:
	var best: Node2D = null
	var best_d := INTERACT_DISTANCE
	for node in get_tree().get_nodes_in_group("interactable"):
		if not node is Node2D or not node.is_visible_in_tree():
			continue
		var d: float = (node as Node2D).global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = node
	_nearby = best
	btn_interact.visible = best != null
	if best:
		var label = best.get("interact_label")
		btn_interact.text = str(label) if label else "Hablar"
	# "Misión" aparece solo si esa persona tiene una misión para ofrecer, reclamar o en curso
	var has_quest: bool = best != null and best.has_method("has_quest_option") and best.has_quest_option()
	btn_quest.visible = has_quest
	if has_quest:
		btn_quest.text = "¡Reclamar!" if QuestManager.marker_for(str(best.get("quest_giver"))) == "ready" else "Misión"

func interact() -> void:
	if _nearby == null or not _nearby.has_method("interact"):
		return
	_face_nearby()
	_nearby.interact(self)

func quest_interact() -> void:
	if _nearby == null or not _nearby.has_method("quest_interact"):
		return
	_face_nearby()
	_nearby.quest_interact(self)

func _face_nearby() -> void:
	velocity = Vector2.ZERO
	var dir := _nearby.global_position - global_position
	if absf(dir.x) > absf(dir.y):
		face("right" if dir.x > 0 else "left")
	else:
		face("down" if dir.y > 0 else "up")

# --- HUD ---
func _refresh_hud() -> void:
	if not is_node_ready():
		return
	info_label.text = "Nv %d  ·  %s" % [CharacterStats.level, CharacterStats.get_class_name()]
	hp_bar.set_value(CharacterStats.current_hp, CharacterStats.get_max_hp())
	xp_bar.set_value(CharacterStats.current_xp, CharacterStats.xp_to_next_level)
	gold_label.text = "%d oro" % CharacterStats.gold

func show_toast(text: String) -> void:
	toast_label.text = text
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_property(toast_label, "modulate:a", 1.0, 0.2)
	_toast_tween.tween_interval(1.8)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.5)

func _on_game_saved(ok: bool) -> void:
	AudioManager.play_sfx("save" if ok else "ui_error")
	show_toast("Partida guardada" if ok else "No se pudo guardar la partida en el dispositivo")

func _on_inventory_button_pressed() -> void:
	var inventory = get_tree().get_first_node_in_group("inventory_ui")
	if inventory and inventory.has_method("toggle_menu"):
		inventory.toggle_menu()

# Guarda la partida en el dispositivo (lo usan también los menús, ej. al evolucionar)
func save_to_server() -> void:
	GameFlow.save_game(global_position)

func _on_save_button_pressed() -> void:
	save_to_server()

# Los menús a pantalla completa (inventario, diálogos, tienda) esconden el HUD del mapa
func set_hud_visible(is_visible: bool) -> void:
	hud.visible = is_visible

# El mapa le pasa sus bordes para que la cámara no muestre fuera del mapa
func set_camera_limits(rect: Rect2i) -> void:
	camera.limit_left = rect.position.x
	camera.limit_top = rect.position.y
	camera.limit_right = rect.end.x
	camera.limit_bottom = rect.end.y
