extends PanelContainer

## Columna de una rama (Guerrero, Mago, Asesino): nivel, barra de exp y árbol por nivel de rama.

signal skill_pressed(skill_id: String)

const SKILL_NODE := preload("res://scenes/ui/components/skill_node.tscn")

@export var branch_id: String = "guerrero"
@export var title: String = "Guerrero"

@onready var title_label: Label = %Title
@onready var exp_bar: ProgressBar = %ExpBar
@onready var scroll: ScrollContainer = %Scroll
@onready var tree: VBoxContainer = %Tree
@onready var soon_label: Label = %Soon

var _nodes: Dictionary = {} # skill_id -> SkillNode

func _ready() -> void:
	theme_type_variation = UIStyle.branch("Panel", branch_id, &"PanelCard")
	title_label.theme_type_variation = UIStyle.branch("Label", branch_id)
	exp_bar.theme_type_variation = UIStyle.branch("Bar", branch_id)

func refresh_header() -> void:
	var level := CharacterStats.get_branch_level(branch_id)
	var exp_now := int(CharacterStats.branches[branch_id]["exp"])
	var exp_needed := CharacterStats.get_branch_exp_to_next(level)
	var maxed := level >= CharacterStats.MAX_BRANCH_LEVEL
	title_label.text = "%s · Nv %d%s" % [title, level, " (máx.)" if maxed else ""]
	exp_bar.max_value = 1 if maxed else exp_needed
	exp_bar.value = 1 if maxed else exp_now
	exp_bar.tooltip_text = "Rama al máximo" if maxed else "%d / %d puntos de rama (cada nivel que sube una habilidad suma 1)" % [exp_now, exp_needed]

# Arma las filas (una por nivel de rama requerido, las iniciales al fondo)
func rebuild(skills: Array[Dictionary], selected_id: String) -> void:
	refresh_header()
	for child in tree.get_children():
		tree.remove_child(child)
		child.queue_free()
	_nodes.clear()

	soon_label.visible = skills.is_empty()
	scroll.visible = not skills.is_empty()
	if skills.is_empty():
		return

	var rows := {}
	for skill in skills:
		var req := maxi(1, int(skill.get("required_branch_level", 1)))
		if not rows.has(req):
			rows[req] = []
		rows[req].append(skill)
	var levels: Array = rows.keys()
	levels.sort()
	levels.reverse()

	var branch_level := CharacterStats.get_branch_level(branch_id)
	for req_level in levels:
		var unlocked: bool = branch_level >= int(req_level)
		var row_label := Label.new()
		row_label.text = "Rama Nv %d%s" % [req_level, "" if unlocked else "  (bloqueado)"]
		row_label.theme_type_variation = UIStyle.branch("LabelRow", branch_id) if unlocked else &"LabelSoft"
		row_label.add_theme_font_size_override("font_size", 12)
		tree.add_child(row_label)

		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 6)
		flow.add_theme_constant_override("v_separation", 6)
		tree.add_child(flow)
		for skill in rows[req_level]:
			var node := SKILL_NODE.instantiate()
			flow.add_child(node)
			node.setup(skill)
			node.set_selected(str(skill["id"]) == selected_id)
			node.skill_pressed.connect(func(id): skill_pressed.emit(id))
			_nodes[str(skill["id"])] = node

	_scroll_to_bottom.call_deferred()

func _scroll_to_bottom() -> void:
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)

# Actualiza niveles/equipados sin rearmar
func refresh_nodes() -> void:
	refresh_header()
	for node in _nodes.values():
		node.refresh()

func set_selected(skill_id: String) -> void:
	for id in _nodes:
		_nodes[id].set_selected(id == skill_id)
