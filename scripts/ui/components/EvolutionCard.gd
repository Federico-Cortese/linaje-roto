extends PanelContainer

## Tarjeta de una evolución posible: pasiva, requisitos con su estado y botón Evolucionar.

signal evolve_requested(class_id: String)

const BRANCH_NAMES: Dictionary = {"guerrero": "Guerrero", "mago": "Mago", "asesino": "Asesino"}

@onready var name_label: Label = %Name
@onready var focus_label: Label = %Focus
@onready var description_label: Label = %Description
@onready var passive_name_label: Label = %PassiveName
@onready var passive_desc_label: Label = %PassiveDesc
@onready var checks_box: VBoxContainer = %Checks
@onready var btn_evolve: Button = %BtnEvolve

var class_id: String = ""
var _data: Dictionary = {}

func _ready() -> void:
	btn_evolve.pressed.connect(func(): evolve_requested.emit(class_id))
	refresh()

func setup(data: Dictionary) -> void:
	_data = data
	class_id = str(data.get("id", ""))
	if is_node_ready():
		refresh()

func refresh() -> void:
	if _data.is_empty():
		return
	var branch := str(_data.get("focus_branch", ""))
	var secret := bool(_data.get("is_secret", false))

	theme_type_variation = &"PanelSecret" if secret else UIStyle.branch("Panel", branch, &"PanelCard")
	name_label.theme_type_variation = &"LabelGold" if secret else UIStyle.branch("Label", branch)
	btn_evolve.theme_type_variation = &"BtnGold" if secret else &"BtnSave"

	name_label.text = str(_data.get("name", class_id))
	focus_label.text = "Clase secreta" if secret else "Destaca en %s" % BRANCH_NAMES.get(branch, "ninguna rama")
	description_label.text = str(_data.get("description", ""))
	passive_name_label.text = "Pasiva: %s" % _data.get("passive_name", "-")
	passive_desc_label.text = CharacterStats.describe_passive(_data)

	for child in checks_box.get_children():
		checks_box.remove_child(child)
		child.queue_free()
	for check in CharacterStats.get_evolution_checks(_data):
		var label := Label.new()
		label.text = "%s  %s" % ["✓" if check["ok"] else "✗", check["label"]]
		label.theme_type_variation = &"LabelOk" if check["ok"] else &"LabelMissing"
		label.add_theme_font_size_override("font_size", 13)
		checks_box.add_child(label)

	btn_evolve.disabled = not CharacterStats.meets_evolution_requirements(_data)
