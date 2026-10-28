extends Control

## Menú principal: Nueva partida, Continuar, Opciones y Salir. El layout vive en title_menu.tscn.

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

func _ready() -> void:
	AudioManager.play_music("title")
	options_panel.visible = false
	music_slider.value = AudioManager.music_volume * 100.0
	sfx_slider.value = AudioManager.sfx_volume * 100.0
	touch_toggle.button_pressed = Settings.touch_controls
	touch_toggle.toggled.connect(func(on): Settings.set_touch_controls(on))
	music_slider.value_changed.connect(func(v): AudioManager.set_music_volume(v / 100.0))
	sfx_slider.value_changed.connect(func(v):
		AudioManager.set_sfx_volume(v / 100.0)
		AudioManager.play_sfx("coin"))
	btn_new.pressed.connect(_on_new)
	btn_continue.pressed.connect(func(): GameFlow.continue_game())
	btn_options.pressed.connect(func(): _show_options(true))
	btn_options_back.pressed.connect(func(): _show_options(false))
	btn_quit.pressed.connect(func(): get_tree().quit())
	confirm_new.confirmed.connect(func(): GameFlow.new_game())

	var has_save := GameFlow.has_progress()
	btn_continue.disabled = not has_save
	if has_save:
		var cs := CharacterStats
		save_info.text = "Nv %d · %s · %s" % [cs.level, cs.get_class_name(), GameFlow.get_map_name(str(cs.get_flag("map", GameFlow.START_MAP)))]
		btn_continue.grab_focus()
	else:
		save_info.text = ""
		btn_new.grab_focus()

func _on_new() -> void:
	if GameFlow.has_progress():
		confirm_new.popup_centered()
	else:
		GameFlow.new_game()

func _show_options(show: bool) -> void:
	options_panel.visible = show
	main_box.visible = not show
