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

@onready var player_sprite: AnimatedSprite2D = $PlayerMarker/PlayerSprite
@onready var enemy_sprite: AnimatedSprite2D = $EnemyMarker/EnemySprite
@onready var enemy_name_label: Label = $UILayer/EnemyNameLabel
@onready var battle_log: Label = $UILayer/BattleLog
@onready var item_menu = $UILayer/ItemMenu

# Valores de respaldo si el catálogo de habilidades no llegó del servidor
const FALLBACK_BASIC_TP: int = 10

# Anillo de acciones: óvalo alrededor del personaje, 5 botones cada 72°
const RING_RADIUS := Vector2(210, 130)
const RING_BUTTON_SIZE := Vector2(150, 60)

# El Héroe despierta cuando la vida baja de este porcentaje frente al jefe final
const HERO_AWAKEN_HP_RATIO: float = 0.3
# Veneno que aplican los enemigos con poison_attack
const ENEMY_POISON_TURNS: int = 3
const DEFENSE_SCALE: float = 60.0

var current_enemy: EnemyData
var enemy_current_hp: int

# --- Efectos activos durante esta batalla ---
# Buffs del jugador: [{ "id", "atk", "def", "tp_per_turn", "turns" }]
var player_buffs: Array[Dictionary] = []
# Debuffs del enemigo: { "def": {"amount", "turns"}, "atk": {"amount", "turns"} }
var enemy_debuffs: Dictionary = {}
# Veneno sobre el enemigo y sobre el jugador: { "damage", "turns" }
var enemy_poison: Dictionary = {}
var player_poison: Dictionary = {}
var enemy_stunned_turns: int = 0
var hero_awakened: bool = false

func _ready() -> void:
	player_sprite.play("idle")
	player_sprite.animation_finished.connect(func(): player_sprite.play("idle"))

	_setup_enemy()

	# Los PT se conservan entre combates (no se reinician)

	health_bar.max_value = CharacterStats.get_max_hp()
	mana_bar.max_value = CharacterStats.get_max_mp()
	tp_bar.max_value = CharacterStats.MAX_TP
	update_hud(false)

	btn_attack.pressed.connect(_on_attack_pressed)
	btn_item.pressed.connect(_on_item_pressed)
	item_menu.item_chosen.connect(_on_item_chosen)
	item_menu.cancelled.connect(_on_item_menu_cancelled)
	btn_flee.pressed.connect(_on_flee_pressed)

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

func _sheet_frames(texture: Texture2D, count: int) -> SpriteFrames:
	var frames := SpriteFrames.new()
	frames.add_animation("idle")
	frames.set_animation_speed("idle", 3.0)
	var w := texture.get_width() / count
	for i in count:
		var atlas := AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = Rect2(i * w, 0, w, texture.get_height())
		frames.add_frame("idle", atlas)
	return frames

func _play_player(anim: String) -> void:
	if player_sprite.sprite_frames and player_sprite.sprite_frames.has_animation(anim):
		player_sprite.play(anim)

func _setup_enemy() -> void:
	current_enemy = EncounterManager.current_enemy
	if current_enemy:
		enemy_current_hp = current_enemy.max_hp
		if current_enemy.sprite:
			enemy_sprite.sprite_frames = _sheet_frames(current_enemy.sprite, 2)
			enemy_sprite.play("idle")
			# los sprites se apoyan en el suelo y la barra de vida va arriba
			var h := float(current_enemy.sprite.get_height())
			var w := current_enemy.sprite.get_width() / 2.0
			enemy_sprite.offset = Vector2(0, -h / 2.0)
			enemy_health_bar.position = Vector2(-maxf(12.0, w / 2.0), -h - 6.0)
			enemy_health_bar.size = Vector2(maxf(24.0, w), 4.0)
	else:
		enemy_current_hp = 50

	if enemy_health_bar:
		enemy_health_bar.max_value = enemy_current_hp
		enemy_health_bar.value = enemy_current_hp

	if current_enemy:
		enemy_name_label.text = "%s  ·  Nv %d" % [current_enemy.name, current_enemy.level]
		var bonus := CharacterStats.get_family_damage_bonus(current_enemy.family)
		if bonus > 0:
			enemy_name_label.text += "  ·  +%d%% daño" % bonus
		enemy_name_label.theme_type_variation = &"LabelGold" if current_enemy.is_boss else &"LabelSubtitle"
		_log("¡Apareció %s!" % current_enemy.name if not current_enemy.is_boss else "¡%s te corta el paso!" % current_enemy.name)
	else:
		enemy_name_label.text = ""

# --- HUD ---
func _animate_bar(bar: ProgressBar, target_value: float, duration: float = 0.4) -> void:
	var tween := create_tween()
	tween.tween_property(bar, "value", target_value, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

# Convierte una posición del mundo a pantalla usando la cámara del combate
# (no la cámara activa del viewport, que en una transición puede ser otra)
func _to_screen(world_pos: Vector2) -> Vector2:
	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera == null:
		return get_viewport().get_canvas_transform() * world_pos
	camera.make_current()
	var viewport_size := get_viewport().get_visible_rect().size
	return (world_pos - camera.global_position) * camera.zoom + viewport_size / 2.0

# Coloca los botones en un óvalo alrededor del personaje (en coordenadas de pantalla)
func _layout_ring() -> void:
	# Centro en el cuerpo del personaje (no en los pies)
	var center := _to_screen(player_sprite.to_global(player_sprite.offset))
	var hud_card := get_node_or_null("UILayer/PlayerHUD/HUDCard") as Control
	var hud_rect := hud_card.get_global_rect().grow(10) if hud_card else Rect2()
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
		# Nunca encima del cuadro de vida/maná/PT: si choca, sube hasta quedar arriba
		if hud_card and Rect2(btn.position, RING_BUTTON_SIZE).intersects(hud_rect):
			btn.position.y = hud_rect.position.y - RING_BUTTON_SIZE.y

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
# Bonus del bestiario contra la familia del enemigo actual
func _family_multiplier() -> float:
	if current_enemy == null:
		return 1.0
	return 1.0 + CharacterStats.get_family_damage_bonus(current_enemy.family) / 100.0

func _player_crit() -> float:
	return CharacterStats.get_crit_chance() + _get_buff_total("crit")

func _player_evasion() -> float:
	return minf(75.0, CharacterStats.get_evasion() + _get_buff_total("evasion"))

func _get_buff_total(key: String) -> int:
	var total := 0
	for buff in player_buffs:
		total += int(buff.get(key, 0))
	return total

func _get_debuff(stat: String) -> int:
	return int(enemy_debuffs.get(stat, {}).get("amount", 0))

func _get_enemy_defense() -> int:
	var base := current_enemy.defense if current_enemy else 2
	return maxi(0, base - _get_debuff("def"))

func _get_enemy_attack() -> int:
	var base := current_enemy.attack if current_enemy else 10
	return maxi(1, base - _get_debuff("atk"))

func _get_enemy_evasion() -> float:
	return current_enemy.evasion if current_enemy else 5.0

func _enemy_trait() -> String:
	return current_enemy.trait_type if current_enemy else "none"

func _process_attack(raw_damage: int, target_evasion: float, target_defense: int, attacker_crit: float) -> Dictionary:
	if randf_range(0.0, 100.0) <= target_evasion:
		return {"damage": 0, "dodged": true, "crit": false}

	var is_crit := randf_range(0.0, 100.0) <= attacker_crit
	var final_damage := float(raw_damage) * (1.5 if is_crit else 1.0)
	# La defensa reduce en porcentaje: 60 de defensa = la mitad del daño
	var net_damage: int = max(1, int(round(final_damage * DEFENSE_SCALE / (DEFENSE_SCALE + maxi(0, target_defense)))))

	return {"damage": net_damage, "dodged": false, "crit": is_crit}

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

	_log(str(skill.get("name", "")))
	_play_player("cast" if CharacterStats.is_support_skill(skill) or skill.get("skill_type", "") == "magia" else "attack")
	if CharacterStats.is_support_skill(skill):
		_apply_support_skill(skill)
	else:
		_apply_damage_skill(skill)

	CharacterStats.register_skill_use(skill)
	update_hud(true)
	_check_enemy_death()

# Habilidades de daño: uno o varios golpes y su efecto al impactar
func _apply_damage_skill(skill: Dictionary) -> void:
	var hits := maxi(1, int(skill.get("hits", 1)))
	var is_magic: bool = skill.get("skill_type", "") == "magia"
	var effect := str(skill.get("effect_type", "none"))
	var landed := 0
	var total := 0

	for i in hits:
		var raw := CharacterStats.get_skill_damage(skill) + _get_buff_total("atk")
		if is_magic:
			raw = int(raw * (1.0 + _get_buff_total("magic_pct") / 100.0))
		raw = int(raw * _family_multiplier())
		# Resistencia física de algunos enemigos
		if not is_magic and _enemy_trait() == "physical_resist":
			raw = int(raw * (1.0 - current_enemy.trait_value / 100.0))
		var defense := _get_enemy_defense()
		if is_magic:
			defense = int(defense * 0.5) # la magia ignora la mitad de la defensa
		var result := _process_attack(raw, _get_enemy_evasion(), defense, _player_crit())
		if result.dodged:
			_flash_sprite(enemy_sprite, Color(1, 1, 1, 0.3))
			continue
		landed += 1
		total += result.damage
		enemy_current_hp = max(0, enemy_current_hp - result.damage)
		_flash_sprite(enemy_sprite, Color.YELLOW if result.crit else Color.RED)
		if effect == "lifesteal":
			CharacterStats.heal(int(result.damage * int(skill.get("effect_value", 0)) / 100.0))
		elif effect == "mana_drain":
			_restore_mp(int(result.damage * CharacterStats.get_skill_effect_value(skill) / 100.0))
		if enemy_current_hp <= 0:
			break

	_animate_bar(enemy_health_bar, enemy_current_hp)
	if landed == 0:
		_log("%s esquivó el ataque" % _enemy_name())
		return

	_log("%s: %d de daño%s" % [skill.get("name", "Ataque"), total, " (%d golpes)" % landed if hits > 1 else ""])
	# Los PT se generan solo si el ataque impacta
	CharacterStats.add_generated_tp(int(skill.get("tp_generated", 0)))
	_apply_on_hit_effect(skill, effect)

func _apply_on_hit_effect(skill: Dictionary, effect: String) -> void:
	var power := CharacterStats.get_skill_effect_power(skill)
	var turns := maxi(1, int(skill.get("effect_turns", 1)))
	match effect:
		"debuff_def", "debuff_atk":
			var stat := "def" if effect == "debuff_def" else "atk"
			enemy_debuffs[stat] = {"amount": power, "turns": turns}
			_log("%s pierde %d de %s por %d turnos" % [_enemy_name(), power, "defensa" if stat == "def" else "ataque", turns])
		"poison":
			enemy_poison = {"damage": maxi(1, power / 2), "turns": turns}
			_log("%s queda envenenado" % _enemy_name())
		"stun":
			if randf_range(0.0, 100.0) < int(skill.get("effect_value", 0)):
				enemy_stunned_turns = turns
				_log("¡%s quedó aturdido!" % _enemy_name())

# Habilidades sin daño: buffs y curación
func _apply_support_skill(skill: Dictionary) -> void:
	var effect := str(skill.get("effect_type", "none"))
	var power := CharacterStats.get_skill_effect_power(skill)
	var turns := maxi(1, int(skill.get("effect_turns", 1)))
	var tp := int(skill.get("tp_generated", 0))

	if effect == "mp_restore":
		var gained := _restore_mp(CharacterStats.get_mp_restore_amount(skill))
		CharacterStats.add_generated_tp(tp)
		_log("Recuperaste %d de maná" % gained)
		_flash_sprite(player_sprite, Color(0.6, 0.8, 1))
		return

	if effect == "heal":
		var before := CharacterStats.current_hp
		CharacterStats.heal(power * 2)
		CharacterStats.add_generated_tp(tp)
		_log("Recuperaste %d de vida" % (CharacterStats.current_hp - before))
		_flash_sprite(player_sprite, Color.GREEN)
		return

	# Si ya estaba activo se renueva en vez de acumularse; sus PT se reparten en la duración
	player_buffs = player_buffs.filter(func(b): return b.get("id") != skill.get("id"))
	player_buffs.append({
		"id": skill.get("id"),
		"atk": power if effect in ["buff_atk", "buff_atk_def"] else 0,
		"def": power if effect in ["buff_def", "buff_atk_def"] else 0,
		"magic_pct": CharacterStats.get_skill_effect_value(skill) if effect == "buff_magic" else 0,
		"evasion": CharacterStats.get_skill_effect_value(skill) if effect in ["buff_evasion", "buff_evasion_crit"] else 0,
		"crit": CharacterStats.get_skill_effect_value(skill) if effect in ["buff_crit", "buff_evasion_crit"] else 0,
		"tp_per_turn": int(ceil(float(tp) / turns)),
		"turns": turns,
	})
	_log(CharacterStats.describe_skill_effect(skill))
	_flash_sprite(player_sprite, Color.GREEN)

func _restore_mp(amount: int) -> int:
	var before := CharacterStats.current_mp
	CharacterStats.current_mp = mini(CharacterStats.get_max_mp(), CharacterStats.current_mp + maxi(0, amount))
	CharacterStats.stats_changed.emit()
	return CharacterStats.current_mp - before

# Ataque básico de respaldo si no hay catálogo cargado (ej. al probar la escena suelta)
func _fallback_basic_attack() -> void:
	var raw := int((CharacterStats.get_attack() + _get_buff_total("atk")) * _family_multiplier())
	var result := _process_attack(raw, _get_enemy_evasion(), _get_enemy_defense(), _player_crit())
	if result.dodged:
		_flash_sprite(enemy_sprite, Color(1, 1, 1, 0.3))
	else:
		enemy_current_hp = max(0, enemy_current_hp - result.damage)
		_animate_bar(enemy_health_bar, enemy_current_hp)
		_flash_sprite(enemy_sprite, Color.YELLOW if result.crit else Color.RED)
		CharacterStats.add_generated_tp(FALLBACK_BASIC_TP)
		_log("Ataque: %d de daño" % result.damage)
	update_hud(true)
	_check_enemy_death()

# Avanza un turno los efectos del jugador (al comienzo de su turno)
func _tick_player_effects() -> void:
	for buff in player_buffs:
		CharacterStats.add_generated_tp(int(buff.get("tp_per_turn", 0)))
		buff["turns"] = int(buff["turns"]) - 1
	player_buffs = player_buffs.filter(func(b): return int(b["turns"]) > 0)

	if not player_poison.is_empty():
		CharacterStats.take_damage(int(player_poison["damage"]))
		_log("El veneno te quita %d de vida" % int(player_poison["damage"]))
		_flash_sprite(player_sprite, Color(0.6, 1, 0.4))
		player_poison["turns"] = int(player_poison["turns"]) - 1
		if int(player_poison["turns"]) <= 0:
			player_poison = {}
	update_hud(true)

# Avanza un turno los efectos del enemigo (al comienzo de su turno)
func _tick_enemy_effects() -> void:
	for stat in enemy_debuffs.keys():
		enemy_debuffs[stat]["turns"] = int(enemy_debuffs[stat]["turns"]) - 1
		if int(enemy_debuffs[stat]["turns"]) <= 0:
			enemy_debuffs.erase(stat)

	if not enemy_poison.is_empty():
		enemy_current_hp = max(0, enemy_current_hp - int(enemy_poison["damage"]))
		_log("%s sufre %d por veneno" % [_enemy_name(), int(enemy_poison["damage"])])
		_flash_sprite(enemy_sprite, Color(0.6, 1, 0.4))
		enemy_poison["turns"] = int(enemy_poison["turns"]) - 1
		if int(enemy_poison["turns"]) <= 0:
			enemy_poison = {}

	if _enemy_trait() == "regen" and enemy_current_hp > 0:
		var amount := maxi(1, int(current_enemy.max_hp * current_enemy.trait_value / 100.0))
		enemy_current_hp = mini(current_enemy.max_hp, enemy_current_hp + amount)
		_log("%s se regenera %d" % [_enemy_name(), amount])
	_animate_bar(enemy_health_bar, enemy_current_hp)

func _on_skill_leveled_up(skill_id: String, new_level: int) -> void:
	var skill: Dictionary = DataManager.get_skill(skill_id)
	print("¡%s subió a nivel %d!" % [skill.get("name", skill_id), new_level])

func _on_branch_leveled_up(branch: String, new_level: int) -> void:
	print("¡La rama %s subió a nivel %d!" % [branch, new_level])

# --- FLUJO DEL COMBATE ---
func _check_enemy_death() -> void:
	if enemy_current_hp <= 0:
		await _victory()
	else:
		await get_tree().create_timer(0.8).timeout
		_enemy_turn()

func _victory() -> void:
	set_menu_enabled(false)
	await get_tree().create_timer(0.4).timeout
	enemy_sprite.visible = false
	if enemy_health_bar:
		enemy_health_bar.visible = false

	if current_enemy:
		var xp := CharacterStats.get_xp_for_enemy(current_enemy.xp_reward, current_enemy.level)
		var level_before := CharacterStats.level
		CharacterStats.add_xp(xp)
		_log("¡Ganaste! +%d XP%s" % [xp, "  ·  ¡Subiste a nivel %d!" % CharacterStats.level if CharacterStats.level > level_before else ""])
		if current_enemy.gold_reward > 0:
			var gold := int(current_enemy.gold_reward * randf_range(0.8, 1.2)) if not current_enemy.is_boss else current_enemy.gold_reward
			CharacterStats.add_gold(gold)
			await get_tree().create_timer(0.9).timeout
			_log("Encontraste %d de oro" % gold)
		if current_enemy.is_boss:
			CharacterStats.mark_defeated(current_enemy.id)
		if CharacterStats.record_kill(current_enemy.id):
			await get_tree().create_timer(1.2).timeout
			var fam := CharacterStats.get_family_label(current_enemy.family).to_lower()
			_log("¡Dominaste a %s! Ahora hacés +%d%% de daño a %s" % [current_enemy.name, CharacterStats.get_family_damage_bonus(current_enemy.family), fam])
		if current_enemy.drops_fragment and CharacterStats.add_fragment(current_enemy.id):
			await get_tree().create_timer(1.2).timeout
			_log("¡Obtuviste un Fragmento del Cáliz! (%d)" % CharacterStats.fragments.size())
	await get_tree().create_timer(1.6).timeout
	if current_enemy and current_enemy.is_boss:
		GameFlow.save_game(EncounterManager.last_player_position)
	GameFlow.return_from_battle()

func _on_item_pressed() -> void:
	if not item_menu.has_consumables():
		_log("No tenés objetos para usar")
		return
	set_menu_enabled(false)
	item_menu.open()

func _on_item_menu_cancelled() -> void:
	set_menu_enabled(true)

func _on_item_chosen(index: int) -> void:
	if index < 0 or index >= InventoryManager.items.size():
		set_menu_enabled(true)
		return
	var item: ItemData = InventoryManager.items[index]["item"]
	var hp_before := CharacterStats.current_hp
	var mp_before := CharacterStats.current_mp
	InventoryManager.use_item(index)
	var parts: Array[String] = []
	if CharacterStats.current_hp > hp_before:
		parts.append("+%d vida" % (CharacterStats.current_hp - hp_before))
	if CharacterStats.current_mp > mp_before:
		parts.append("+%d maná" % (CharacterStats.current_mp - mp_before))
	_log("Usaste %s%s" % [item.name, (" (%s)" % ", ".join(parts)) if not parts.is_empty() else ""])
	_play_player("cast")
	_flash_sprite(player_sprite, Color.GREEN)
	update_hud(true)
	await get_tree().create_timer(0.8).timeout
	_enemy_turn()

func _on_flee_pressed() -> void:
	if current_enemy and current_enemy.is_boss:
		_log("¡No podés huir de un jefe!")
		return
	set_menu_enabled(false)
	_log("Huiste del combate")
	await get_tree().create_timer(0.5).timeout
	GameFlow.return_from_battle()

func _enemy_turn() -> void:
	_tick_enemy_effects()
	if enemy_current_hp <= 0:
		await _victory()
		return

	if enemy_stunned_turns > 0:
		enemy_stunned_turns -= 1
		_log("%s está aturdido y pierde el turno" % _enemy_name())
		await get_tree().create_timer(0.6).timeout
	else:
		var attacks := 2 if _enemy_trait() == "double_attack" else 1
		for i in attacks:
			_enemy_attack_once()
			if CharacterStats.current_hp <= 0:
				break
			if attacks > 1:
				await get_tree().create_timer(0.35).timeout
		await get_tree().create_timer(0.6).timeout

	_check_hero_awakening()
	if CharacterStats.current_hp <= 0:
		_log("Caíste en combate...")
		await get_tree().create_timer(1.2).timeout
		GameFlow.after_defeat()
		return

	_tick_player_effects()
	if CharacterStats.current_hp <= 0:
		GameFlow.after_defeat()
		return
	set_menu_enabled(true)

func _enemy_attack_once() -> void:
	var crit := current_enemy.crit_chance if current_enemy else 3.0
	var player_defense := CharacterStats.get_defense() + _get_buff_total("def")
	var result := _process_attack(_get_enemy_attack(), _player_evasion(), player_defense, crit)
	if result.dodged:
		_flash_sprite(player_sprite, Color(1, 1, 1, 0.3))
		_log("Esquivaste el ataque")
		return
	CharacterStats.take_damage(result.damage)
	_play_player("hurt")
	_flash_sprite(player_sprite, Color.YELLOW if result.crit else Color.RED)
	_log("%s te hace %d de daño%s" % [_enemy_name(), result.damage, " (crítico)" if result.crit else ""])
	match _enemy_trait():
		"poison_attack":
			player_poison = {"damage": maxi(1, int(_get_enemy_attack() * current_enemy.trait_value / 100.0)), "turns": ENEMY_POISON_TURNS}
		"tp_steal":
			var stolen := mini(CharacterStats.current_tp, current_enemy.trait_value)
			if stolen > 0:
				CharacterStats.consume_tp(stolen)
				_log("%s te roba %d PT" % [_enemy_name(), stolen])
	update_hud(true)

# El Héroe despierta frente al jefe final si llegaste sin cambiar nunca de clase
func _check_hero_awakening() -> void:
	if hero_awakened or current_enemy == null or not current_enemy.is_final_boss:
		return
	if CharacterStats.current_hp > CharacterStats.get_max_hp() * HERO_AWAKEN_HP_RATIO:
		return
	if not CharacterStats.awaken_hero():
		return
	hero_awakened = true
	health_bar.max_value = CharacterStats.get_max_hp()
	mana_bar.max_value = CharacterStats.get_max_mp()
	_log("Tu linaje roto despierta... ¡Ahora sos el Héroe!")
	_flash_sprite(player_sprite, Color.GOLD)
	update_hud(true)
	get_tree().call_group("player", "save_to_server")

func _enemy_name() -> String:
	return current_enemy.name if current_enemy else "El enemigo"

func _log(text: String) -> void:
	if battle_log:
		battle_log.text = text
		battle_log.modulate.a = 1.0
	print("[COMBATE] ", text)

func _flash_sprite(sprite: CanvasItem, color: Color) -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", color, 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
