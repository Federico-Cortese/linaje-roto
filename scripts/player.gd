extends CharacterBody2D

@export var speed: float = 110.0
@export var encounter_chance: float = 0.15
@export var distance_threshold: float = 32.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var btn_open_inventory: Button = $PlayerHUD/ActionButtons/BtnOpenInventory
@onready var btn_skill_tree: Button = $PlayerHUD/ActionButtons/BtnSkillTree
@onready var btn_save_game: Button = $PlayerHUD/ActionButtons/BtnSaveGame

var last_direction: String = "down"
var step_distance: float = 0.0
var last_position: Vector2

func _ready() -> void:
	add_to_group("player")
	
	if not APIService.game_loaded.is_connected(_on_game_loaded):
		APIService.game_loaded.connect(_on_game_loaded)
	
	if EncounterManager.last_player_position != Vector2.ZERO:
		global_position = EncounterManager.last_player_position
		EncounterManager.last_player_position = Vector2.ZERO
	elif APIService.jwt_token != "":
		APIService.load_game()
		
	last_position = global_position
	
	if btn_open_inventory:
		btn_open_inventory.pressed.connect(_on_inventory_button_pressed)
	
	if btn_save_game:
		btn_save_game.pressed.connect(_on_save_button_pressed)

	if btn_skill_tree:
		btn_skill_tree.pressed.connect(_on_skill_tree_button_pressed)

	# Estilo táctil de los botones del HUD
	UITheme.style_button(btn_open_inventory, UITheme.INVENTORY, 18)
	UITheme.style_button(btn_skill_tree, UITheme.SKILLS, 18)
	UITheme.style_button(btn_save_game, UITheme.SAVE, 18)

func _physics_process(_delta: float) -> void:
	var input_vector := Vector2.ZERO
	
	if Input.is_action_pressed("ui_right"):
		input_vector.x = 1
	elif Input.is_action_pressed("ui_left"):
		input_vector.x = -1
	elif Input.is_action_pressed("ui_down"):
		input_vector.y = 1
	elif Input.is_action_pressed("ui_up"):
		input_vector.y = -1

	velocity = input_vector * speed
	move_and_slide()
	
	_handle_animations(input_vector)
	_check_encounter_steps()

func _handle_animations(input: Vector2) -> void:
	if input != Vector2.ZERO:
		if input.x > 0:
			last_direction = "right"
		elif input.x < 0:
			last_direction = "left"
		elif input.y > 0:
			last_direction = "down"
		elif input.y < 0:
			last_direction = "up"
		animated_sprite.play("walk_" + last_direction)
	else:
		animated_sprite.play("idle_" + last_direction)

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

func _on_inventory_button_pressed() -> void:
	var inventory = get_tree().get_first_node_in_group("inventory_ui")
	if inventory and inventory.has_method("toggle_menu"):
		inventory.toggle_menu()

# Guarda la partida en el servidor (lo usan también los menús, ej. al evolucionar)
func save_to_server() -> void:
	_on_save_button_pressed()

# Los menús a pantalla completa (inventario, habilidades) esconden el HUD del mapa
func set_hud_visible(is_visible: bool) -> void:
	$PlayerHUD.visible = is_visible

func _on_skill_tree_button_pressed() -> void:
	var menu = get_tree().get_first_node_in_group("skill_tree_menu")
	if menu and menu.has_method("toggle_menu"):
		menu.toggle_menu()

func _on_save_button_pressed() -> void:
	print("Guardando datos en el servidor...")
	
	# Obtener inventario serializado
	var inventory_data: Array = []
	if InventoryManager and InventoryManager.has_method("to_array"):
		inventory_data = InventoryManager.to_array()

	# Construir payload limpio con estadísticas desacopladas
	var save_data: Dictionary = {}
	if CharacterStats:
		save_data = CharacterStats.to_dictionary()

	save_data["position_x"] = int(global_position.x)
	save_data["position_y"] = int(global_position.y)
	save_data["inventory_data"] = inventory_data

	APIService.save_game(save_data)

func _on_game_loaded(save_data: Dictionary) -> void:
	# 1. Cargar estadísticas y atributos en CharacterStats
	if CharacterStats:
		CharacterStats.load_from_dictionary(save_data)

	# 2. Cargar inventario mediante el manager
	if save_data.has("inventory_data") and typeof(save_data["inventory_data"]) == TYPE_ARRAY and InventoryManager:
		InventoryManager.from_array(save_data["inventory_data"])

	# 3. Restaurar posición del jugador
	if save_data.has("position_x") and save_data.has("position_y"):
		global_position = Vector2(save_data["position_x"], save_data["position_y"])
		last_position = global_position

	# 4. Refrescar la interfaz gráfica
	var inventory_ui = get_tree().get_first_node_in_group("inventory_ui")
	if inventory_ui and inventory_ui.has_method("update_ui"):
		inventory_ui.update_ui()

	print("Datos del jugador cargados correctamente desde el backend.")
