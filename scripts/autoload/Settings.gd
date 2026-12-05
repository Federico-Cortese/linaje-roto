extends Node

## Opciones que no son de audio (el volumen lo maneja AudioManager).
## Se guardan en user://settings.cfg.

signal changed

const PATH := "user://settings.cfg"

## Joystick y botones en pantalla. Por defecto prendidos (el juego es para Android).
var touch_controls: bool = true

func _ready() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		touch_controls = bool(cfg.get_value("controls", "touch", touch_controls))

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
