extends Node

## Opciones que no son de audio (el volumen lo maneja AudioManager).
## Se guardan en user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"

## Joystick y botones en pantalla.
## En la compu arranca sin los botones táctiles (se juega con teclado y mouse)
var touch_controls: bool = OS.has_feature("mobile")
## Velocidad del combate: 1 (normal) o 2 (rápido). Las cinemáticas van siempre a velocidad normal.
var battle_speed: int = 1
## Si está prendido, las cinemáticas que ya viste se saltean solas (la primera vez se ven siempre).
var skip_seen_cinematics: bool = false
var _seen_cinematics: Dictionary = {}
## Pantalla completa (solo en la compu; en el celular siempre lo es). F11 o Alt+Enter la cambian.
var fullscreen: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # F11 tiene que andar aunque haya un menú abierto
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		touch_controls = bool(cfg.get_value("controls", "touch", touch_controls))
		battle_speed = 2 if int(cfg.get_value("combate", "velocidad", 1)) == 2 else 1
		skip_seen_cinematics = bool(cfg.get_value("combate", "saltar_vistas", false))
		fullscreen = bool(cfg.get_value("pantalla", "completa", false))
		var seen_list = cfg.get_value("combate", "cinematicas_vistas", [])
		if seen_list is Array:
			for k in seen_list:
				_seen_cinematics[str(k)] = true

	if is_pc():
		_apply_fullscreen.call_deferred()

## ¿Se está jugando en una compu (Windows o Linux)?
func is_pc() -> bool:
	return not OS.has_feature("mobile") and not OS.has_feature("web")

func set_fullscreen(value: bool) -> void:
	fullscreen = value
	_save("pantalla", "completa", value)
	_apply_fullscreen()
	changed.emit()

func _apply_fullscreen() -> void:
	if not is_pc() or DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func _input(event: InputEvent) -> void:
	if not is_pc() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F11 or (event.keycode == KEY_ENTER and event.alt_pressed):
		set_fullscreen(not fullscreen)
		get_viewport().set_input_as_handled()

func _save(section: String, key: String, value) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value(section, key, value)
	cfg.save(PATH)

func set_battle_speed(value: int) -> void:
	battle_speed = 2 if value == 2 else 1
	_save("combate", "velocidad", battle_speed)
	changed.emit()

func set_skip_seen_cinematics(value: bool) -> void:
	skip_seen_cinematics = value
	_save("combate", "saltar_vistas", value)
	changed.emit()

func cinematic_seen(key: String) -> bool:
	return _seen_cinematics.has(key)

func mark_cinematic_seen(key: String) -> void:
	if _seen_cinematics.has(key):
		return
	_seen_cinematics[key] = true
	_save("combate", "cinematicas_vistas", _seen_cinematics.keys())

## ¿Esta cinemática se saltea sola?
func should_skip_cinematic(key: String) -> bool:
	return skip_seen_cinematics and cinematic_seen(key)

## Avisos que se muestran una sola vez (ej. "wipe_1_6": el cartel de borrar partidas de la 1.6).
func seen(key: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	return bool(cfg.get_value("avisos", key, false))

func mark_seen(key: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("avisos", key, true)
	cfg.save(PATH)

func set_touch_controls(value: bool) -> void:
	touch_controls = value
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("controls", "touch", value)
	cfg.save(PATH)
	changed.emit()
