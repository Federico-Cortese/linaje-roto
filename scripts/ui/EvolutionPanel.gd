extends ScrollContainer

## Pestaña "Evolución" del inventario: clase actual, camino y próximas evoluciones.
## El layout vive en evolution_panel.tscn.

signal evolved(class_id: String)

const EVOLUTION_CARD := preload("res://scenes/ui/components/evolution_card.tscn")
const FINAL_TIER: int = 3

@onready var cur_name: Label = %CurName
@onready var cur_tier: Label = %CurTier
@onready var cur_desc: Label = %CurDesc
@onready var cur_path: Label = %CurPath
@onready var cur_passives_title: Label = %CurPassivesTitle
@onready var cur_passives: VBoxContainer = %CurPassives
@onready var evo_message: Label = %EvoMessage
@onready var evo_hint: Label = %EvoHint
@onready var evo_options: HBoxContainer = %EvoOptions
@onready var confirm_dialog: ConfirmationDialog = %ConfirmDialog

var pending_evolution_id: String = ""

func _ready() -> void:
	confirm_dialog.confirmed.connect(_confirm_evolution)
	CharacterStats.stats_changed.connect(_refresh_if_visible)
	CharacterStats.class_changed.connect(func(_id): _refresh_if_visible())
	DataManager.classes_updated.connect(_refresh_if_visible)
	visibility_changed.connect(_refresh_if_visible)

func _refresh_if_visible() -> void:
	if is_visible_in_tree():
		refresh()

func hide_message() -> void:
	evo_message.visible = false

func refresh() -> void:
	_refresh_evolution()

func _refresh_evolution() -> void:
	for child in evo_options.get_children():
		evo_options.remove_child(child)
		child.queue_free()
	for child in cur_passives.get_children():
		cur_passives.remove_child(child)
		child.queue_free()

	if DataManager.classes.is_empty():
		cur_name.text = "Sin datos de clases"
		cur_tier.text = ""
		cur_desc.text = "No se cargó el catálogo de clases. ¿Está corriendo el servidor?"
		cur_path.text = ""
		cur_passives_title.visible = false
		evo_hint.visible = false
		return

	var current := CharacterStats.get_current_class()
	var tier := int(current.get("tier", 0))
	cur_name.text = CharacterStats.get_class_name()
	cur_tier.text = "Evolución %d de %d" % [tier, FINAL_TIER]
	cur_desc.text = str(current.get("description", ""))
	cur_path.text = _lineage_path(tier)

	var passives := CharacterStats.get_active_passives()
	cur_passives_title.visible = not passives.is_empty()
	for data in passives:
		var label := Label.new()
		label.text = "•  %s (%s): %s" % [data.get("passive_name", ""), data.get("name", ""), CharacterStats.describe_passive(data)]
		label.add_theme_font_size_override("font_size", 14)
		cur_passives.add_child(label)

	var options := CharacterStats.get_evolution_options()
	evo_hint.visible = true
	if tier >= FINAL_TIER or options.is_empty():
		evo_hint.text = "Llegaste a la evolución final." if tier >= FINAL_TIER else "Todavía no hay evoluciones cargadas para esta clase."
		evo_hint.theme_type_variation = &"LabelSoft"
		return
	evo_hint.text = "Elegí tu próxima evolución. No hay vuelta atrás."
	evo_hint.theme_type_variation = &""
	for data in options:
		var card := EVOLUTION_CARD.instantiate()
		evo_options.add_child(card)
		card.setup(data)
		card.evolve_requested.connect(_ask_evolution)

func _lineage_path(tier: int) -> String:
	var names: Array[String] = []
	var lineage := CharacterStats.get_class_lineage()
	lineage.reverse()
	for class_id in lineage:
		names.append(str(DataManager.get_class_data(class_id).get("name", class_id)))
	for i in maxi(0, FINAL_TIER - tier):
		names.append("?")
	return "Camino: " + "  →  ".join(names)

func _ask_evolution(class_id: String) -> void:
	pending_evolution_id = class_id
	var data: Dictionary = DataManager.get_class_data(class_id)
	confirm_dialog.dialog_text = "¿Evolucionar a %s?\nPasiva: %s\n\nUna vez elegida no hay vuelta atrás." % [
		data.get("name", class_id), CharacterStats.describe_passive(data)]
	confirm_dialog.popup_centered()

func _confirm_evolution() -> void:
	if pending_evolution_id == "" or not CharacterStats.evolve_to(pending_evolution_id):
		return
	pending_evolution_id = ""
	# Guardamos enseguida: la evolución es irreversible
	get_tree().call_group("player", "save_to_server")
	refresh()
	evolved.emit(CharacterStats.current_class_id)
	evo_message.text = "¡Ahora sos %s!" % CharacterStats.get_class_name()
	evo_message.visible = true
