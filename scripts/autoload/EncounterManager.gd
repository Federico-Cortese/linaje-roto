extends Node

var current_enemy: EnemyData
var enemy_pool: Array[EnemyData] = []

# Control de posición y zonas de combate
var last_player_position: Vector2 = Vector2.ZERO
var can_encounter: bool = false

func _ready() -> void:
	_setup_default_enemies()

func _setup_default_enemies() -> void:
	var slime = EnemyData.new()
	slime.name = "Slime Verde"
	slime.max_hp = 40
	slime.attack = 18
	slime.defense = 2
	slime.xp_reward = 25
	enemy_pool.append(slime)

func trigger_encounter() -> void:
	if enemy_pool.size() > 0:
		current_enemy = enemy_pool.pick_random()
		get_tree().change_scene_to_file("res://scenes/combat/battle.tscn")
