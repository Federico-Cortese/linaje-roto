extends Node

var current_enemy: EnemyData
var enemy_pool: Array[EnemyData] = []

# Guardar la última posición del personaje en el mapa
var last_player_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	# Enemigo por defecto si la lista está vacía
	var default_enemy = EnemyData.new()
	default_enemy.name = "Slime Verde"
	default_enemy.max_hp = 40
	default_enemy.attack = 18
	default_enemy.defense = 2
	enemy_pool.append(default_enemy)

func trigger_encounter() -> void:
	if enemy_pool.is_empty():
		return
	current_enemy = enemy_pool.pick_random()
	get_tree().change_scene_to_file("res://scenes/combat/battle.tscn")
