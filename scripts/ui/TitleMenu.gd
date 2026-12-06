extends Control

## Menú principal: Nueva partida, Continuar, Opciones y Salir. El layout vive en title_menu.tscn.
## Cada usuario tiene hasta 3 partidas: "Nueva partida" pide en cuál empezar y "Continuar",
## cuál seguir. Al guardar, se guarda en la partida elegida (APIService.current_slot).

@onready var btn_new: Button = %BtnNew
@onready var btn_continue: Button = %BtnContinue
@onready var btn_options: Button = %BtnOptions
@onready var btn_quit: Button = %BtnQuit
@onready var main_box: Control = %MainBox
@onready var options_panel: Control = %OptionsPanel
@onready var btn_options_back: Button = %BtnOptionsBack
@onready var confirm_new: ConfirmationDialog = %ConfirmNew
@onready var save_info: Label = %SaveInfo
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var touch_toggle: CheckButton = %TouchToggle
@onready var btn_delete_account: Button = %BtnDeleteAccount
@onready var confirm_delete: ConfirmationDialog = %ConfirmDelete

func _ready() -> void:
	AudioManager.play_music("title")
	options_panel.visible = false
	music_slider.value = AudioManager.music_volume * 100.0
	sfx_slider.value = AudioManager.sfx_volume * 100.0
	touch_toggle.button_pressed = Settings.touch_controls
	touch_toggle.toggled.connect(func(on): Settings.set_touch_controls(on))
	_add_option_toggle("Saltar las cinemáticas que ya viste", Settings.skip_seen_cinematics,
		func(on): Settings.set_skip_seen_cinematics(on))
	_add_option_toggle("Combate rápido (x2)", Settings.battle_speed == 2,
		func(on): Settings.set_battle_speed(2 if on else 1))
	if Settings.is_pc():
		_add_option_toggle("Pantalla completa (F11)", Settings.fullscreen, func(on): Settings.set_fullscreen(on))
	music_slider.value_changed.connect(func(v): AudioManager.set_music_volume(v / 100.0))
	sfx_slider.value_changed.connect(func(v):
		AudioManager.set_sfx_volume(v / 100.0)
		AudioManager.play_sfx("coin"))
	btn_new.pressed.connect(_on_new)
	btn_continue.pressed.connect(_on_continue)
	btn_options.pressed.connect(func(): _show_options(true))
	btn_options_back.pressed.connect(func(): _show_options(false))
	btn_quit.pressed.connect(func(): get_tree().quit())
	# Sin cuenta ni servidor: no hay nada que eliminar
	btn_delete_account.visible = false
	confirm_delete.confirmed.connect(_on_delete_account)
	APIService.account_deleted.connect(_on_account_deleted)

	_refresh_slots()
	# Al volver de una partida, el resumen se actualiza desde el server
	if not APIService.saves_listed.is_connected(_on_saves_listed):
		APIService.saves_listed.connect(_on_saves_listed)
	APIService.fetch_saves()

## Otra opción con el mismo estilo que "Botones en pantalla" (una fila con texto y llave), justo debajo.
func _add_option_toggle(text: String, on: bool, cb: Callable) -> void:
	var row_src: Control = touch_toggle.get_parent()
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	for child in row_src.get_children():
		if child is Label:
			var l: Label = child.duplicate()
			l.text = text
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(l)
	var t := CheckButton.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.button_pressed = on
	t.toggled.connect(cb)
	row.add_child(t)
	row_src.get_parent().add_child(row)
	row_src.get_parent().move_child(row, row_src.get_index() + 1)

func _on_saves_listed(saves: Array) -> void:
	GameFlow.save_slots = saves
	_refresh_slots()
	_offer_wipe_for_new_version()

# --- Versión 1.6: cambiaron las clases, los espacios de habilidad y el árbol ---
const WIPE_KEY := "wipe_1_6"
const WIPE_LINES: Array = [
	["Linaje Roto", "¡Versión nueva! Cambiaron las evoluciones de clase, los espacios de habilidad, el árbol de habilidades y las tiendas."],
	["Linaje Roto", "Tus partidas siguen andando, pero se armaron con las reglas viejas. Te recomendamos borrarlas y empezar de cero."],
]

## Una sola vez por teléfono, y solo si tiene partidas guardadas.
func _offer_wipe_for_new_version() -> void:
	return  # versión sin internet: arranca de cero, no hay partidas viejas que limpiar
	if Settings.seen(WIPE_KEY) or _used_slots().is_empty() or Dialog.is_open():
		return
	Settings.mark_seen(WIPE_KEY)
	await Dialog.say_lines(WIPE_LINES)
	var pick: int = await Dialog.ask("Linaje Roto", "¿Querés borrar tus partidas guardadas?", ["Borrar mis partidas (recomendado)", "Conservarlas"])
	if pick != 0:
		return
	var sure: int = await Dialog.ask("Linaje Roto", "Se van a borrar las %d partidas para siempre. ¿Seguro?" % _used_slots().size(), ["Sí, borrar todo", "No, conservarlas"])
	if sure != 0:
		return
	_set_buttons_disabled(true)
	save_info.text = "Borrando partidas..."
	var failed := false
	for slot in _used_slots():
		APIService.delete_save(slot)
		if not await APIService.save_deleted:
			failed = true
	_set_buttons_disabled(false)
	if failed:
		save_info.text = "No se pudieron borrar todas. Podés borrarlas empezando una partida nueva en ese lugar."
	APIService.fetch_saves()

func _used_slots() -> Array[int]:
	var used: Array[int] = []
	for slot in [1, 2, 3]:
		if not GameFlow.get_slot_summary(slot).is_empty():
			used.append(slot)
	return used

func _refresh_slots() -> void:
	var used := _used_slots()
	btn_continue.disabled = used.is_empty()
	if used.is_empty():
		save_info.text = ""
		btn_new.grab_focus()
		return
	# Muestra la última partida jugada
	var last: Dictionary = {}
	for slot in used:
		var s := GameFlow.get_slot_summary(slot)
		if last.is_empty() or str(s.get("updated_at", "")) > str(last.get("updated_at", "")):
			last = s
	save_info.text = GameFlow.slot_label(int(last.get("slot", 1))) + ("   (+%d más)" % (used.size() - 1) if used.size() > 1 else "")
	btn_continue.grab_focus()

# --- Elegir partida ---
## Muestra las partidas para elegir; devuelve 1-3, o 0 si tocó Volver.
func _ask_slot(title: String, only_used: bool) -> int:
	var slots: Array[int] = [1, 2, 3]
	if only_used:
		slots = _used_slots()
	var options: Array = []
	for slot in slots:
		options.append(GameFlow.slot_label(slot))
	options.append("Volver")
	var i: int = await Dialog.ask("Linaje Roto", title, options)
	return slots[i] if i >= 0 and i < slots.size() else 0

func _on_continue() -> void:
	var used := _used_slots()
	var slot: int = used[0] if used.size() == 1 else 0
	if used.size() > 1:
		slot = await _ask_slot("¿Qué partida querés seguir?", true)
	if slot == 0:
		return
	_set_buttons_disabled(true)
	APIService.load_game(slot)
	var data = await _wait_loaded()
	if data == null:
		_set_buttons_disabled(false)
		save_info.text = "No se pudo cargar la partida. Probá de nuevo."
		return
	DataManager.set_save_data(data)
	GameFlow.continue_game()

func _on_new() -> void:
	var slot := await _ask_slot("¿En qué lugar empezás la partida nueva?", false)
	if slot == 0:
		return
	if not GameFlow.get_slot_summary(slot).is_empty():
		var sure: int = await Dialog.ask("Linaje Roto", "La %s se va a borrar para siempre. ¿Empezás de nuevo ahí?" % GameFlow.slot_label(slot), ["Sí, empezar de nuevo", "No"])
		if sure != 0:
			return
		_set_buttons_disabled(true)
		APIService.delete_save(slot)
		if not await APIService.save_deleted:
			_set_buttons_disabled(false)
			save_info.text = "No se pudo borrar la partida. Probá de nuevo."
			return
	APIService.current_slot = slot
	GameFlow.new_game()

# Espera game_loaded o load_failed; devuelve los datos o null
func _wait_loaded():
	var result := {"done": false, "data": null}
	var on_ok := func(d):
		result["data"] = d
		result["done"] = true
	var on_fail := func(_code):
		result["done"] = true
	APIService.game_loaded.connect(on_ok, CONNECT_ONE_SHOT)
	APIService.load_failed.connect(on_fail, CONNECT_ONE_SHOT)
	while not result["done"]:
		await get_tree().process_frame
	if APIService.game_loaded.is_connected(on_ok):
		APIService.game_loaded.disconnect(on_ok)
	if APIService.load_failed.is_connected(on_fail):
		APIService.load_failed.disconnect(on_fail)
	return result["data"]

func _set_buttons_disabled(disabled: bool) -> void:
	btn_new.disabled = disabled
	btn_continue.disabled = disabled or _used_slots().is_empty()

func _show_options(show: bool) -> void:
	options_panel.visible = show
	main_box.visible = not show
	# las opciones son largas: sin el título queda lugar en pantallas chicas
	for n in ["Center/Title", "Center/Subtitle", "Center/Gap"]:
		var node := get_node_or_null(n)
		if node:
			node.visible = not show

# --- Eliminar la cuenta (Opciones) ---
func _on_delete_account() -> void:
	btn_delete_account.disabled = true
	btn_delete_account.text = "Eliminando..."
	APIService.delete_account()

func _on_account_deleted(ok: bool, code: int) -> void:
	if not ok:
		btn_delete_account.disabled = false
		btn_delete_account.text = "Error %d · Reintentar" % code
		return
	# Cuenta borrada: se limpia todo lo local y se vuelve al inicio de sesión
	CharacterStats.reset_to_defaults()
	InventoryManager.reset()
	QuestManager.reset()
	DataManager.current_save_data = {}
	# Que el login nativo no vuelva a entrar solo con esa cuenta
	LoginMenu.forget_native_login()
	get_tree().change_scene_to_file("res://scenes/ui/login_menu.tscn")
