extends CanvasLayer
class_name OptionsPanel

## Opciones dentro del juego (botón "Opciones" del mapa). Son las mismas del menú de inicio
## (todo se guarda en Settings / AudioManager) y además permite volver al menú de inicio.
##   OptionsPanel.open(get_tree())

signal closed

var _panel: PanelContainer

static func open(tree: SceneTree) -> OptionsPanel:
	var p := OptionsPanel.new()
	tree.root.add_child(p)
	return p

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().paused = true
	get_tree().call_group("player", "set_hud_visible", false)
	AudioManager.play_sfx("ui_open")

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.05, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.add_child(center)
	_panel = PanelContainer.new()
	_panel.theme_type_variation = &"PanelMain"
	_panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(_panel)
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	_panel.add_child(margin)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)

	var title := Label.new()
	title.text = "Opciones"
	title.theme_type_variation = &"LabelTitle"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_slider(box, "Música", AudioManager.music_volume, func(v): AudioManager.set_music_volume(v))
	_slider(box, "Efectos", AudioManager.sfx_volume, func(v):
		AudioManager.set_sfx_volume(v)
		AudioManager.play_sfx("coin"))
	_toggle(box, "Botones en pantalla", Settings.touch_controls, func(on): Settings.set_touch_controls(on))
	_toggle(box, "Saltar las cinemáticas que ya viste", Settings.skip_seen_cinematics,
		func(on): Settings.set_skip_seen_cinematics(on))
	_toggle(box, "Combate rápido (x2)", Settings.battle_speed == 2,
		func(on): Settings.set_battle_speed(2 if on else 1))
	if Settings.is_pc():
		_toggle(box, "Pantalla completa (F11)", Settings.fullscreen, func(on): Settings.set_fullscreen(on))

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var btn_menu := _button(row, "Volver al menú de inicio", &"BtnFlee")
	btn_menu.pressed.connect(_on_back_to_title)
	var btn_close := _button(row, "Cerrar", &"BtnSave")
	btn_close.pressed.connect(close)

	_panel.pivot_offset = Vector2(310, 200)
	_panel.scale = Vector2(0.92, 0.92)
	dim.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(dim, "modulate:a", 1.0, 0.15)
	tw.tween_property(_panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	AudioManager.play_sfx("ui_close")
	get_tree().paused = false
	get_tree().call_group("player", "set_hud_visible", true)
	closed.emit()
	queue_free()

func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(250, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.add_theme_font_size_override("font_size", 18)
	return l

func _slider(parent: Control, text: String, value: float, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_label(text))
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.value = value * 100.0
	s.custom_minimum_size = Vector2(0, 36)
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.value_changed.connect(func(v): cb.call(v / 100.0))
	row.add_child(s)
	parent.add_child(row)

func _toggle(parent: Control, text: String, on: bool, cb: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_label(text))
	var t := CheckButton.new()
	t.button_pressed = on
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.toggled.connect(cb)
	row.add_child(t)
	parent.add_child(row)

func _button(parent: Control, text: String, variation: StringName) -> Button:
	var b := Button.new()
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(0, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	parent.add_child(b)
	return b

## Salir al menú: ofrece guardar antes (lo que no guardaste se pierde).
func _on_back_to_title() -> void:
	visible = false
	var pick: int = await Dialog.ask("Linaje Roto", "¿Volver al menú de inicio? Lo que no guardaste se pierde.",
		["Guardar y salir", "Salir sin guardar", "Cancelar"])
	if pick == 2:
		visible = true
		get_tree().paused = true
		return
	if pick == 0:
		var player := get_tree().get_first_node_in_group("player")
		if player and player.has_method("save_to_server"):
			player.save_to_server()
		else:
			GameFlow.save_game()
		# esperamos a que termine de guardar (como mucho 6 segundos)
		var done := [false]
		var cb := func(_ok): done[0] = true
		APIService.game_saved.connect(cb, CONNECT_ONE_SHOT)
		var t := 0.0
		while not done[0] and t < 6.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		if APIService.game_saved.is_connected(cb):
			APIService.game_saved.disconnect(cb)
	get_tree().paused = false
	queue_free()
	GameFlow.go_to_title()
