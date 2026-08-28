extends Node2D

@onready var ring_menu: Control = $PlayerMarker/RingMenu
@onready var health_bar: ProgressBar = $UILayer/PlayerHUD/HealthBar
@onready var mana_bar: ProgressBar = $UILayer/PlayerHUD/ManaBar

# Barra de vida del enemigo
@onready var enemy_health_bar: ProgressBar = $EnemyMarker/EnemyHealthBar

# Menú modular de técnicas (instanciado dentro de la escena)
@onready var skills_menu: Control = $UILayer/SkillsMenu

@onready var btn_attack: Button = $PlayerMarker/RingMenu/BtnAttack
@onready var btn_skill: Button = $PlayerMarker/RingMenu/BtnSkill
@onready var btn_item: Button = $PlayerMarker/RingMenu/BtnItem
@onready var btn_flee: Button = $PlayerMarker/RingMenu/BtnFlee

@onready var player_sprite: AnimatedSprite2D = $PlayerMarker/PlayerSprite
@onready var enemy_sprite: AnimatedSprite2D = $EnemyMarker/EnemySprite

var current_enemy: EnemyData
var enemy_current_hp: int

func _ready() -> void:
	player_sprite.play("idle")
	enemy_sprite.play("idle")

	_setup_enemy()
	
	health_bar.max_value = CharacterStats.get_max_hp()
	mana_bar.max_value = CharacterStats.get_max_mp()
	
	health_bar.value = CharacterStats.current_hp
	mana_bar.value = CharacterStats.current_mp

	btn_attack.pressed.connect(_on_attack_pressed)
	btn_skill.pressed.connect(_on_skill_pressed)
	btn_item.pressed.connect(_on_item_pressed)
	btn_flee.pressed.connect(_on_flee_pressed)
	
	# Conexión de señales con el submenú de técnicas
	if skills_menu:
		skills_menu.hide()
		skills_menu.skill_selected.connect(_on_skill_used)
		skills_menu.cancelled.connect(_on_skill_cancelled)

func _setup_enemy() -> void:
	current_enemy = EncounterManager.current_enemy
	if current_enemy:
		enemy_current_hp = current_enemy.max_hp
		if current_enemy.sprite:
			var frames = SpriteFrames.new()
			frames.add_frame("default", current_enemy.sprite)
			enemy_sprite.sprite_frames = frames
			enemy_sprite.play("default")
	else:
		enemy_current_hp = 50

	if enemy_health_bar:
		enemy_health_bar.max_value = enemy_current_hp
		enemy_health_bar.value = enemy_current_hp

func _animate_bar(bar: ProgressBar, target_value: float, duration: float = 0.4) -> void:
	var tween := create_tween()
	tween.tween_property(bar, "value", target_value, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func update_hud(animate: bool = true) -> void:
	if animate:
		_animate_bar(health_bar, CharacterStats.current_hp)
		_animate_bar(mana_bar, CharacterStats.current_mp)
	else:
		health_bar.value = CharacterStats.current_hp
		mana_bar.value = CharacterStats.current_mp

func set_menu_enabled(is_enabled: bool) -> void:
	ring_menu.visible = is_enabled

func _process_attack(raw_damage: int, target_evasion: float, target_defense: int, attacker_crit: float) -> Dictionary:
	if randf_range(0.0, 100.0) <= target_evasion:
		return {"damage": 0, "dodged": true, "crit": false}

	var is_crit := randf_range(0.0, 100.0) <= attacker_crit
	var final_damage := float(raw_damage) * (1.5 if is_crit else 1.0)
	var net_damage: int = max(1, int(final_damage) - target_defense)
	
	return {"damage": net_damage, "dodged": false, "crit": is_crit}

func _on_attack_pressed() -> void:
	set_menu_enabled(false)
	var evasion := current_enemy.evasion if current_enemy else 5.0
	var defense := current_enemy.defense if current_enemy else 2

	var result := _process_attack(CharacterStats.get_attack(), evasion, defense, CharacterStats.get_crit_chance())

	if result.dodged:
		_flash_sprite(enemy_sprite, Color(1, 1, 1, 0.3))
	else:
		enemy_current_hp = max(0, enemy_current_hp - result.damage)
		_animate_bar(enemy_health_bar, enemy_current_hp)
		_flash_sprite(enemy_sprite, Color.YELLOW if result.crit else Color.RED)

	_check_enemy_death()

func _on_skill_pressed() -> void:
	set_menu_enabled(false)
	if skills_menu and skills_menu.has_method("open_menu"):
		skills_menu.open_menu()

func _on_skill_cancelled() -> void:
	set_menu_enabled(true)

func _on_skill_used(skill_data: Dictionary) -> void:
	if CharacterStats.consume_mp(skill_data["cost"]):
		update_hud(true)
		
		var evasion := current_enemy.evasion if current_enemy else 5.0
		var defense := current_enemy.defense if current_enemy else 2
		var raw_damage: int = CharacterStats.magic * skill_data.get("power_multiplier", 2)

		var result := _process_attack(raw_damage, evasion, int(defense * 0.5), CharacterStats.get_crit_chance())

		if result.dodged:
			_flash_sprite(enemy_sprite, Color(1, 1, 1, 0.3))
		else:
			enemy_current_hp = max(0, enemy_current_hp - result.damage)
			_animate_bar(enemy_health_bar, enemy_current_hp)
			_flash_sprite(enemy_sprite, Color.YELLOW if result.crit else Color.CYAN)

		_check_enemy_death()
	else:
		set_menu_enabled(true)

func _check_enemy_death() -> void:
	if enemy_current_hp <= 0:
		await get_tree().create_timer(0.4).timeout
		enemy_sprite.visible = false
		if enemy_health_bar:
			enemy_health_bar.visible = false
		if current_enemy:
			CharacterStats.add_xp(current_enemy.xp_reward)
		await get_tree().create_timer(0.8).timeout
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	else:
		await get_tree().create_timer(0.8).timeout
		_enemy_turn()

func _on_item_pressed() -> void:
	set_menu_enabled(false)
	CharacterStats.heal(30)
	update_hud(true)
	await get_tree().create_timer(0.8).timeout
	_enemy_turn()

func _on_flee_pressed() -> void:
	set_menu_enabled(false)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _enemy_turn() -> void:
	var atk := current_enemy.attack if current_enemy else 10
	var crit := current_enemy.crit_chance if current_enemy else 3.0

	var result := _process_attack(atk, CharacterStats.get_evasion(), CharacterStats.get_defense(), crit)

	if result.dodged:
		_flash_sprite(player_sprite, Color(1, 1, 1, 0.3))
	else:
		CharacterStats.take_damage(result.damage)
		update_hud(true)
		_flash_sprite(player_sprite, Color.YELLOW if result.crit else Color.RED)

	await get_tree().create_timer(0.6).timeout

	if CharacterStats.current_hp > 0:
		set_menu_enabled(true)
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")

func _flash_sprite(sprite: CanvasItem, color: Color) -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", color, 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
