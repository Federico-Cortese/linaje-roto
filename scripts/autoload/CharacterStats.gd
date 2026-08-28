extends Node

# Experiencia y Nivel
var level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 100
var stat_points: int = 0

# Atributos Primarios
var strength: int = 10
var magic: int = 10
var agility: int = 10

# Estado Actual
var current_hp: int
var current_mp: int

# Equipamiento
var equip_hp: int = 0
var equip_mp: int = 0
var equip_attack: int = 0
var equip_defense: int = 0

func _ready() -> void:
	current_hp = get_max_hp()
	current_mp = get_max_mp()

# Métodos de Cálculo
func get_max_hp() -> int:
	return 50 + (strength * 10) + equip_hp

func get_max_mp() -> int:
	return 20 + (magic * 8) + equip_mp

func get_attack() -> int:
	return (strength * 2) + equip_attack

func get_defense() -> int:
	return int((strength * 0.5) + (agility * 0.5)) + equip_defense

func get_evasion() -> float:
	return agility * 0.5

func get_crit_chance() -> float:
	return (agility * 0.3) + (magic * 0.1)

# Asignación de Atributos
func add_stat_point(stat_name: String) -> bool:
	if stat_points <= 0:
		return false
		
	match stat_name:
		"fuerza":
			strength += 1
		"magia":
			magic += 1
		"agilidad":
			agility += 1
		_:
			return false
			
	stat_points -= 1
	return true

# Gestión de Estado
func heal(amount: int) -> void:
	current_hp = min(get_max_hp(), current_hp + amount)

func take_damage(amount: int) -> void:
	current_hp = max(0, current_hp - amount)

func consume_mp(amount: int) -> bool:
	if current_mp >= amount:
		current_mp -= amount
		return true
	return false

func add_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level += 1
		stat_points += 3
		xp_to_next_level = int(xp_to_next_level * 1.5)
		current_hp = get_max_hp()
		current_mp = get_max_mp()
