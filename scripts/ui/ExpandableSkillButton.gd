class_name ExpandableSkillButton
extends Button

## Botón de combate que se expande con una animación y muestra la lista
## de habilidades equipadas de su tipo (Técnicas o Magias).

signal skill_chosen(skill: Dictionary)
signal expanded
signal collapsed

@export_enum("tecnica", "magia") var skill_type: String = "tecnica"
@export var slots: Array[String] = ["technique_1", "technique_2", "technique_3", "technique_4"]
@export var title: String = "Técnicas"
@export var expanded_width: float = 400.0
@export var row_height: float = 54.0
@export var anim_time: float = 0.22

var is_open: bool = false
var _collapsed_size: Vector2 = Vector2.ZERO
var _saved_text: String = ""
var _content: VBoxContainer
var _tween: Tween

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
	var target := Vector2(expanded_width, 16.0 + rows * row_height + (rows - 1) * 8.0)

	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(self, "size", target, anim_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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

func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()

func _free_content() -> void:
	if _content:
		_content.queue_free()
		_content = null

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
		btn.text = _format_skill(skill)
		btn.tooltip_text = skill.get("description", "")
		btn.custom_minimum_size = Vector2(0, row_height)
		btn.disabled = not _can_afford(skill)
		btn.theme_type_variation = UIStyle.TYPE_BUTTON_DARK.get(skill_type, &"BtnSkills")
		btn.add_theme_font_size_override("font_size", 18)
		btn.pressed.connect(_choose.bind(skill))
		_content.add_child(btn)

	var back := Button.new()
	back.text = "Volver"
	back.custom_minimum_size = Vector2(0, row_height)
	back.theme_type_variation = &"BtnFlee"
	back.add_theme_font_size_override("font_size", 18)
	back.pressed.connect(collapse)
	_content.add_child(back)

	create_tween().tween_property(_content, "modulate:a", 1.0, 0.12)

func _choose(skill: Dictionary) -> void:
	collapse(false)
	skill_chosen.emit(skill)

func _get_equipped_skills() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for slot in slots:
		var skill: Dictionary = DataManager.get_skill(CharacterStats.equipped_skills.get(slot, ""))
		if not skill.is_empty():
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
	var element := CharacterStats.skill_element(skill)
	if element != "" and not CharacterStats.is_support_skill(skill):
		text += "  ·  " + CharacterStats.element_label(element)
		# Si ya descubriste que el enemigo de esta pelea es débil a ese tipo, se avisa
		var enemy: EnemyData = EncounterManager.current_enemy
		if enemy and enemy.is_weak_to(element) and CharacterStats.known_weaknesses(enemy.id).has(element):
			text += " ★"
	return text

func _can_afford(skill: Dictionary) -> bool:
	if skill_type == "tecnica":
		return CharacterStats.current_tp >= int(skill.get("tp_cost", 0))
	return CharacterStats.current_mp >= int(skill.get("mp_cost", 0))
