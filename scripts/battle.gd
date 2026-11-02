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
@onready var enemy_status_label: Label = get_node_or_null("UILayer/EnemyStatusLabel")
@onready var player_status_label: Label = get_node_or_null("UILayer/PlayerStatusLabel")
@onready var fx = $FX
@onready var player_marker: Node2D = $PlayerMarker
@onready var enemy_marker: Node2D = $EnemyMarker
@onready var background: Sprite2D = $BattleBackground
@onready var btn_ulti: Button = $UILayer/ActionRing/BtnUlti
@onready var hero_aura: AnimatedSprite2D = $PlayerMarker/HeroAura
@onready var moco_sprite: AnimatedSprite2D = $MocoSprite
@onready var excalibur: Sprite2D = $Excalibur
@onready var cinema_overlay: ColorRect = $CinemaOverlay
@onready var flash_overlay: ColorRect = $UILayer/FlashOverlay

# Valores de respaldo si el catálogo de habilidades no llegó del servidor
const FALLBACK_BASIC_TP: int = 10

# Anillo de acciones: óvalo alrededor del personaje, 5 botones cada 72°
const RING_RADIUS := Vector2(210, 130)
const RING_BUTTON_SIZE := Vector2(150, 60)

# El Héroe despierta cuando la vida baja de este porcentaje frente al jefe final
# Veneno que aplican los enemigos con poison_attack
const ENEMY_POISON_TURNS: int = 3
const DEFENSE_SCALE: float = 60.0
# Sprite de combate según con qué escala tu arma principal
const WEAPON_FRAMES: Dictionary = {
	"fuerza": "res://assets/art/battle/player_battle_sword_frames.tres",
	"magia": "res://assets/art/battle/player_battle_staff_frames.tres",
	"agilidad": "res://assets/art/battle/player_battle_dagger_frames.tres",
}
# Fondo de combate según la zona
const ZONE_BACKGROUNDS: Dictionary = {
	"pantano_lodazal": "res://assets/art/battle/bg_swamp.png",
	"minas_hierroviejo": "res://assets/art/battle/bg_mine.png",
	"archivo_astro": "res://assets/art/battle/bg_archivo.png",
	"barrios_niebla": "res://assets/art/battle/bg_barrios.png",
	"ciudadela_altalinaje": "res://assets/art/battle/bg_ciudadela.png",
}
# Efecto visual de cada estado
const STATUS_FX: Dictionary = {
	"veneno": "poison", "quemadura": "burst_fire", "sangrado": "hit_enemy", "vampirico": "curse",
	"debilitado": "debuff", "quebrado": "debuff", "ralentizado": "debuff", "marcado": "debuff", "cegado": "debuff",
	"aturdir": "stun", "escudo": "shield", "regeneracion": "heal", "flujo_mana": "mana",
	"curar": "heal", "restaurar_mp": "mana", "purificar": "heal",
	"envenenado": "poison", "maldito": "curse",
}

var current_enemy: EnemyData
var enemy_current_hp: int

# --- Efectos activos durante esta batalla ---
# Cada uno: {"type", "amount", "turns", "source"}. Ver CharacterStats.EFFECTS.
var enemy_effects: Array[Dictionary] = []   # estados sobre el enemigo (veneno, debilitado...)
var player_effects: Array[Dictionary] = []  # mejoras tuyas (fuerza, escudo...) y males (veneno del enemigo)
# Último golpe con botín (si mata, da más oro)
var pending_loot_bonus: int = 0
var hero_awakened: bool = false
# Ultis: multiplicador que se aplica mientras se resuelve la ulti (1 = normal)
var ulti_mult: float = 1.0
# Varek contra el Héroe: solo Excalibur con 200 PT puede terminarlo
var varek_heroic: bool = false
var excalibur_kill: bool = false

func _ready() -> void:
	_setup_visuals()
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
	btn_ulti.pressed.connect(_on_ulti_pressed)

	_layout_ring.call_deferred()
	# Si llegás a Varek siendo Marginado, empieza la cinemática del Héroe
	if current_enemy and current_enemy.is_final_boss and CharacterStats.can_awaken_hero():
		_hero_intro.call_deferred()
	elif CharacterStats.current_class_id == "heroe" and current_enemy and current_enemy.is_final_boss:
		varek_heroic = true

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

func _setup_visuals() -> void:
	var e: EnemyData = EncounterManager.current_enemy
	AudioManager.play_music("final_boss" if e and e.is_final_boss else ("boss" if e and e.is_boss else "battle"), 0.3)
	var weapon: ItemData = CharacterStats.get_equipped_item("main_hand")
	var scaling := "fuerza"
	if weapon and weapon.scaling_stat != "":
		scaling = weapon.scaling_stat.to_lower()
		if scaling.begins_with("agi") or scaling.begins_with("des"):
			scaling = "agilidad"
		elif scaling.begins_with("mag") or scaling.begins_with("int") or scaling.begins_with("men"):
			scaling = "magia"
	player_sprite.sprite_frames = load(WEAPON_FRAMES.get(scaling, WEAPON_FRAMES["fuerza"]))
	if CharacterStats.current_class_id == "heroe":
		_become_hero_visuals()
	var zone := EncounterManager.current_zone_id
	if current_enemy_zone() != "":
		zone = current_enemy_zone()
	if ZONE_BACKGROUNDS.has(zone):
		background.texture = load(ZONE_BACKGROUNDS[zone])

func current_enemy_zone() -> String:
	var e: EnemyData = EncounterManager.current_enemy
	return e.zone_id if e and "zone_id" in e else ""

# Centro de cada luchador en el mundo (para ubicar efectos)
func _enemy_center() -> Vector2:
	return enemy_sprite.to_global(enemy_sprite.offset)

func _player_center() -> Vector2:
	return player_sprite.to_global(player_sprite.offset)

func _enemy_top() -> Vector2:
	var h := float(current_enemy.sprite.get_height()) if current_enemy and current_enemy.sprite else 24.0
	return enemy_marker.to_global(Vector2(0, -h * 0.6))

# Sonido de cada efecto visual
const FX_SOUNDS: Dictionary = {
	"poison": "poison", "curse": "curse", "debuff": "debuff", "buff": "buff", "stun": "stun",
	"shield": "shield", "heal": "heal", "mana": "mana", "burst_fire": "fire_hit", "hit_enemy": "hit",
}

func _status_fx(type: String, on_enemy: bool) -> void:
	var anim := ""
	if STATUS_FX.has(type):
		anim = STATUS_FX[type]
	elif CharacterStats.EFFECTS.has(type) and CharacterStats.EFFECTS[type]["target"] == "self":
		anim = "buff"
	if anim == "":
		return
	fx.play(anim, _enemy_center() if on_enemy else _player_center())
	if FX_SOUNDS.has(anim):
		AudioManager.play_sfx(FX_SOUNDS[anim], -2.0)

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
		[btn_techniques, -140.0],
		[btn_magic, -84.0],
		[btn_ulti, -28.0],
		[btn_attack, 28.0],
		[btn_flee, 84.0],
		[btn_item, 140.0],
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
	_refresh_ulti_button()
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
	_refresh_ulti_button()

# El botón Ulti se activa con 100 PT o más y muestra cuánto pega de más
func _refresh_ulti_button() -> void:
	if btn_ulti == null:
		return
	var ulti := CharacterStats.get_class_ulti()
	btn_ulti.visible = not ulti.is_empty()
	var ready := CharacterStats.current_tp >= CharacterStats.ULTI_MIN_TP
	btn_ulti.disabled = not ready
	btn_ulti.text = "Ulti x%.2f" % CharacterStats.get_ulti_multiplier() if ready else "Ulti (100 PT)"

# --- EFECTOS ACTIVOS ---
func _effect_total(list: Array[Dictionary], type: String) -> int:
	var total := 0
	for e in list:
		if e["type"] == type:
			total += int(e["amount"])
	return total

func _enemy_has(type: String) -> bool:
	return _effect_total(enemy_effects, type) > 0

func _add_effect(list: Array[Dictionary], type: String, amount: int, turns: int, source: String) -> void:
	# La misma habilidad no se apila: renueva su efecto. Habilidades distintas sí suman.
	for e in list:
		if e["type"] == type and e["source"] == source:
			e["amount"] = amount
			e["turns"] = maxi(int(e["turns"]), turns)
			_refresh_status_labels()
			return
	list.append({"type": type, "amount": amount, "turns": turns, "source": source})
	_refresh_status_labels()

func _cap(type: String, value: int) -> int:
	return mini(value, int(CharacterStats.CAP_PERCENT.get(type, 999)))

# Texto corto de estados: "Veneno 3 · Debilitado 2" (si dos habilidades dan lo mismo, se muestra una vez)
func _status_text(list: Array[Dictionary]) -> String:
	var order: Array[String] = []
	var turns := {}
	var shield := 0
	for e in list:
		var type: String = e["type"]
		if type == "escudo":
			shield += int(e["amount"])
			continue
		if not turns.has(type):
			order.append(type)
			turns[type] = 0
		turns[type] = maxi(int(turns[type]), int(e["turns"]))
	var parts: Array[String] = []
	if shield > 0:
		parts.append("Escudo %d" % shield)
	for type in order:
		var name: String = {"envenenado": "Envenenado", "maldito": "Maldito"}.get(type, str(CharacterStats.EFFECTS.get(type, {}).get("name", type)))
		parts.append("%s %d" % [name, int(turns[type])])
	return "  ·  ".join(parts)

func _refresh_status_labels() -> void:
	if enemy_status_label:
		enemy_status_label.text = _status_text(enemy_effects)
	if player_status_label:
		player_status_label.text = _status_text(player_effects)

# --- ESTADÍSTICAS EFECTIVAS ---
# Bonus del bestiario contra la familia del enemigo actual
func _family_multiplier() -> float:
	if current_enemy == null:
		return 1.0
	return 1.0 + CharacterStats.get_family_damage_bonus(current_enemy.family) / 100.0

func _player_crit() -> float:
	return CharacterStats.get_crit_chance() + _effect_total(player_effects, "critico")

func _player_evasion() -> float:
	# Cegado: el enemigo falla más
	return minf(80.0, CharacterStats.get_evasion() + _effect_total(player_effects, "evasion") + _cap("cegado", _effect_total(enemy_effects, "cegado")))

func _get_enemy_defense() -> int:
	var base := current_enemy.defense if current_enemy else 2
	return maxi(0, int(base * (1.0 - _cap("quebrado", _effect_total(enemy_effects, "quebrado")) / 100.0)))

func _get_enemy_attack() -> int:
	var base := current_enemy.attack if current_enemy else 10
	return maxi(1, int(base * (1.0 - _cap("debilitado", _effect_total(enemy_effects, "debilitado")) / 100.0)))

func _get_enemy_evasion() -> float:
	var base := current_enemy.evasion if current_enemy else 5.0
	return maxf(0.0, base - _effect_total(enemy_effects, "ralentizado"))

# Multiplicador del daño que hacés (fuerza/poder arcano según el tipo, furia, marcado, bestiario)
func _damage_multiplier(is_magic: bool) -> float:
	var pct := _effect_total(player_effects, "poder_arcano" if is_magic else "fuerza")
	pct += _effect_total(player_effects, "furia")
	pct += _effect_total(enemy_effects, "marcado")
	var cursed := mini(60, _effect_total(player_effects, "maldito"))
	return (1.0 + pct / 100.0) * (1.0 - cursed / 100.0) * _family_multiplier()

# Multiplicador del daño que recibís (guardia lo baja, furia lo sube)
func _taken_multiplier() -> float:
	var guard := _cap("guardia", _effect_total(player_effects, "guardia"))
	var rage := _effect_total(player_effects, "furia") / 2.0
	return maxf(0.1, (1.0 - guard / 100.0) * (1.0 + rage / 100.0))

func _enemy_trait() -> String:
	return current_enemy.trait_type if current_enemy else "none"

func _process_attack(raw_damage: int, target_evasion: float, target_defense: int, attacker_crit: float, sure_hit := false, sure_crit := false) -> Dictionary:
	if not sure_hit and randf_range(0.0, 100.0) <= target_evasion:
		return {"damage": 0, "dodged": true, "crit": false}

	var is_crit := sure_crit or randf_range(0.0, 100.0) <= attacker_crit
	var final_damage := float(raw_damage) * (1.5 if is_crit else 1.0)
	# La defensa reduce en porcentaje: 60 de defensa = la mitad del daño
	var net_damage: int = max(1, int(round(final_damage * DEFENSE_SCALE / (DEFENSE_SCALE + maxi(0, target_defense)))))

	return {"damage": net_damage, "dodged": false, "crit": is_crit}

func _on_attack_pressed() -> void:
	set_menu_enabled(false)
	var basic: Dictionary = CharacterStats.get_basic_skill()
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
	var is_ulti: bool = str(skill.get("skill_type", "")) == "ulti"
	if not is_ulti and not _pay_skill_cost(skill):
		set_menu_enabled(true)
		return

	set_menu_enabled(false)
	_log(str(skill.get("name", "")) + ("  ·  x%.2f" % ulti_mult if is_ulti else ""))
	var category := CharacterStats.get_skill_category(skill)
	var is_magic: bool = skill.get("skill_type", "") == "magia" or str(skill.get("scaling_stat", "")) == "magia" and is_ulti
	_play_player("attack" if category == "ofensiva" and not is_magic else "cast")
	if is_ulti:
		await _ulti_intro(skill)
	match category:
		"ofensiva":
			if is_ulti and str(skill.get("id", "")) == "ulti_excalibur":
				await _apply_damage_skill(skill)
			elif is_magic:
				AudioManager.play_sfx("fire_cast" if _magic_fx(skill, "orb") == "orb_fire" else "magic_cast")
				await get_tree().create_timer(0.15).timeout
				await fx.projectile(_magic_fx(skill, "orb"), _player_center() + Vector2(40, -10), _enemy_center())
			else:
				AudioManager.play_sfx("swing", 0.0, 0.08)
				await fx.lunge(player_marker, Vector2.RIGHT, 110.0)
			await _apply_damage_skill(skill)
		"estado":
			_apply_status_skill(skill)
		_:
			_apply_self_skill(skill)

	if not is_ulti:
		CharacterStats.register_skill_use(skill)
	ulti_mult = 1.0
	_refresh_status_labels()
	update_hud(true)
	_check_enemy_death()

# Las magias con quemadura se ven de fuego; el resto, arcanas
func _magic_fx(skill: Dictionary, kind: String) -> String:
	for e in CharacterStats.get_skill_effects(skill):
		if e["type"] == "quemadura":
			return kind + "_fire"
	return kind + "_magic"

# --- HABILIDADES OFENSIVAS ---
func _apply_damage_skill(skill: Dictionary) -> void:
	var hits := maxi(1, int(skill.get("hits", 1)))
	var is_magic: bool = skill.get("skill_type", "") == "magia"
	var effects := CharacterStats.get_skill_effects(skill)
	var mods := {}
	for e in effects:
		if CharacterStats.EFFECTS[e["type"]]["target"] == "hit":
			mods[e["type"]] = CharacterStats.get_effect_amount(skill, e)

	# Gasta todos los PT: más daño cuantos más tenías
	var tp_bonus := 0.0
	if mods.has("consumir_pt"):
		var spent := CharacterStats.current_tp
		CharacterStats.consume_tp(spent)
		tp_bonus = spent / 100.0 * mods["consumir_pt"] / 100.0
		if spent > 0:
			_log("%s consume %d PT" % [skill.get("name", ""), spent])

	pending_loot_bonus = int(mods.get("botin", 0))
	var landed := 0
	var total := 0
	var any_crit := false
	for i in hits:
		var raw := float(CharacterStats.get_skill_damage(skill))
		if mods.has("hibrido"):
			raw += CharacterStats.get_stat_value("magia") * 1.5 * mods["hibrido"] / 100.0
		raw *= _damage_multiplier(is_magic) * (1.0 + tp_bonus) * ulti_mult
		if mods.has("ejecucion") and current_enemy and enemy_current_hp < current_enemy.max_hp * CharacterStats.EXECUTE_HP_RATIO:
			raw *= 1.0 + mods["ejecucion"] / 100.0
		# Resistencia física de algunos enemigos
		if not is_magic and _enemy_trait() == "physical_resist":
			raw *= 1.0 - current_enemy.trait_value / 100.0
		# ... y otros resisten la magia: mejor golpes
		if is_magic and _enemy_trait() == "magic_resist":
			raw *= 1.0 - current_enemy.trait_value / 100.0
		var defense := _get_enemy_defense()
		if is_magic:
			defense = int(defense * 0.5) # la magia ignora la mitad de la defensa
		if mods.has("perforante"):
			defense = int(defense * (1.0 - mini(100, mods["perforante"]) / 100.0))
		var result := _process_attack(int(raw), _get_enemy_evasion(), defense, _player_crit(), mods.has("certero"), mods.has("critico_seguro"))
		if i > 0:
			await get_tree().create_timer(0.16).timeout
		if result.dodged:
			_flash_sprite(enemy_sprite, Color(1, 1, 1, 0.3))
			fx.number(_enemy_top(), "Esquiva", Color(0.8, 0.8, 0.9))
			AudioManager.play_sfx("dodge")
			continue
		if is_magic:
			AudioManager.play_sfx("fire_hit" if _magic_fx(skill, "burst") == "burst_fire" else "magic_hit", 0.0, 0.05)
		else:
			AudioManager.play_sfx("hit_crit" if result.crit else "hit", 0.0, 0.1)
		fx.play(_magic_fx(skill, "burst") if is_magic else "slash", _enemy_center())
		if not is_magic:
			fx.play("hit_enemy", _enemy_center() + Vector2(randf_range(-20, 20), randf_range(-20, 20)))
		fx.number(_enemy_top(), str(result.damage) + ("!" if result.crit else ""), Color(1, 0.85, 0.3) if result.crit else Color.WHITE, result.crit)
		if result.crit:
			fx.shake(10.0, 0.25)
		_knockback(enemy_sprite, 1.0)
		landed += 1
		total += result.damage
		any_crit = any_crit or result.crit
		enemy_current_hp = max(0, enemy_current_hp - result.damage)
		_flash_sprite(enemy_sprite, Color.YELLOW if result.crit else Color.RED)
		if mods.has("robo_vida"):
			CharacterStats.heal(int(result.damage * mods["robo_vida"] / 100.0))
			fx.play("heal", _player_center())
		if mods.has("robo_mana"):
			_restore_mp(int(result.damage * mods["robo_mana"] / 100.0))
		if enemy_current_hp <= 0:
			break

	# Excalibur con 200 PT contra Varek: no hay escudo que la detenga
	if excalibur_kill:
		landed = maxi(landed, 1)
		total += enemy_current_hp
		enemy_current_hp = 0
	_animate_bar(enemy_health_bar, enemy_current_hp)
	if landed == 0:
		pending_loot_bonus = 0
		_log("%s esquivó el ataque" % _enemy_name())
		return

	_log("%s: %d de daño%s%s" % [skill.get("name", "Ataque"), total, " (%d golpes)" % landed if hits > 1 else "", "  ¡crítico!" if any_crit else ""])
	# Los PT se generan solo si el ataque impacta
	CharacterStats.add_generated_tp(int(skill.get("tp_generated", 0)))
	if enemy_current_hp > 0:
		_apply_effects(skill, effects, false)

# --- HABILIDADES DE ESTADO (sin daño directo) ---
func _apply_status_skill(skill: Dictionary) -> void:
	CharacterStats.add_generated_tp(int(skill.get("tp_generated", 0)))
	_apply_effects(skill, CharacterStats.get_skill_effects(skill), true)

# --- POTENCIACIÓN Y RECUPERACIÓN (sobre vos) ---
func _apply_self_skill(skill: Dictionary) -> void:
	CharacterStats.add_generated_tp(int(skill.get("tp_generated", 0)))
	_apply_effects(skill, CharacterStats.get_skill_effects(skill), true)
	_flash_sprite(player_sprite, Color(0.6, 1.0, 0.6))

# Aplica los efectos con turnos e instantáneos de una habilidad (los de "hit" ya se usaron al pegar)
func _apply_effects(skill: Dictionary, effects: Array[Dictionary], announce: bool) -> void:
	var source := str(skill.get("id", ""))
	var notes: Array[String] = []
	for e in effects:
		var type: String = e["type"]
		var target: String = CharacterStats.EFFECTS[type]["target"]
		var amount := int(CharacterStats.get_effect_amount(skill, e) * ulti_mult)
		var turns := maxi(1, int(e.get("turns", 1)))
		match target:
			"enemy":
				if type == "aturdir":
					if randf_range(0.0, 100.0) < amount:
						_add_effect(enemy_effects, "aturdir", 1, turns, source)
						_status_fx("aturdir", true)
						notes.append("¡%s quedó aturdido!" % _enemy_name())
					else:
						notes.append("%s resiste el aturdimiento" % _enemy_name())
				else:
					_add_effect(enemy_effects, type, amount, turns, source)
					_status_fx(type, true)
					notes.append(CharacterStats.describe_effect(skill, e))
			"self":
				_add_effect(player_effects, type, amount, turns, source)
				_status_fx(type, false)
				notes.append(CharacterStats.describe_effect(skill, e))
			"instant":
				_status_fx(type, false)
				match type:
					"curar":
						var before := CharacterStats.current_hp
						CharacterStats.heal(int(CharacterStats.get_max_hp() * amount / 100.0))
						notes.append("Recuperaste %d de vida" % (CharacterStats.current_hp - before))
						fx.number(_player_center() + Vector2(0, -70), "+%d" % (CharacterStats.current_hp - before), Color(0.45, 0.95, 0.5))
					"restaurar_mp":
						notes.append("Recuperaste %d de maná" % _restore_mp(int(CharacterStats.get_max_mp() * amount / 100.0)))
					"purificar":
						player_effects = player_effects.filter(func(x): return not x["type"] in ["envenenado", "maldito"])
						notes.append("Te limpiaste de males")
	_refresh_status_labels()
	if not notes.is_empty() and (announce or notes.size() > 0):
		await get_tree().create_timer(0.5).timeout
		_log("  ·  ".join(notes))

func _restore_mp(amount: int) -> int:
	var before := CharacterStats.current_mp
	CharacterStats.current_mp = mini(CharacterStats.get_max_mp(), CharacterStats.current_mp + maxi(0, amount))
	CharacterStats.stats_changed.emit()
	return CharacterStats.current_mp - before

# Ataque básico de respaldo si no hay catálogo cargado (ej. al probar la escena suelta)
func _fallback_basic_attack() -> void:
	var raw := int(CharacterStats.get_attack() * _damage_multiplier(false))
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

# Al comienzo de tu turno: regeneración, flujo de maná, veneno del enemigo y duración de tus mejoras
func _tick_player_effects() -> void:
	var regen := _effect_total(player_effects, "regeneracion")
	if regen > 0:
		CharacterStats.heal(maxi(1, int(CharacterStats.get_max_hp() * regen / 100.0)))
	var flow := _effect_total(player_effects, "flujo_mana")
	if flow > 0:
		_restore_mp(maxi(1, int(CharacterStats.get_max_mp() * flow / 100.0)))
	var poison := _effect_total(player_effects, "envenenado")
	if poison > 0:
		CharacterStats.take_damage(poison)
		_log("El veneno te quita %d de vida" % poison)
		fx.play("poison", _player_center())
		fx.number(_player_center() + Vector2(0, -70), str(poison), Color(0.6, 1, 0.4))
		_flash_sprite(player_sprite, Color(0.6, 1, 0.4))
	for e in player_effects:
		e["turns"] = int(e["turns"]) - 1
	player_effects = player_effects.filter(func(e): return int(e["turns"]) > 0 and (e["type"] != "escudo" or int(e["amount"]) > 0))
	_refresh_status_labels()
	update_hud(true)

# Al comienzo del turno enemigo: daño de veneno, quemadura, sangrado y maldición vampírica
func _tick_enemy_dots() -> void:
	var dot_names := {"veneno": "veneno", "quemadura": "quemadura", "sangrado": "sangrado", "vampirico": "la maldición"}
	for type in dot_names:
		var amount := _effect_total(enemy_effects, type)
		if amount <= 0 or enemy_current_hp <= 0:
			continue
		var dmg := amount
		if type == "sangrado":
			dmg = maxi(1, int(current_enemy.max_hp * _cap("sangrado", amount) / 100.0)) if current_enemy else amount
		enemy_current_hp = max(0, enemy_current_hp - dmg)
		if type == "vampirico":
			CharacterStats.heal(dmg)
			update_hud(true)
		_log("%s sufre %d por %s" % [_enemy_name(), dmg, dot_names[type]])
		_status_fx(type, true)
		fx.number(_enemy_top(), str(dmg), Color(0.6, 1, 0.4) if type == "veneno" else Color(1, 0.6, 0.3))
		_flash_sprite(enemy_sprite, Color(0.6, 1, 0.4) if type == "veneno" else Color(1, 0.6, 0.3))

	# La quemadura no lo deja regenerarse
	if _enemy_trait() == "regen" and enemy_current_hp > 0:
		if _enemy_has("quemadura"):
			_log("%s no puede regenerarse: se está quemando" % _enemy_name())
		else:
			var amount := maxi(1, int(current_enemy.max_hp * current_enemy.trait_value / 100.0))
			enemy_current_hp = mini(current_enemy.max_hp, enemy_current_hp + amount)
			_log("%s se regenera %d" % [_enemy_name(), amount])
	_animate_bar(enemy_health_bar, enemy_current_hp)

# Al final del turno enemigo: los estados duran un turno menos
func _tick_enemy_durations() -> void:
	for e in enemy_effects:
		e["turns"] = int(e["turns"]) - 1
	enemy_effects = enemy_effects.filter(func(e): return int(e["turns"]) > 0)
	_refresh_status_labels()

func _on_skill_leveled_up(skill_id: String, new_level: int) -> void:
	var skill: Dictionary = DataManager.get_skill(skill_id)
	print("¡%s subió a nivel %d!" % [skill.get("name", skill_id), new_level])

func _on_branch_leveled_up(branch: String, new_level: int) -> void:
	print("¡La rama %s subió a nivel %d!" % [branch, new_level])

# --- FLUJO DEL COMBATE ---
## ¿Cayó el enemigo? Contra el Héroe, Varek aguanta con 1 de vida hasta Excalibur con 200 PT.
func _is_enemy_down() -> bool:
	if varek_heroic and not excalibur_kill and enemy_current_hp <= 0:
		enemy_current_hp = 1
		_animate_bar(enemy_health_bar, enemy_current_hp)
		_log("El escudo del Cáliz protege a Varek. Solo Excalibur con 200 PT puede terminarlo.")
	return enemy_current_hp <= 0

func _check_enemy_death() -> void:
	if _is_enemy_down():
		await _victory()
	else:
		await get_tree().create_timer(0.8).timeout
		_enemy_turn()

func _victory() -> void:
	set_menu_enabled(false)
	await get_tree().create_timer(0.4).timeout
	AudioManager.play_sfx("enemy_die")
	var fade := create_tween()
	fade.tween_property(enemy_sprite, "modulate", Color(1, 1, 1, 0), 0.5)
	fade.parallel().tween_property(enemy_sprite, "scale", Vector2(1.2, 0.6), 0.5)
	await fade.finished
	enemy_sprite.visible = false
	AudioManager.play_music("victory", 0.2)
	if enemy_health_bar:
		enemy_health_bar.visible = false

	if current_enemy:
		var xp := CharacterStats.get_xp_for_enemy(current_enemy.xp_reward, current_enemy.level)
		var level_before := CharacterStats.level
		CharacterStats.add_xp(xp)
		_log("¡Ganaste! +%d XP%s" % [xp, "  ·  ¡Subiste a nivel %d!" % CharacterStats.level if CharacterStats.level > level_before else ""])
		if CharacterStats.level > level_before:
			await get_tree().create_timer(0.6).timeout
			AudioManager.play_sfx("level_up")
		if current_enemy.gold_reward > 0:
			var gold := int(current_enemy.gold_reward * randf_range(0.8, 1.2)) if not current_enemy.is_boss else current_enemy.gold_reward
			if pending_loot_bonus > 0:
				gold = int(gold * (1.0 + pending_loot_bonus / 100.0))
			CharacterStats.add_gold(gold)
			await get_tree().create_timer(0.9).timeout
			_log("Encontraste %d de oro" % gold)
			AudioManager.play_sfx("coin")
		await _roll_drops()
		if current_enemy.is_boss:
			CharacterStats.mark_defeated(current_enemy.id)
			GameFlow.queue_boss_comment(current_enemy.id)
		if CharacterStats.record_kill(current_enemy.id):
			await get_tree().create_timer(1.2).timeout
			var fam := CharacterStats.get_family_label(current_enemy.family).to_lower()
			_log("¡Dominaste a %s! Ahora hacés +%d%% de daño a %s" % [current_enemy.name, CharacterStats.get_family_damage_bonus(current_enemy.family), fam])
			AudioManager.play_sfx("buff")
		if current_enemy.drops_fragment and CharacterStats.add_fragment(current_enemy.id):
			await get_tree().create_timer(1.2).timeout
			_log("¡Obtuviste un Fragmento del Cáliz! (%d)" % CharacterStats.fragments.size())
			AudioManager.play_sfx("fragment")
	await get_tree().create_timer(1.6).timeout
	if current_enemy and current_enemy.is_final_boss:
		GameFlow.final_victory()
		return
	if current_enemy and current_enemy.is_boss:
		GameFlow.save_game(EncounterManager.last_player_position)
	GameFlow.return_from_battle()

# Botín: cada ítem se tira por separado
func _roll_drops() -> void:
	var found: Array[String] = []
	for d in current_enemy.drops:
		if not d is Dictionary:
			continue
		if randf_range(0.0, 100.0) >= float(d.get("chance", 0)):
			continue
		var qty := randi_range(int(d.get("min_qty", 1)), maxi(int(d.get("min_qty", 1)), int(d.get("max_qty", 1))))
		var item := InventoryManager.make_item(str(d.get("item_id", "")))
		if item and InventoryManager.add_item(item, qty):
			found.append("%s x%d" % [item.name, qty] if qty > 1 else item.name)
		elif item:
			found.append("%s (no entra en la mochila)" % item.name)
	if not found.is_empty():
		await get_tree().create_timer(1.0).timeout
		_log("Botín: " + ", ".join(found))
		AudioManager.play_sfx("item_get")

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
	AudioManager.play_sfx("potion")
	_play_player("cast")
	_flash_sprite(player_sprite, Color.GREEN)
	if CharacterStats.current_hp > hp_before:
		fx.play("heal", _player_center())
		fx.number(_player_center() + Vector2(0, -70), "+%d" % (CharacterStats.current_hp - hp_before), Color(0.45, 0.95, 0.5))
	if CharacterStats.current_mp > mp_before:
		fx.play("mana", _player_center())
	update_hud(true)
	await get_tree().create_timer(0.8).timeout
	_enemy_turn()

func _on_flee_pressed() -> void:
	if current_enemy and current_enemy.is_boss:
		_log("¡No podés huir de un jefe!")
		AudioManager.play_sfx("ui_error")
		return
	set_menu_enabled(false)
	_log("Huiste del combate")
	AudioManager.play_sfx("flee")
	await get_tree().create_timer(0.5).timeout
	GameFlow.return_from_battle()

func _enemy_turn() -> void:
	_tick_enemy_dots()
	if _is_enemy_down():
		await _victory()
		return

	if _enemy_has("aturdir"):
		_log("%s está aturdido y pierde el turno" % _enemy_name())
		await get_tree().create_timer(0.6).timeout
	else:
		var attacks := 2 if _enemy_trait() == "double_attack" else 1
		for i in attacks:
			await _enemy_attack_once()
			if CharacterStats.current_hp <= 0 or enemy_current_hp <= 0:
				break
			if attacks > 1:
				await get_tree().create_timer(0.35).timeout
		await get_tree().create_timer(0.6).timeout
	_tick_enemy_durations()

	# Espinas o contraataque lo pueden haber matado
	if _is_enemy_down():
		await _victory()
		return

	if CharacterStats.current_hp <= 0:
		_log("Caíste en combate...")
		AudioManager.play_music("defeat", 0.5)
		await get_tree().create_timer(3.5).timeout
		GameFlow.after_defeat()
		return

	_tick_player_effects()
	if CharacterStats.current_hp <= 0:
		GameFlow.after_defeat()
		return
	set_menu_enabled(true)

func _enemy_attack_once() -> void:
	AudioManager.play_sfx("swing", -3.0, 0.1)
	await fx.lunge(enemy_marker, Vector2.LEFT, 110.0)
	var crit := current_enemy.crit_chance if current_enemy else 3.0
	var raw := int(_get_enemy_attack() * _taken_multiplier())
	var result := _process_attack(raw, _player_evasion(), CharacterStats.get_defense(), crit)
	if result.dodged:
		_flash_sprite(player_sprite, Color(1, 1, 1, 0.3))
		fx.number(_player_center() + Vector2(0, -70), "Esquiva", Color(0.8, 0.8, 0.9))
		AudioManager.play_sfx("dodge")
		var counter := _effect_total(player_effects, "contraataque")
		if counter > 0 and enemy_current_hp > 0:
			var dmg := maxi(1, int(CharacterStats.get_attack() * _damage_multiplier(false) * counter / 100.0))
			enemy_current_hp = max(0, enemy_current_hp - dmg)
			_animate_bar(enemy_health_bar, enemy_current_hp)
			_flash_sprite(enemy_sprite, Color.RED)
			fx.play("slash", _enemy_center())
			AudioManager.play_sfx("hit")
			fx.number(_enemy_top(), str(dmg), Color.WHITE)
			_log("Esquivaste y contraatacás: %d de daño" % dmg)
		else:
			_log("Esquivaste el ataque")
		return
	var damage: int = result.damage
	# El escudo absorbe primero
	for e in player_effects:
		if e["type"] == "escudo" and int(e["amount"]) > 0 and damage > 0:
			var absorbed := mini(int(e["amount"]), damage)
			e["amount"] = int(e["amount"]) - absorbed
			damage -= absorbed
			_log("El escudo absorbe %d" % absorbed)
			fx.play("shield", _player_center())
	player_effects = player_effects.filter(func(e): return e["type"] != "escudo" or int(e["amount"]) > 0)
	if damage > 0:
		CharacterStats.take_damage(damage)
		_play_player("hurt")
		_flash_sprite(player_sprite, Color.YELLOW if result.crit else Color.RED)
		fx.play("hit", _player_center())
		AudioManager.play_sfx("hit_crit" if result.crit else "hurt", 0.0, 0.08)
		fx.number(_player_center() + Vector2(0, -70), str(damage) + ("!" if result.crit else ""), Color(1, 0.45, 0.4), result.crit)
		fx.shake(12.0 if result.crit else 5.0, 0.25 if result.crit else 0.15)
		_knockback(player_sprite, -1.0)
		_log("%s te hace %d de daño%s" % [_enemy_name(), damage, " (crítico)" if result.crit else ""])
	# Espinas: le devolvés parte del golpe
	var thorns := _effect_total(player_effects, "espinas")
	if thorns > 0 and result.damage > 0:
		var back := maxi(1, int(result.damage * thorns / 100.0))
		enemy_current_hp = max(0, enemy_current_hp - back)
		fx.number(_enemy_top(), str(back), Color.WHITE)
		_animate_bar(enemy_health_bar, enemy_current_hp)
		await get_tree().create_timer(0.3).timeout
		_log("Le devolvés %d de daño" % back)
	match _enemy_trait():
		"poison_attack":
			if damage > 0:
				_add_effect(player_effects, "envenenado", maxi(1, int(_get_enemy_attack() * current_enemy.trait_value / 100.0)), ENEMY_POISON_TURNS, "enemigo")
				_status_fx("envenenado", false)
		"curse":
			if damage > 0:
				_add_effect(player_effects, "maldito", current_enemy.trait_value, 2, "enemigo")
				_status_fx("maldito", false)
				_log("%s te maldice: hacés menos daño" % _enemy_name())
		"tp_steal":
			var stolen := mini(CharacterStats.current_tp, current_enemy.trait_value)
			if stolen > 0:
				CharacterStats.consume_tp(stolen)
				_log("%s te roba %d PT" % [_enemy_name(), stolen])
	_refresh_status_labels()
	update_hud(true)

# ======================================================================
# ULTIS
# ======================================================================
func _on_ulti_pressed() -> void:
	var ulti := CharacterStats.get_class_ulti()
	if ulti.is_empty() or CharacterStats.current_tp < CharacterStats.ULTI_MIN_TP:
		AudioManager.play_sfx("ui_error")
		return
	var tp := CharacterStats.current_tp
	ulti_mult = CharacterStats.get_ulti_multiplier(tp)
	# Excalibur con la barra llena contra Varek: el golpe que termina todo
	excalibur_kill = varek_heroic and str(ulti.get("id", "")) == "ulti_excalibur" and tp >= CharacterStats.MAX_TP
	CharacterStats.consume_tp(tp)
	update_hud(true)
	_use_skill(ulti)

# Presentación de la ulti: Excalibur tiene su cinemática; las demás, un destello y temblor
func _ulti_intro(skill: Dictionary) -> void:
	if str(skill.get("id", "")) == "ulti_excalibur":
		await _excalibur_cinematic(excalibur_kill or ulti_mult >= 1.5)
		return
	AudioManager.play_sfx("ulti")
	await _fade(cinema_overlay, 0.45, 0.2)
	fx.play("buff", _player_center())
	_flash_sprite(player_sprite, Color.GOLD)
	await get_tree().create_timer(0.35).timeout
	await _flash()
	fx.shake(14.0, 0.35)
	await _fade(cinema_overlay, 0.0, 0.25)

func _fade(rect: ColorRect, alpha: float, time: float) -> void:
	var t := create_tween()
	t.tween_property(rect, "color:a", alpha, time)
	await t.finished

func _flash(time: float = 0.12) -> void:
	await _fade(flash_overlay, 0.9, time * 0.4)
	await _fade(flash_overlay, 0.0, time)

## Excalibur: el héroe alza la espada, se vuelve de luz y crece hasta el cielo.
## La versión completa (200 PT) es la cinemática del final; si no, una más corta.
func _excalibur_cinematic(full: bool) -> void:
	var grow := 4.2 if full else 2.4
	AudioManager.play_sfx("excalibur_charge")
	await _fade(cinema_overlay, 0.6 if full else 0.35, 0.4)
	_play_player("cast")
	if full:
		_log("El héroe alza la espada al cielo...")
	excalibur.visible = true
	excalibur.rotation = 0.0
	excalibur.scale = Vector2(0.6, 0.6)
	excalibur.modulate = Color(1, 1, 1, 0)
	excalibur.position = player_marker.position + Vector2(14, -70)
	var t := create_tween()
	t.tween_property(excalibur, "modulate", Color(1.15, 1.1, 1.0, 1), 0.4)
	t.parallel().tween_property(excalibur, "scale", Vector2(1, 1), 0.4)
	await t.finished
	if full:
		_log("¡EXCALIBUR!")
		for i in 4:
			fx.play("buff", _player_center() + Vector2(randf_range(-40, 40), randf_range(-80, 0)))
			await get_tree().create_timer(0.12).timeout
	# crece hasta el cielo
	t = create_tween().set_parallel(true)
	t.tween_property(excalibur, "scale", Vector2(grow, grow), 1.4 if full else 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(excalibur, "modulate", Color(1.35, 1.3, 1.1, 1), 1.4 if full else 0.6)
	var shake_time := 1.4 if full else 0.6
	fx.shake(6.0, shake_time)
	await t.finished
	if full:
		await get_tree().create_timer(0.4).timeout
	# cae sobre el enemigo
	AudioManager.play_sfx("excalibur_slash")
	t = create_tween()
	t.tween_property(excalibur, "rotation", deg_to_rad(80), 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished
	await _flash(0.35 if full else 0.15)
	fx.shake(30.0 if full else 16.0, 0.6 if full else 0.3)
	for i in (6 if full else 2):
		fx.play("slash", _enemy_center() + Vector2(randf_range(-30, 30), randf_range(-40, 20)))
	t = create_tween()
	t.tween_property(excalibur, "modulate:a", 0.0, 0.4)
	await t.finished
	excalibur.visible = false
	await _fade(cinema_overlay, 0.0, 0.4)

# ======================================================================
# EL HÉROE: cinemática al empezar la pelea con Varek siendo Marginado
# ======================================================================
const HERO_INTRO_VAREK: Array = [
	["Duque Varek", "Un Marginado. Sin línea, sin apellido, sin nada. ¿Esto es lo que me manda el destino?"],
	["Duque Varek", "Te voy a enseñar lo que es el poder de verdad. Uno solo de mis golpes."],
]
const HERO_INTRO_MOCO: Array = [
	["Moco", "Ey... ey. No te duermas ahora. Mirame."],
	["Moco", "En todo el viaje pudiste elegir. El Yunque, el Astro, la Niebla. Cualquiera te hubiera hecho más fuerte."],
	["Moco", "Y nunca elegiste. Seguiste siendo vos. Nunca usaste el poder de las ramas para ser otro."],
	["Moco", "Un linaje roto, igual que el Cáliz. Igual que yo, que nunca fui lo bastante gelatina para mi reino."],
	["Moco", "¿Sabés qué aprendí con vos? Lo roto también puede unir. Demostraste que sos digno."],
	["Moco", "Así que te presto lo único que tengo. Yo mismo. No me lo devuelvas, eh. Bueno, sí. Pero después."],
]
const HERO_INTRO_AFTER: Array = [
	["Duque Varek", "¿Qué... qué es esa luz? ¿Un slime? ¿Ese es tu poder?"],
	["Moco", "(desde adentro) No soy el poder, Duque. Soy la confianza. El poder siempre fue suyo."],
	["Moco", "(desde adentro) Llená la barra de PT hasta 200 y mostrale Excalibur."],
]

func _hero_intro() -> void:
	set_menu_enabled(false)
	await get_tree().create_timer(0.6).timeout
	await Dialog.say_lines(HERO_INTRO_VAREK)
	# un solo golpe
	AudioManager.play_sfx("swing")
	await fx.lunge(enemy_marker, Vector2.LEFT, 160.0)
	AudioManager.play_sfx("hit_crit")
	fx.play("hit", _player_center())
	fx.shake(28.0, 0.6)
	await _flash(0.2)
	CharacterStats.current_hp = 0
	CharacterStats.stats_changed.emit()
	update_hud(true)
	fx.number(_player_center() + Vector2(0, -70), "9999", Color(1, 0.3, 0.3), true)
	_log("Varek te derriba de un solo golpe...")
	_play_player("hurt")
	var fall := create_tween()
	fall.tween_property(player_sprite, "rotation", deg_to_rad(-80), 0.35)
	fall.parallel().tween_property(player_sprite, "modulate", Color(0.5, 0.5, 0.55), 0.35)
	AudioManager.stop_music(1.5)
	await _fade(cinema_overlay, 0.75, 1.2)
	# Moco aparece al lado
	moco_sprite.visible = true
	moco_sprite.play("idle")
	moco_sprite.position = player_marker.position + Vector2(-40, -170)  # flota arriba, que se vea sobre el diálogo
	moco_sprite.modulate = Color(1, 1, 1, 0)
	var t := create_tween()
	t.tween_property(moco_sprite, "modulate:a", 1.0, 0.6)
	var bob := create_tween().set_loops()
	bob.tween_property(moco_sprite, "position:y", moco_sprite.position.y - 8, 0.7).set_trans(Tween.TRANS_SINE)
	bob.tween_property(moco_sprite, "position:y", moco_sprite.position.y, 0.7).set_trans(Tween.TRANS_SINE)
	await t.finished
	await Dialog.say_lines(HERO_INTRO_MOCO)
	bob.kill()
	# Moco se vuelve luz y entra en vos
	AudioManager.play_sfx("awakening")
	t = create_tween()
	t.tween_property(moco_sprite, "modulate", Color(2.5, 2.4, 1.6, 1), 0.8)
	t.parallel().tween_property(moco_sprite, "scale", Vector2(5, 5), 0.8)
	await t.finished
	t = create_tween()
	t.tween_property(moco_sprite, "position", player_marker.position + Vector2(0, -40), 0.6).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(moco_sprite, "scale", Vector2(1, 1), 0.6)
	await t.finished
	moco_sprite.visible = false
	await _fade(flash_overlay, 1.0, 0.25)
	CharacterStats.awaken_hero()
	hero_awakened = true
	varek_heroic = true
	_become_hero_visuals()
	player_sprite.rotation = 0.0
	player_sprite.modulate = Color.WHITE
	health_bar.max_value = CharacterStats.get_max_hp()
	mana_bar.max_value = CharacterStats.get_max_mp()
	CharacterStats.current_hp = CharacterStats.get_max_hp()
	CharacterStats.current_mp = CharacterStats.get_max_mp()
	CharacterStats.stats_changed.emit()
	update_hud(true)
	AudioManager.play_music("heroe", 0.5)
	await _fade(flash_overlay, 0.0, 1.2)
	await _fade(cinema_overlay, 0.0, 0.6)
	fx.play("buff", _player_center())
	fx.shake(10.0, 0.4)
	_log("¡Tu linaje roto despierta! Ahora sos el Héroe.")
	await get_tree().create_timer(1.2).timeout
	await Dialog.say_lines(HERO_INTRO_AFTER)
	_log("Varek solo caerá ante Excalibur con 200 PT. Tus habilidades de Héroe llenan la barra rápido.")
	get_tree().call_group("player", "save_to_server")
	set_menu_enabled(true)

# Armadura blanca brillante y aura de luz
func _become_hero_visuals() -> void:
	player_sprite.sprite_frames = load("res://assets/art/battle/player_battle_heroe_frames.tres")
	player_sprite.play("idle")
	hero_aura.visible = true
	hero_aura.play("idle")
	var pulse := create_tween().set_loops()
	pulse.tween_property(hero_aura, "modulate:a", 0.7, 0.8).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(hero_aura, "modulate:a", 1.0, 0.8).set_trans(Tween.TRANS_SINE)

func _enemy_name() -> String:
	return current_enemy.name if current_enemy else "El enemigo"

func _log(text: String) -> void:
	if battle_log:
		battle_log.text = text
		battle_log.modulate.a = 1.0
	print("[COMBATE] ", text)

# Retroceso corto al recibir un golpe
func _knockback(sprite: Node2D, dir: float) -> void:
	var t := create_tween()
	t.tween_property(sprite, "position:x", 3.0 * dir, 0.05)
	t.tween_property(sprite, "position:x", 0.0, 0.12)

func _flash_sprite(sprite: CanvasItem, color: Color) -> void:
	var tween = create_tween()
	tween.tween_property(sprite, "modulate", color, 0.1)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
