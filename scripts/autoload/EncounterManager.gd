extends Node

## Elige qué enemigo aparece. Cada DangerZone del mapa avisa en qué zona estás
## y el enemigo sale del catálogo del servidor (pestaña Enemigos del Backoffice).

var current_enemy: EnemyData
var current_zone_id: String = ""

# Control de posición y zonas de combate
var last_player_position: Vector2 = Vector2.ZERO
var can_encounter: bool = false
# Mapa al que se vuelve después del combate
var return_map: String = ""

func enter_zone(zone_id: String) -> void:
	current_zone_id = zone_id
	can_encounter = true

func exit_zone(zone_id: String) -> void:
	if current_zone_id == zone_id:
		can_encounter = false

# Encuentro aleatorio: un enemigo común de la zona actual
func trigger_encounter() -> void:
	var pool := DataManager.get_zone_enemies(current_zone_id, false)
	if pool.is_empty():
		current_enemy = _fallback_enemy()
	else:
		current_enemy = EnemyData.from_dict(pool.pick_random())
	return_map = GameFlow.current_map
	can_encounter = false
	AudioManager.play_sfx("encounter")
	AudioManager.stop_music(0.4)
	GameFlow.change_scene(GameFlow.BATTLE_SCENE)

# Combate contra un enemigo puntual (jefes, eventos de historia)
func start_battle(enemy_id: String) -> void:
	var data: Dictionary = DataManager.get_enemy(enemy_id)
	current_enemy = EnemyData.from_dict(data) if not data.is_empty() else _fallback_enemy()
	if return_map == "":
		return_map = GameFlow.current_map
	can_encounter = false
	AudioManager.play_sfx("encounter")
	AudioManager.stop_music(0.4)
	GameFlow.change_scene(GameFlow.BATTLE_SCENE)

# Si el catálogo no llegó (servidor apagado), un slime para no romper el juego
func _fallback_enemy() -> EnemyData:
	return EnemyData.from_dict({"id": "slime", "name": "Slime", "level": 1, "max_hp": 34, "attack": 17, "defense": 1, "evasion": 3, "xp_reward": 14})
