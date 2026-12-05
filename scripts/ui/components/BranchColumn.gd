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
	title_label.text = "%s · Nv %d%s" % [title, level, " (máx.)" if maxed else "  ·  %d/%d" % [exp_now, exp_needed]]
	exp_bar.max_value = 1 if maxed else exp_needed
	exp_bar.value = 1 if maxed else exp_now
	exp_bar.tooltip_text = "Rama al máximo" if maxed else "%d / %d puntos de rama (cada nivel que sube una habilidad suma 1)" % [exp_now, exp_needed]

# Arma las filas (una por nivel de rama requerido: las de nivel 1 arriba de todo)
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

	# Las generales forman el árbol (cada una debajo de la que la desbloquea);
	# las exclusivas de cada clase van aparte, abajo.
	var general: Array = []
	var by_class: Array = []
	for skill in skills:
		(by_class if str(skill.get("required_class_id", "")) != "" else general).append(skill)
	var branch_level := CharacterStats.get_branch_level(branch_id)
	_build_tree(general, selected_id, branch_level)
	if not by_class.is_empty():
		var label := Label.new()
		label.text = "Habilidades de clase"
		label.theme_type_variation = UIStyle.branch("LabelRow", branch_id)
		label.add_theme_font_size_override("font_size", 13)
		tree.add_child(label)
		var flow := HFlowContainer.new()
		flow.alignment = FlowContainer.ALIGNMENT_CENTER
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 6)
		tree.add_child(flow)
		for skill in by_class:
			var n := _make_node(skill, selected_id)
			# Más anchas y altas: el nombre de la clase entra entero sin cortarse
			n.custom_minimum_size = Vector2(150, 78)
			flow.add_child(n)

	if not tree.draw.is_connected(_draw_links):
		tree.draw.connect(_draw_links)
		tree.resized.connect(tree.queue_redraw)
	tree.queue_redraw.call_deferred()
	_scroll_to_top.call_deferred()

const TYPE_ORDER := ["basico", "tecnica", "magia"]
const CELL := Vector2(124, 60)

func _make_node(skill: Dictionary, selected_id: String) -> Control:
	var node := SKILL_NODE.instantiate()
	node.setup(skill)
	node.ready.connect(func(): node.set_selected(str(skill["id"]) == selected_id), CONNECT_ONE_SHOT)
	node.skill_pressed.connect(func(id): skill_pressed.emit(id))
	_nodes[str(skill["id"])] = node
	return node

# Árbol en carriles: cada habilidad raíz abre un carril; la primera que desbloquea sigue en el
# mismo carril (debajo) y las demás abren carriles al lado. Una fila por nivel de rama.
func _build_tree(skills: Array, selected_id: String, branch_level: int) -> void:
	if skills.is_empty():
		return
	var ids := {}
	for s in skills:
		ids[str(s["id"])] = s
	var children := {}
	var roots: Array = []
	for s in skills:
		var parent := _req_skill(s)
		if parent != "" and ids.has(parent):
			if not children.has(parent):
				children[parent] = []
			children[parent].append(s)
		else:
			roots.append(s)
	var lvl := func(s): return maxi(1, int(s.get("required_branch_level", 1)))
	var sorter := func(a, b):
		var ta := TYPE_ORDER.find(str(a.get("skill_type", "")))
		var tb := TYPE_ORDER.find(str(b.get("skill_type", "")))
		return ta < tb if ta != tb else lvl.call(a) < lvl.call(b)
	roots.sort_custom(sorter)
	var lane := {}
	var next_lane := [0]
	var visit := func(self_ref, s, l: int) -> void:
		lane[str(s["id"])] = l
		var kids: Array = children.get(str(s["id"]), [])
		kids.sort_custom(func(a, b): return lvl.call(a) < lvl.call(b))
		for i in kids.size():
			var kl: int = l if i == 0 else int(next_lane[0])
			if i > 0:
				next_lane[0] += 1
			self_ref.call(self_ref, kids[i], kl)
	for r in roots:
		var l: int = next_lane[0]
		next_lane[0] += 1
		visit.call(visit, r, l)
	# Celdas ocupadas: si dos caen en la misma, la segunda va a un carril nuevo
	var grid := {}
	var max_level := 1
	for s in skills:
		var key := Vector2i(lane[str(s["id"])], lvl.call(s))
		if grid.has(key):
			key = Vector2i(next_lane[0], key.y)
			next_lane[0] += 1
		grid[key] = s
		max_level = maxi(max_level, key.y)
	var lanes: int = next_lane[0]
	for row in range(1, max_level + 1):
		var unlocked := branch_level >= row
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", 10)
		tree.add_child(line)
		var tag := Label.new()
		tag.text = "Nv %d" % row
		tag.custom_minimum_size = Vector2(38, 0)
		tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		tag.theme_type_variation = UIStyle.branch("LabelRow", branch_id) if unlocked else &"LabelSoft"
		tag.add_theme_font_size_override("font_size", 12)
		line.add_child(tag)
		for l in lanes:
			var key := Vector2i(l, row)
			if grid.has(key):
				var node := _make_node(grid[key], selected_id)
				node.custom_minimum_size = CELL
				line.add_child(node)
			else:
				var spacer := Control.new()
				spacer.custom_minimum_size = CELL
				spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
				line.add_child(spacer)
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(0, 14)
		tree.add_child(gap)

func _scroll_to_top() -> void:
	scroll.scroll_vertical = 0

func _req_skill(skill: Dictionary) -> String:
	var v = skill.get("required_skill_id")
	return "" if v == null else str(v)

# Líneas del árbol: de cada habilidad a las que desbloquea (se dibujan detrás de los botones)
func _draw_links() -> void:
	var color_on: Color = UIStyle.BRANCH_COLORS.get(branch_id, Color(0.85, 0.8, 0.6))
	var inv := tree.get_global_transform().affine_inverse()
	for id in _nodes:
		var node: Control = _nodes[id]
		var parent := _req_skill(node._skill)
		if parent == "" or not _nodes.has(parent):
			continue
		var a: Rect2 = _nodes[parent].get_global_rect()
		var b: Rect2 = node.get_global_rect()
		var p0 := inv * Vector2(a.get_center().x, a.end.y)
		var p1 := inv * Vector2(b.get_center().x, b.position.y)
		var mid := p0.y + 7.0 # baja un poquito, cruza por el espacio entre filas y sigue al hijo
		var unlocked := CharacterStats.get_skill_level(parent) >= maxi(1, int(node._skill.get("required_skill_level", 2)))
		var c: Color = color_on if unlocked else Color(0.45, 0.45, 0.5, 0.8)
		tree.draw_polyline(PackedVector2Array([p0, Vector2(p0.x, mid), Vector2(p1.x, mid), p1]), c, 3.0)

# Actualiza niveles/equipados sin rearmar
func refresh_nodes() -> void:
	refresh_header()
	for node in _nodes.values():
		node.refresh()
	tree.queue_redraw()

func set_selected(skill_id: String) -> void:
	for id in _nodes:
		_nodes[id].set_selected(id == skill_id)
