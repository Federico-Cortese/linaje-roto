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
	_apply_difficulty(current_enemy)
	return_map = GameFlow.current_map
	can_encounter = false
	AudioManager.play_sfx("encounter")
	AudioManager.stop_music(0.4)
	GameFlow.change_scene(GameFlow.BATTLE_SCENE)

# Combate contra un enemigo puntual (jefes, eventos de historia)
func start_battle(enemy_id: String) -> void:
	var data: Dictionary = DataManager.get_enemy(enemy_id)
	current_enemy = EnemyData.from_dict(data) if not data.is_empty() else _fallback_enemy()
	_apply_difficulty(current_enemy)
	if return_map == "":
		return_map = GameFlow.current_map
	can_encounter = false
	AudioManager.play_sfx("encounter")
	AudioManager.stop_music(0.4)
	GameFlow.change_scene(GameFlow.BATTLE_SCENE)

## Nueva partida+ (todo más fuerte y da más) y oleadas de la Arena.
func _apply_difficulty(e: EnemyData) -> void:
	if Arena.rematch != "" and e.id == Arena.rematch:
		Arena.apply_rematch(e)
	var ng := int(CharacterStats.get_flag("ng_plus", 0))
	var hp_k := 1.0 + 0.5 * ng
	var atk_k := 1.0 + 0.45 * ng
	var def_k := 1.0 + 0.25 * ng
	var reward_k := 1.0 + 0.5 * ng
	if Arena.active:
		hp_k *= Arena.scale()
		atk_k *= 1.0 + (Arena.scale() - 1.0) * 0.6
		if Arena.is_champion():
			e.name = "Campeón " + e.name
	if hp_k == 1.0 and atk_k == 1.0:
		return
	e.max_hp = int(e.max_hp * hp_k)
	e.attack = int(e.attack * atk_k)
	e.defense = int(e.defense * def_k)
	e.xp_reward = int(e.xp_reward * reward_k * (1.5 if Arena.is_champion() else 1.0))
	e.gold_reward = int(e.gold_reward * reward_k)

# Si el catálogo no llegó (servidor apagado), un slime para no romper el juego
func _fallback_enemy() -> EnemyData:
	return EnemyData.from_dict({"id": "slime", "name": "Slime", "level": 1, "max_hp": 34, "attack": 17, "defense": 1, "evasion": 3, "xp_reward": 14})
