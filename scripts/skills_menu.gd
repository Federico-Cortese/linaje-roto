extends Control

signal skill_selected(skill_data: Dictionary)
signal cancelled()

@onready var skill_list: VBoxContainer = $PanelContainer/VBoxContainer/ScrollContainer/SkillList
@onready var btn_cancel: Button = $PanelContainer/VBoxContainer/BtnCancel

var available_skills: Array[Dictionary] = [
	{
		"id": "fireball",
		"name": "Bola de Fuego",
		"cost": 10,
		"power_multiplier": 3
	},
	{
		"id": "lightning",
		"name": "Rayo Concentrado",
		"cost": 18,
		"power_multiplier": 5
	}
]

func _ready() -> void:
	if btn_cancel:
		btn_cancel.pressed.connect(func():
			hide()
			cancelled.emit()
		)

func open_menu() -> void:
	show()
	_rebuild_skill_list()

func _rebuild_skill_list() -> void:
	for child in skill_list.get_children():
		child.queue_free()
		
	for skill in available_skills:
		var btn := Button.new()
		btn.text = "%s (%d MP)" % [skill["name"], skill["cost"]]
		
		# Garantizar dimensiones visibles para el botón
		btn.custom_minimum_size = Vector2(0, 24)
		
		btn.disabled = CharacterStats.current_mp < skill["cost"]
		
		btn.pressed.connect(func():
			hide()
			skill_selected.emit(skill)
		)
		
		skill_list.add_child(btn)
