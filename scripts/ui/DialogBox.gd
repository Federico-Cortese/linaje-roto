extends CanvasLayer

## Cuadro de diálogo (autoload "Dialog"). El layout vive en dialog_box.tscn.
##   await Dialog.say("Moco", "Hola")
##   await Dialog.say_lines([["Moco", "Hola"], ["Orvan", "¡¿QUÉ?!"]])
##   var i: int = await Dialog.ask("Bautista", "¿Descansás?", ["Sí", "No"])

signal _advanced
signal _chosen(index: int)
signal _typing_done

const CHARS_PER_SECOND: float = 55.0

@onready var root: Control = %Root
@onready var name_label: Label = %NameLabel
@onready var text_label: Label = %TextLabel
@onready var hint_label: Label = %HintLabel
@onready var choices_box: VBoxContainer = %Choices

var _typing: Tween
var _waiting_choice := false
var _was_paused := false
var _open := false
var _blip := "dialog_blip"
var _last_chars := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	root.gui_input.connect(_on_root_input)

func is_open() -> bool:
	return _open

func say(speaker: String, text: String) -> void:
	await say_lines([[speaker, text]])

func say_lines(pairs: Array) -> void:
	_begin()
	for pair in pairs:
		_show_line(str(pair[0]), str(pair[1]))
		await _advanced
	_end()

func ask(speaker: String, text: String, options: Array) -> int:
	_begin()
	_show_line(speaker, text)
	# Esperamos a que termine de escribirse (o a que lo saltees tocando)
	if _typing and _typing.is_running():
		await _typing_done
	hint_label.visible = false
	_waiting_choice = true
	for child in choices_box.get_children():
		child.queue_free()
	for i in options.size():
		var b := Button.new()
		b.text = str(options[i])
		b.theme_type_variation = &"BtnSave" if i == 0 else &"BtnFlee"
		b.custom_minimum_size = Vector2(0, 46)
		b.pressed.connect(func(): _chosen.emit(i))
		choices_box.add_child(b)
	choices_box.visible = true
	var index: int = await _chosen
	_waiting_choice = false
	choices_box.visible = false
	_end()
	return index

func _begin() -> void:
	if _open:
		return
	_open = true
	_was_paused = get_tree().paused
	get_tree().paused = true
	get_tree().call_group("player", "set_hud_visible", false)
	root.visible = true
	choices_box.visible = false

func _end() -> void:
	_open = false
	root.visible = false
	get_tree().paused = _was_paused
	if not _was_paused:
		get_tree().call_group("player", "set_hud_visible", true)

func _show_line(speaker: String, text: String) -> void:
	name_label.text = speaker
	name_label.visible = speaker != ""
	_blip = "moco_blip" if speaker == "Moco" else "dialog_blip"
	_last_chars = 0
	text_label.text = text
	text_label.visible_ratio = 0.0
	hint_label.visible = false
	if _typing:
		_typing.kill()
	_typing = create_tween()
	_typing.tween_property(text_label, "visible_ratio", 1.0, maxf(0.15, text.length() / CHARS_PER_SECOND))
	_typing.finished.connect(_on_typing_finished)

func _on_typing_finished() -> void:
	hint_label.visible = not _waiting_choice
	_typing_done.emit()

func _advance() -> void:
	if not _open:
		return
	if _waiting_choice and not (_typing and _typing.is_running()):
		return
	if _typing and _typing.is_running():
		# saltear la escritura: kill() no avisa "finished", así que avisamos nosotros
		_typing.kill()
		text_label.visible_ratio = 1.0
		_on_typing_finished()
		return
	_advanced.emit()

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		_advance()

func _on_root_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_advance()
	# (en el celular el toque llega como clic, así no avanza dos veces)

# Un sonidito cada tres letras mientras se escribe el texto
func _process(_delta: float) -> void:
	if not _open or _typing == null or not _typing.is_running():
		return
	var shown := int(text_label.visible_ratio * text_label.text.length())
	if shown - _last_chars >= 3:
		_last_chars = shown
		AudioManager.play_sfx(_blip, -8.0 if _blip == "dialog_blip" else -4.0, 0.06)
