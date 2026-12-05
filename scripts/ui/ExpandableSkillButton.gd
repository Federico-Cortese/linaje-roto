class_name ExpandableSkillButton
extends Button

## Botón de combate que se expande con una animación y muestra la lista
## de habilidades equipadas de su tipo (Técnicas o Magias).
## La lista muestra solo los nombres: el primer toque muestra qué hace la habilidad
## en el cartel de arriba, y el segundo toque sobre la misma la usa.

signal skill_chosen(skill: Dictionary)
signal expanded
signal collapsed

@export_enum("tecnica", "magia") var skill_type: String = "tecnica"
## Espacios donde buscar (se muestran solo las habilidades de este tipo: técnicas o magias)
@export var slots: Array[String] = ["technique_1", "magic_1", "technique_2", "magic_2", "technique_3", "magic_3"]
@export var title: String = "Técnicas"
@export var expanded_width: float = 400.0
@export var row_height: float = 50.0
## Alto del cartel con la descripción de la habilidad tocada
@export var info_height: float = 150.0
@export var anim_time: float = 0.22

var is_open: bool = false
var _collapsed_size: Vector2 = Vector2.ZERO
var _saved_text: String = ""
var _content: VBoxContainer
var _tween: Tween
var _selected_id: String = ""
var _shift: float = 0.0 # cuánto se corrió para arriba para no salirse de la pantalla
var _info: Label
var _rows: Dictionary = {} # skill_id -> Button
var _skills: Dictionary = {} # skill_id -> habilidad

func _ready() -> void:
	clip_contents = true
	pressed.connect(_on_pressed)
	if theme_type_variation == &"":
		theme_type_variation = UIStyle.TYPE_BUTTON.get(skill_type, &"BtnSkills")
	_anchor_pivot_to_corner.call_deferred()

# El anillo de combate usa offset_transform con pivote centrado: al crecer, el botón
# se correría. Pasamos el pivote a la esquina superior izquierda sin mover el botón
# en pantalla, así se expande hacia abajo y a la derecha desde donde está.
func _anchor_pivot_to_corner() -> void:
	if not offset_transform_enabled or offset_transform_pivot_ratio == Vector2.ZERO:
		return
	var pivot := offset_transform_pivot_ratio * size
	offset_transform_position += pivot * (Vector2.ONE - offset_transform_scale)
	offset_transform_pivot_ratio = Vector2.ZERO

func _on_pressed() -> void:
	if is_open:
		collapse()
	else:
		expand()

func expand() -> void:
	if is_open:
		return
	is_open = true
	_collapsed_size = size
	_saved_text = text
	text = ""

	var skills := _get_equipped_skills()
	var rows := maxi(1, skills.size()) + 2 # encabezado + habilidades + "Volver"
	var target := Vector2(expanded_width, 16.0 + rows * row_height + info_height + rows * 8.0)

	# Si abierto se saldría por abajo, crece hacia arriba lo que haga falta
	var xf := get_global_transform_with_canvas()
	var bottom := xf.origin.y + target.y * xf.get_scale().y
	_shift = maxf(0.0, bottom - (get_viewport_rect().size.y - 8.0)) / maxf(0.01, xf.get_scale().y)
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "size", target, anim_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _shift > 0.0:
		_tween.parallel().tween_property(self, "offset_transform_position:y" if offset_transform_enabled else "position:y",
			(offset_transform_position.y if offset_transform_enabled else position.y) - _shift, anim_time)
	_tween.tween_callback(_build_content.bind(skills))
	expanded.emit()

func collapse(animated: bool = true) -> void:
	if not is_open:
		return
	is_open = false
	_free_content()
	_kill_tween()
	if animated:
		_tween = create_tween()
		_tween.tween_property(self, "size", _collapsed_size, anim_time * 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_tween.tween_callback(_restore)
	else:
		_restore()
	collapsed.emit()

func _restore() -> void:
	text = _saved_text
	size = _collapsed_size
	if _shift > 0.0:
		if offset_transform_enabled:
			offset_transform_position.y += _shift
		else:
			position.y += _shift
		_shift = 0.0

func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()

func _free_content() -> void:
	if _content:
		_content.queue_free()
		_content = null
	_info = null
	_rows.clear()
	_skills.clear()
	_selected_id = ""

func _build_content(skills: Array[Dictionary]) -> void:
	if not is_open:
		return
	_content = VBoxContainer.new()
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	_content.add_theme_constant_override("separation", 8)
	_content.modulate.a = 0.0
	add_child(_content)

	var header := Label.new()
	header.text = "%s  ·  %s" % [title, _resource_text()]
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.custom_minimum_size = Vector2(0, row_height)
	header.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_theme_font_size_override("font_size", 20)
	_content.add_child(header)

	var card := PanelContainer.new()
	card.theme_type_variation = &"PanelCard"
	card.custom_minimum_size = Vector2(0, info_height)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(card)
	_info = Label.new()
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_info.add_theme_font_size_override("font_size", 15)
	_info.text = "Tocá una para ver qué hace.\nTocala otra vez para usarla."
	_info.theme_type_variation = &"LabelSoft"
	card.add_child(_info)

	if skills.is_empty():
		var empty := Label.new()
		empty.text = "Nada equipado"
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.custom_minimum_size = Vector2(0, row_height)
		empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
		empty.theme_type_variation = &"LabelSoft"
		empty.add_theme_font_size_override("font_size", 14)
		_content.add_child(empty)

	for skill in skills:
		var btn := Button.new()
		btn.text = _short_name(skill)
		var wait_turns := CharacterStats.skill_turns_left(str(skill["id"]))
		if wait_turns > 0:
			btn.text += "  (%d)" % wait_turns
		btn.custom_minimum_size = Vector2(0, row_height)
		btn.clip_text = true
		btn.theme_type_variation = UIStyle.TYPE_BUTTON_DARK.get(skill_type, &"BtnSkills")
		btn.add_theme_font_size_override("font_size", 19)
		if not _can_afford(skill):
			btn.modulate = Color(1, 1, 1, 0.55)
		btn.pressed.connect(_tap.bind(skill))
		_content.add_child(btn)
		_rows[str(skill["id"])] = btn
		_skills[str(skill["id"])] = skill

	var back := Button.new()
	back.text = "Volver"
	back.custom_minimum_size = Vector2(0, row_height)
	back.theme_type_variation = &"BtnFlee"
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(collapse)
	_content.add_child(back)

	create_tween().tween_property(_content, "modulate:a", 1.0, 0.12)

# Primer toque: muestra la info. Segundo toque sobre la misma: la usa.
func _tap(skill: Dictionary) -> void:
	var id := str(skill["id"])
	if id == _selected_id:
		var wait := CharacterStats.skill_turns_left(id)
		if wait > 0:
			_info.text = "%s se está recargando: %d turno%s más." % [skill.get("name", id), wait, "" if wait == 1 else "s"]
			AudioManager.play_sfx("ui_error")
		elif _can_afford(skill):
			_choose(skill)
		else:
			_info.text = "No te alcanzan los %s para usar %s." % ["PT" if skill_type == "tecnica" else "PM", skill.get("name", id)]
			AudioManager.play_sfx("ui_error")
		return
	_selected_id = id
	AudioManager.play_sfx("ui_confirm", -8.0)
	for sid in _rows:
		var b: Button = _rows[sid]
		var sk: Dictionary = _skills.get(sid, skill)
		b.text = ("▶ " + _short_name(sk) + "  · tocá para usar") if sid == id else _short_name(sk)
	_info.theme_type_variation = &"Label"
	_info.text = "%s\n%s\n%s" % [_format_skill(skill), str(skill.get("description", "")), CharacterStats.describe_skill_effect(skill)]

# En la lista solo va el nombre (y una ★ si ya sabés que el enemigo es débil a ese tipo)
func _short_name(skill: Dictionary) -> String:
	var text := str(skill.get("name", skill.get("id", "")))
	var element := CharacterStats.skill_element(skill)
	var enemy: EnemyData = EncounterManager.current_enemy
	if element != "" and enemy and enemy.is_weak_to(element) and CharacterStats.known_weaknesses(enemy.id).has(element) and not CharacterStats.is_support_skill(skill):
		text += " ★"
	return text

func _choose(skill: Dictionary) -> void:
	collapse(false)
	skill_chosen.emit(skill)

func _get_equipped_skills() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in slots:
		var skill: Dictionary = DataManager.get_skill(CharacterStats.equipped_skills.get(slot, ""))
		if not skill.is_empty() and str(skill.get("skill_type", "")) == skill_type:
			result.append(skill)
	# La clase puede sumar una habilidad propia como quinta opción (el Héroe)
	var extra: Dictionary = CharacterStats.get_class_extra_skill(skill_type)
	if not extra.is_empty():
		result.append(extra)
	return result

func _resource_text() -> String:
	if skill_type == "tecnica":
		return "%d/%d PT" % [CharacterStats.current_tp, CharacterStats.MAX_TP]
	return "%d/%d PM" % [CharacterStats.current_mp, CharacterStats.get_max_mp()]

func _format_skill(skill: Dictionary) -> String:
	var skill_id: String = skill["id"]
	var cost := "%d PT" % int(skill.get("tp_cost", 0)) if skill_type == "tecnica" else "%d PM" % int(skill.get("mp_cost", 0))
	var text := "%s  ·  %s  ·  Nv%d" % [skill.get("name", skill_id), cost, CharacterStats.get_skill_level(skill_id)]
	var cd := CharacterStats.get_skill_cooldown(skill)
	if cd > 0:
		text += "  ·  Recarga %d" % cd
	var element := CharacterStats.skill_element(skill)
	if element != "" and not CharacterStats.is_support_skill(skill):
		text += "  ·  " + CharacterStats.element_label(element)
		# Si ya descubriste que el enemigo de esta pelea es débil a ese tipo, se avisa
		var enemy: EnemyData = EncounterManager.current_enemy
		if enemy and enemy.is_weak_to(element) and CharacterStats.known_weaknesses(enemy.id).has(element):
			text += " ★"
	return text

func _can_afford(skill: Dictionary) -> bool:
	if CharacterStats.skill_turns_left(str(skill.get("id", ""))) > 0:
		return false
	if skill_type == "tecnica":
		return CharacterStats.current_tp >= int(skill.get("tp_cost", 0))
	return CharacterStats.current_mp >= int(skill.get("mp_cost", 0))
