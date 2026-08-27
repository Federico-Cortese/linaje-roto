extends Node

# --- EXPERIENCIA Y NIVEL ---
var level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 100
var stat_points: int = 0

# --- ESTADÍSTICAS PRIMARIAS ---
var strength: int = 10     # Fuerza
var magic: int = 10        # Magia
var agility: int = 10      # Agilidad

# --- ESTADO EN TIEMPO REAL ---
var current_hp: int
var current_mp: int

# --- BONIFICADORES DE EQUIPAMIENTO ---
var equip_hp: int = 0
var equip_mp: int = 0
var equip_attack: int = 0
var equip_defense: int = 0
var equip_evasion: float = 0.0
var equip_crit_chance: float = 0.0

func _ready() -> void:
	# Inicializar la vida y maná al máximo al arrancar el juego
	current_hp = get_max_hp()
	current_mp = get_max_mp()

# --- ESTADÍSTICAS SECUNDARIAS (Cálculos) ---

func get_max_hp() -> int:
	var base_hp := 50
	return base_hp + (strength * 10) + equip_hp

func get_max_mp() -> int:
	var base_mp := 20
	return base_mp + (magic * 8) + equip_mp

func get_attack() -> int:
	return (strength * 2) + equip_attack

func get_defense() -> int:
	return int((strength * 0.5) + (agility * 0.5)) + equip_defense

func get_evasion() -> float:
	return (agility * 0.5) + equip_evasion

func get_crit_chance() -> float:
	return (agility * 0.3) + (magic * 0.1) + equip_crit_chance

# --- GESTIÓN DE SALUD Y MANÁ ---

func heal(amount: int) -> void:
	current_hp = min(get_max_hp(), current_hp + amount)

func restore_mp(amount: int) -> void:
	current_mp = min(get_max_mp(), current_mp + amount)

func take_damage(amount: int) -> void:
	current_hp = max(0, current_hp - amount)

func consume_mp(amount: int) -> bool:
	if current_mp >= amount:
		current_mp -= amount
		return true
	return false

# --- SISTEMA DE EXPERIENCIA Y NIVEL ---

func add_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_to_next_level:
		_level_up()

func _level_up() -> void:
	current_xp -= xp_to_next_level
	level += 1
	stat_points += 3 # Otorgar 3 puntos por cada nivel subido
	xp_to_next_level = int(xp_to_next_level * 1.5) # La experiencia requerida sube un 50%
	
	# Restaurar salud y maná al subir de nivel
	current_hp = get_max_hp()
	current_mp = get_max_mp()

# --- ASIGNACIÓN DE PUNTOS ---

func add_stat_point(stat_name: String) -> bool:
	if stat_points <= 0:
		return false
		
	match stat_name.to_lower():
		"strength", "fuerza":
			strength += 1
			# Al aumentar fuerza, sube el HP máximo y restauramos la diferencia
			current_hp += 10
		"magic", "magia":
			magic += 1
			current_mp += 8
		"agility", "agilidad":
			agility += 1
		_:
			return false
			
	stat_points -= 1
	return true
