extends Node2D

# --- NODOS DE UI Y MENÚ ---
@onready var ring_menu: Control = $PlayerMarker/RingMenu
@onready var health_bar: ProgressBar = $UILayer/PlayerHUD/HealthBar
@onready var mana_bar: ProgressBar = $UILayer/PlayerHUD/ManaBar

# Botones de acción
@onready var btn_attack: Button = $PlayerMarker/RingMenu/BtnAttack
@onready var btn_skill: Button = $PlayerMarker/RingMenu/BtnSkill
@onready var btn_item: Button = $PlayerMarker/RingMenu/BtnItem
@onready var btn_flee: Button = $PlayerMarker/RingMenu/BtnFlee

# Sprites animados
@onready var player_sprite: AnimatedSprite2D = $PlayerMarker/PlayerSprite
@onready var enemy_sprite: AnimatedSprite2D = $EnemyMarker/EnemySprite

# --- ESTADÍSTICAS PRIMARIAS Y SECUNDARIAS DEL JUGADOR ---
var level: int = 1
var strength: int = 10     # Fuerza -> Aumenta HP y Ataque
var magic: int = 10        # Magia -> Aumenta MP y Daño de Habilidad
var agility: int = 10      # Agilidad -> Aumenta Defensa, Esquive y Crítico

# Modificadores por equipamiento
var equip_hp: int = 0
var equip_mp: int = 0
var equip_attack: int = 0
var equip_defense: int = 0
var equip_evasion: float = 0.0
var equip_crit_chance: float = 0.0

# Valores calculados dinámicamente
var max_hp: int
var current_hp: int
var max_mp: int
var current_mp: int

# --- ESTADÍSTICAS BÁSICAS DEL ENEMIGO ---
var enemy_max_hp: int = 50
var enemy_current_hp: int = 50
var enemy_attack: int = 12
var enemy_defense: int = 3
var enemy_evasion: float = 5.0      # 5% de probabilidad de esquivar
var enemy_crit_chance: float = 3.0  # 3% de probabilidad de crítico

func _ready() -> void:
	# Iniciar animaciones de reposo
	player_sprite.play("idle")
	enemy_sprite.play("idle")

	# Recalcular atributos iniciales del jugador
	_recalculate_player_stats()
	current_hp = max_hp
	current_mp = max_mp

	# Configurar rangos máximos en la interfaz
	health_bar.max_value = max_hp
	mana_bar.max_value = max_mp
	update_hud()

	# Conectar señales de los botones
	btn_attack.pressed.connect(_on_attack_pressed)
	btn_skill.pressed.connect(_on_skill_pressed)
	btn_item.pressed.connect(_on_item_pressed)
	btn_flee.pressed.connect(_on_flee_pressed)

# --- FÓRMULAS DE ATRIBUTOS SECUNDARIOS ---

func _recalculate_player_stats() -> void:
	max_hp = 50 + (strength * 10) + equip_hp
	max_mp = 20 + (magic * 8) + equip_mp

func get_player_attack() -> int:
	return (strength * 2) + equip_attack

func get_player_defense() -> int:
	return int((strength * 0.5) + (agility * 0.5)) + equip_defense

func get_player_evasion() -> float:
	return (agility * 0.5) + equip_evasion

func get_player_crit_chance() -> float:
	return (agility * 0.3) + (magic * 0.1) + equip_crit_chance

func update_hud() -> void:
	health_bar.value = current_hp
	mana_bar.value = current_mp

func set_menu_enabled(is_enabled: bool) -> void:
	ring_menu.visible = is_enabled

# --- CÁLCULO GENERAL DE COMBATE ---

func _process_attack(raw_damage: int, target_evasion: float, target_defense: int, attacker_crit_chance: float) -> Dictionary:
	# 1. Comprobar si el objetivo esquiva el golpe
	var roll_evasion := randf_range(0.0, 100.0)
	if roll_evasion <= target_evasion:
		return {"damage": 0, "dodged": true, "crit": false}

	# 2. Comprobar si hay golpe crítico (Multiplica el daño x1.5)
	var roll_crit := randf_range(0.0, 100.0)
	var is_crit := roll_crit <= attacker_crit_chance
	var final_damage := float(raw_damage)
	if is_crit:
		final_damage *= 1.5

	# 3. Aplicar mitigación por defensa (mínimo 1 de daño)
	var net_damage: int = max(1, int(final_damage) - target_defense)
	return {"damage": net_damage, "dodged": false, "crit": is_crit}

# --- ACCIONES DEL JUGADOR ---

func _on_attack_pressed() -> void:
	set_menu_enabled(false)

	# Calcular impacto usando atributos físicos
	var result := _process_attack(
		get_player_attack(),
		enemy_evasion,
		enemy_defense,
		get_player_crit_chance()
	)

	if result.dodged:
		# Animación rápida indicando que el enemigo esquivó
		var tween = create_tween()
		tween.tween_property(enemy_sprite, "modulate", Color(1, 1, 1, 0.3), 0.1)
		tween.tween_property(enemy_sprite, "modulate", Color.WHITE, 0.1)
	else:
		enemy_current_hp = max(0, enemy_current_hp - result.damage)
		# Feedback visual de impacto (Amarillo si es crítico, Rojo si es normal)
		var flash_color := Color.YELLOW if result.crit else Color.RED
		var tween = create_tween()
		tween.tween_property(enemy_sprite, "modulate", flash_color, 0.1)
		tween.tween_property(enemy_sprite, "modulate", Color.WHITE, 0.1)

	if enemy_current_hp <= 0:
		await get_tree().create_timer(0.4).timeout
		enemy_sprite.visible = false
		return

	await get_tree().create_timer(0.8).timeout
	enemy_turn()

func _on_skill_pressed() -> void:
	if current_mp >= 10:
		set_menu_enabled(false)
		current_mp -= 10
		update_hud()

		# El daño mágico escala principalmente con la Magia
		var magic_power := magic * 3
		var result := _process_attack(
			magic_power,
			enemy_evasion,
			int(enemy_defense * 0.5), # La magia ignora el 50% de la defensa enemiga
			get_player_crit_chance()
		)

		if result.dodged:
			var tween = create_tween()
			tween.tween_property(enemy_sprite, "modulate", Color(1, 1, 1, 0.3), 0.1)
			tween.tween_property(enemy_sprite, "modulate", Color.WHITE, 0.1)
		else:
			enemy_current_hp = max(0, enemy_current_hp - result.damage)
			var flash_color := Color.YELLOW if result.crit else Color.CYAN
			var tween = create_tween()
			tween.tween_property(enemy_sprite, "modulate", flash_color, 0.1)
			tween.tween_property(enemy_sprite, "modulate", Color.WHITE, 0.1)

		if enemy_current_hp <= 0:
			await get_tree().create_timer(0.4).timeout
			enemy_sprite.visible = false
			return

		await get_tree().create_timer(0.8).timeout
		enemy_turn()

func _on_item_pressed() -> void:
	set_menu_enabled(false)
	
	# Curación progresiva
	current_hp = min(max_hp, current_hp + 30)
	update_hud()

	await get_tree().create_timer(0.8).timeout
	enemy_turn()

func _on_flee_pressed() -> void:
	set_menu_enabled(false)

# --- TURNO DEL ENEMIGO ---

func enemy_turn() -> void:
	var result := _process_attack(
		enemy_attack,
		get_player_evasion(),
		get_player_defense(),
		enemy_crit_chance
	)

	if result.dodged:
		# Transparencia rápida cuando el héroe esquiva
		var tween = create_tween()
		tween.tween_property(player_sprite, "modulate", Color(1, 1, 1, 0.3), 0.1)
		tween.tween_property(player_sprite, "modulate", Color.WHITE, 0.1)
	else:
		current_hp = max(0, current_hp - result.damage)
		update_hud()
		
		var flash_color := Color.YELLOW if result.crit else Color.RED
		var tween = create_tween()
		tween.tween_property(player_sprite, "modulate", flash_color, 0.1)
		tween.tween_property(player_sprite, "modulate", Color.WHITE, 0.1)

	await get_tree().create_timer(0.6).timeout

	if current_hp > 0:
		set_menu_enabled(true)
