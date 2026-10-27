extends HBoxContainer

## Pestaña "Misiones" del inventario. Tres listas: En curso, Para reclamar y Completadas.
## El layout vive en quest_panel.tscn.

const QuestPanelNames := preload("res://scripts/ui/QuestPanelNames.gd")
const ENTRY := preload("res://scenes/ui/components/quest_entry.tscn")
const FILTERS: Array = [["active", "En curso"], ["ready", "Para reclamar"], ["done", "Completadas"]]

@onready var filter_box: HBoxContainer = %FilterBox
@onready var list: VBoxContainer = %List
@onready var empty_label: Label = %EmptyLabel
@onready var quest_name: Label = %QuestName
@onready var quest_giver: Label = %QuestGiver
@onready var quest_desc: Label = %QuestDesc
@onready var quest_goal: Label = %QuestGoal
@onready var goal_bar: ProgressBar = %GoalBar
@onready var quest_reward: Label = %QuestReward
@onready var quest_state: Label = %QuestState

var current_filter: String = "active"
var selected_id: String = ""

func _ready() -> void:
	for i in filter_box.get_child_count():
		var btn: Button = filter_box.get_child(i)
		btn.pressed.connect(_set_filter.bind(FILTERS[i][0]))
	QuestManager.quests_changed.connect(_refresh_if_visible)
	visibility_changed.connect(_refresh_if_visible)

func _refresh_if_visible() -> void:
	if is_visible_in_tree():
		refresh()

func _set_filter(f: String) -> void:
	current_filter = f
	selected_id = ""
	refresh()

func refresh() -> void:
	# Si hay algo para reclamar y estás mirando "En curso" vacío, mostramos eso primero
	for i in FILTERS.size():
		var key: String = FILTERS[i][0]
		var btn: Button = filter_box.get_child(i)
		btn.text = "%s (%d)" % [FILTERS[i][1], QuestManager.quests_with_status(key).size()]
		btn.theme_type_variation = &"BtnSave" if key == current_filter else &"BtnItem"
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var ids: Array[String] = QuestManager.quests_with_status(current_filter)
	for id in ids:
		var row := ENTRY.instantiate()
		list.add_child(row)
		row.setup(id)
		row.set_selected(id == selected_id)
		row.entry_pressed.connect(_select)
	empty_label.visible = ids.is_empty()
	empty_label.text = {
		"active": "No tenés misiones en curso. Buscá a la gente con un ! amarillo sobre la cabeza.",
		"ready": "Nada para reclamar todavía.",
		"done": "Todavía no completaste ninguna misión.",
	}[current_filter]
	if selected_id == "" and not ids.is_empty():
		selected_id = ids[0]
		list.get_child(0).set_selected(true)
	_refresh_details()

func _select(id: String) -> void:
	selected_id = id
	for row in list.get_children():
		row.set_selected(row.quest_id == id)
	_refresh_details()

func _refresh_details() -> void:
	var q: Dictionary = QuestManager.get_quest(selected_id)
	var show := not q.is_empty() and QuestManager.get_status(selected_id) == current_filter
	for node in [quest_giver, quest_desc, quest_goal, goal_bar, quest_reward, quest_state]:
		node.visible = show
	if not show:
		quest_name.text = "Elegí una misión de la lista."
		quest_name.theme_type_variation = &"LabelSoft"
		return
	var giver := str(q.get("giver", ""))
	quest_name.text = str(q.get("name", selected_id))
	quest_name.theme_type_variation = &"LabelGold"
	quest_giver.text = "La da %s, en %s" % [QuestPanelNames.giver_name(giver), QuestPanelNames.giver_place(giver)]
	quest_desc.text = str(q.get("description", ""))
	quest_goal.text = QuestManager.objective_text(selected_id)
	goal_bar.max_value = QuestManager.get_amount(selected_id)
	goal_bar.value = mini(QuestManager.get_progress(selected_id), QuestManager.get_amount(selected_id))
	quest_reward.text = "Recompensa: " + QuestManager.reward_text(selected_id)
	match QuestManager.get_status(selected_id):
		"ready":
			quest_state.text = "¡Cumpliste el objetivo! Hablá con %s para reclamar la recompensa." % QuestPanelNames.giver_name(giver)
			quest_state.theme_type_variation = &"LabelGold"
		"done":
			quest_state.text = "Completada."
			quest_goal.text = "Objetivo cumplido"
			quest_state.theme_type_variation = &"LabelOk"
			goal_bar.value = goal_bar.max_value
		_:
			var collect := str(q.get("objective", "")) == "collect"
			quest_state.text = "Los ítems se entregan al reclamar." if collect else "Cada vez que lo vencés, suma."
			quest_state.theme_type_variation = &"LabelSoft"
