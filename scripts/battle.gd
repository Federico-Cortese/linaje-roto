extends Node2D

@onready var ring_menu: Control = $UILayer/ActionRing
@onready var health_bar: ProgressBar = $UILayer/PlayerHUD/HealthBar
@onready var mana_bar: ProgressBar = $UILayer/PlayerHUD/ManaBar
@onready var tp_bar: ProgressBar = $UILayer/PlayerHUD/TPBar

# Barra de vida del enemigo
@onready var enemy_health_bar: ProgressBar = $EnemyMarker/EnemyHealthBar

@onready var btn_attack: Button = $UILayer/ActionRing/BtnAttack
@onready var btn_techniques: ExpandableSkillButton = $UILayer/ActionRing/BtnTechniques
@onready var btn_magic: ExpandableSkillButton = $UILayer/ActionRing/BtnMagic
@onready var btn_item: Button = $UILayer/ActionRing/BtnItem
@onready var btn_flee: Button = $UILayer/ActionRing/BtnFlee
@onready var hud_card: Panel = $UILayer/PlayerHUD/HUDCard

@onready var player_sprite: AnimatedSprite2D = $PlayerMarker/PlayerSprite
@onready var enemy_sprite: AnimatedSprite2D = $EnemyMarker/EnemySprite

# Valores de respaldo si el catálogo de habilidades no llegó del servidor
const FALLBACK_BASIC_TP: int = 10

# Anillo de acciones: óvalo alrededor del personaje, 5 botones cada 72°
const RING_RADIUS := Vector2(210, 150)
const RING_BUTTON_SIZE := Vector2(150, 60)
const RING_FONT_SIZE: int = 22

# Duraciones de efectos (en turnos del jugador)
const WAR_CRY_TURNS: int = 4
const ARMOR_BREAK_TURNS: int = 3

var current_enemy: EnemyData
var enemy_current_hp: int

# Efectos activos durante esta batalla
# Buffs del jugador: [{ "id", "atk", "def", "tp_per_turn", "turns" }]
var player_buffs: Array[Dictionary] = []
# Debuff de defensa del enemigo (Rompe Armaduras)
var enemy_defense_debuff: int = 0
var enemy_debuff_turns: int = 0

func _ready() -> void:
	player_sprite.play("idle")
	enemy_sprite.play("idle")

	_setup_enemy()

	# Los PT se conservan entre combates (no se reinician)

	health_bar.max_value = CharacterStats.get_max_hp()
	mana_bar.max_value = CharacterStats.get_max_mp()
	tp_bar.max_value = CharacterStats.MAX_TP
	_style_hud()
	update_hud(false)

	btn_attack.pressed.connect(_on_attack_pressed)
	btn_item.pressed.connect(_on_item_pressed)
	btn_flee.pressed.connect(_on_flee_pressed)

	UITheme.style_button(btn_attack, UITheme.ATTACK, RING_FONT_SIZE)
	UITheme.style_button(btn_item, UITheme.ITEM, RING_FONT_SIZE)
	UITheme.style_button(btn_flee, UITheme.FLEE, RING_FONT_SIZE)
	for btn in [btn_techniques, btn_magic]:
		btn.add_theme_font_size_override("font_size", RING_FONT_SIZE)
	_layout_ring.call_deferred()

	# Botones expandibles de Técnicas y Magias
	for btn in [btn_techniques, btn_magic]:
		btn.skill_chosen.connect(_on_skill_used)
		btn.expanded.connect(_on_skill_button_expanded.bind(btn))
		btn.collapsed.connect(_show_ring_buttons)

	CharacterStats.skill_leveled_up.connect(_on_skill_leveled_up)
	CharacterStats.branch_leveled_up.connect(_on_branch_leveled_up)

func _exit_tree() -> void:
	if CharacterStats.skill_leveled_up.is_connected(_on_skill_leveled_up):
		CharacterStats.skill_leveled_up.disconnect(_on_skill_leveled_up)
	if CharacterStats.branch_leveled_up.is_connected(_on_branch_leveled_up):
		CharacterStats.branch_leveled_up.disconnect(_on_branch_leveled_up)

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

# --- HUD ---
func _animate_bar(bar: ProgressBar, target_value: float, duration: float = 0.4) -> void:
	var tween := create_tween()
	tween.tween_property(bar, "value", target_value, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

# Coloca los botones en un óvalo alrededor del personaje (en coordenadas de pantalla)
func _layout_ring() -> void:
	var center := player_sprite.get_global_transform_with_canvas().origin
	var layout := [
		[btn_techniques, -126.0],
		[btn_magic, -54.0],
		[btn_attack, 18.0],
		[btn_flee, 90.0],
		[btn_item, 162.0],
	]
	for entry in layout:
		var btn: Button = entry[0]
		var angle := deg_to_rad(entry[1])
		btn.custom_minimum_size = RING_BUTTON_SIZE
		btn.size = RING_BUTTON_SIZE
		btn.position = center + Vector2(cos(angle), sin(angle)) * RING_RADIUS - RING_BUTTON_SIZE / 2.0

# Tarjeta del jugador: fondo, barras redondeadas y números sobre cada barra
func _style_hud() -> void:
	hud_card.add_theme_stylebox_override("panel", UITheme.make_panel(UITheme.PANEL_BG.lightened(0.02), UITheme.PANEL_BORDER, 16))
	var colors := {health_bar: Color("#d84040"), mana_bar: Color("#3a6fd8"), tp_bar: UITheme.TYPE_COLORS["tecnica"]}
	for bar in colors:
		bar.add_theme_stylebox_override("background", UITheme.make_box(Color(0, 0, 0, 0.45), 8))
		bar.add_theme_stylebox_override("fill", UITheme.make_box(colors[bar], 8))
		var label := Label.new()
		label.name = "ValueLabel"
		label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		label.add_theme_constant_override("outline_size", 4)
		UITheme.style_label(label, 14)
		bar.add_child(label)

func _set_bar_text(bar: ProgressBar, prefix: String, value: int) -> void:
	var label := bar.get_node_or_null("ValueLabel") as Label
	if label:
		label.text = "%s %d/%d" % [prefix, value, int(bar.max_value)]

func update_hud(animate: bool = true) -> void:
	_set_bar_text(health_bar, "Vida", CharacterStats.current_hp)
	_set_bar_text(mana_bar, "Maná", CharacterStats.current_mp)
	_set_bar_text(tp_bar, "PT", CharacterStats.current_tp)
	if animate:
		_animate_bar(health_bar, CharacterStats.current_hp)
		_animate_bar(mana_bar, CharacterStats.current_mp)
		_animate_bar(tp_bar, CharacterStats.current_tp)
	else:
		health_bar.value = CharacterStats.current_hp
		mana_bar.value = CharacterStats.current_mp
		tp_bar.value = CharacterStats.current_tp

func set_menu_enabled(is_enabled: bool) -> void:
	ring_menu.visible = is_enabled

# --- ESTADÍSTICAS EFECTIVAS (con buffs/debuffs) ---
func _get_buff_total(key: String) -> int:
	var total := 0
	for buff in player_buffs:
		total += int(buff.get(key, 0))
	return total

func _get_enemy_defense() -> int:
	var base := current_enemy.defense if current_enemy else 2
	return maxi(0, base - enemy_defense_debuff)

func _get_enemy_evasion() -> float:
	return current_enemy.evasion if current_enemy else 5.0

func _process_attack(raw_damage: int, target_evasion: float, target_defense: int, attacker_crit: float) -> Dictionary:
	if randf_range(0.0, 100.0) <= target_evasion:
		return {"damage": 0, "dodged": true, "crit": false}

	var is_crit := randf_range(0.0, 100.0) <= attacker_crit
	var final_damage := float(raw_damage) * (1.5 if is_crit else 1.0)
	var net_damage: int = max(1, int(final_damage) - target_defense)

	return {"damage": net_damage, "dodged": false, "crit": is_crit}

# --- ACCIONES DEL JUGADOR ---
func _on_attack_pressed() -> void:
	set_menu_enabled(false)
	var basic: Dictionary = DataManager.get_skill(CharacterStats.equipped_skills.get("basic", ""))
	if basic.is_empty():
		_fallback_basic_attack()
	else:
		_use_skill(basic)

# Mientras un botón de habilidades está expandido se ocultan los demás del anillo
func _on_skill_button_expanded(opened: Button) -> void:
	for child in ring_menu.get_children():
		if child is Control and child != opened:
			child.visible = false

func _show_ring_buttons() -> void:
	for child in ring_menu.get_children():
		if child is Control:
			child.visible = true

func _on_skill_used(skill_data: Dictionary) -> void:
	_use_skill(skill_data)

# Paga el costo de la habilidad: las técnicas usan PT, las magias PM, los básicos nada.
func _pay_skill_cost(skill: Dictionary) -> bool:
	match skill.get("skill_type", ""):
		"tecnica":
			return CharacterStats.consume_tp(int(skill.get("tp_cost", 0)))
		"magia":
			return CharacterStats.consume_mp(int(skill.get("mp_cost", 0)))
	return true

func _use_skill(skill: Dictionary) -> void:
	if not _pay_skill_cost(skill):
		set_menu_enabled(true)
		return

	match skill.get("id", ""):
		"warrior_magic_1":
			_apply_war_cry(skill)
		_:
			_apply_damage_skill(skill)

	CharacterStats.register_skill_use(skill)
	update_hud(true)
	_check_enemy_death()

func _apply_damage_skill(skill: Dictionary) -> void:
	var raw_damage := CharacterStats.get_skill_damage(skill) + _get_buff_total("atk")
	var defense := _get_enemy_defense()
	# Las magias ignoran la mitad de la defensa enemiga
	if skill.get("skill_type", "") == "magia":
		defense = int(defense * 0.5)

	var result := _process_attack(raw_damage, _get_enemy_evasion(), defense, CharacterStats.get_crit_chance())

	if result.dodged:
		_flash_sprite(enemy_sprite, Color(1, 1, 1, 0.3))
		return

	enemy_current_hp = max(0, enemy_current_hp - result.damage)
	_animate_bar(enemy_health_bar, enemy_current_hp)
	_flash_sprite(enemy_sprite, Color.YELLOW if result.crit else Color.RED)

	# Los PT se generan solo al impactar
	CharacterStats.add_generated_tp(int(skill.get("tp_generated", 0)))

	if skill.get("id", "") == "warrior_tech_1":
		_apply_armor_break(skill)

# Rompe Armaduras: baja la defensa enemiga según poder + escalado.
func _apply_armor_break(skill: Dictionary) -> void:
	enemy_defense_debuff = CharacterStats.get_skill_effect_power(skill)
	enemy_debuff_turns = ARMOR_BREAK_TURNS
	print("Rompe Armaduras: defensa enemiga -%d por %d turnos" % [enemy_defense_debuff, enemy_debuff_turns])

# Grito de Guerra: +ATK y +DEF según poder + escalado, y genera sus PT repartidos en la duración.
func _apply_war_cry(skill: Dictionary) -> void:
	var amount := CharacterStats.get_skill_effect_power(skill)
	var tp_per_turn := int(ceil(float(skill.get("tp_generated", 0)) / WAR_CRY_TURNS))

	# Si ya estaba activo se renueva en vez de acumularse
	player_buffs = player_buffs.filter(func(b): return b.get("id") != skill.get("id"))
	player_buffs.append({
		"id": skill.get("id"),
		"atk": amount,
		"def": amount,
		"tp_per_turn": tp_per_turn,
		"turns": WAR_CRY_TURNS,
	})
	_flash_sprite(player_sprite, Color.GREEN)
	print("Grito de Guerra: +%d ATK/DEF y +%d PT por turno durante %d turnos" % [amount, tp_per_turn, WAR_CRY_TURNS])

# Ataque básico de respaldo si no hay catálogo cargado (ej. al probar la escena suelta)
func _fallback_basic_attack() -> void:
	var raw := CharacterStats.get_attack() + _get_buff_total("atk")
	var result := _process_attack(raw, _get_enemy_evasion(), _get_enemy_defense(), CharacterStats.get_crit_chance())
	if result.dodged:
		_flash_sprite(enemy_sprite, Color(1, 1, 1, 0.3))
	else:
		enemy_current_hp = max(0, enemy_current_hp - result.damage)
		_animate_bar(enemy_health_bar, enemy_current_hp)
		_flash_sprite(enemy_sprite, Color.YELLOW if result.crit else Color.RED)
		CharacterStats.add_generated_tp(FALLBACK_BASIC_TP)
	update_hud(true)
	_check_enemy_death()

# Avanza un turno los buffs/debuffs activos (al comienzo del turno del jugador)
func _tick_effects() -> void:
	for buff in player_buffs:
		CharacterStats.add_generated_tp(int(buff.get("tp_per_turn", 0)))
		buff["turns"] = int(buff["turns"]) - 1
	player_buffs = player_buffs.filter(func(b): return int(b["turns"]) > 0)

	if enemy_debuff_turns > 0:
		enemy_debuff_turns -= 1
		if enemy_debuff_turns == 0:
			enemy_defense_debuff = 0
	update_hud(true)

func _on_skill_leveled_up(skill_id: String, new_level: int) -> void:
	var skill: Dictionary = DataManager.get_skill(skill_id)
	print("¡%s subió a nivel %d!" % [skill.get("name", skill_id), new_level])

func _on_branch_leveled_up(branch: String, new_level: int) -> void:
	print("¡La rama %s subió a nivel %d!" % [branch, new_level])

# --- FLUJO DEL COMBATE ---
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
	var player_defense := CharacterStats.get_defense() + _get_buff_total("def")

	var result := _process_attack(atk, CharacterStats.get_evasion(), player_defense, crit)

	if result.dodged:
		_flash_sprite(player_sprite, Color(1, 1, 1, 0.3))
	else:
		CharacterStats.take_damage(result.damage)
		update_hud(true)
		_flash_sprite(player_sprite, Color.YELLOW if result.crit else Color.RED)

	await get_tree().create_timer(0.6).timeout

	if CharacterStats.current_hp > 0:
		_tick_effects()
		set_menu_enabled(true)
	else:
		get_tree().change_scene_to_file("res://scenes/main.tscn")

func _flash_sprite(sprite: CanvasItem, color: Color) -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", color, 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
