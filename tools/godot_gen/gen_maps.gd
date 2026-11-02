extends Node

# Genera los mapas como escenas (.tscn) con TileMapLayer + objetos. El juego después
# solo carga la escena: nada se dibuja por código en tiempo de ejecución.

const T := 16
const TILESET := "res://assets/art/tiles/terrain_tileset.tres"
const OBJ := "res://assets/art/objects/"
const CH := "res://assets/art/characters/"

var W: int
var H: int
var forest := false
var swamp := false
var biome := "town"   # town, forest, swamp, alpine, mine
var terr: Array = []      # [y][x] "g" pasto, "p" camino, "s" piedra, "w" agua
var tall: Array = []      # [y][x] bool pasto alto
var used: Array = []      # [y][x] bool ocupado por un objeto (para no apilar)
var root: Node2D
var objects: Node2D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	_build_town()
	_build_forest()
	_build_swamp()
	_build_paso()
	_build_mines()
	print("GEN MAPS OK")
	get_tree().quit()

# ---------------- utilidades de terreno ----------------
func _init_map(w: int, h: int, is_forest: bool, map_id: String, seed_value: int) -> void:
	W = w
	H = h
	forest = is_forest
	swamp = map_id == "pantano_lodazal"
	biome = {"pantano_lodazal": "swamp", "paso_del_cuervo": "alpine", "minas_hierroviejo": "mine"}.get(map_id, "forest" if is_forest else "town")
	rng.seed = seed_value
	terr = []
	tall = []
	used = []
	for y in H:
		terr.append([])
		tall.append([])
		used.append([])
		for x in W:
			terr[y].append("g")
			tall[y].append(false)
			used[y].append(false)
	root = Node2D.new()
	root.name = map_id.to_pascal_case()
	root.set_script(load("res://scripts/world/MapBase.gd"))
	root.map_id = map_id
	root.map_size = Vector2i(W, H)

func _tset(x: int, y: int, t: String) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		terr[y][x] = t

func _rect(x0: int, y0: int, x1: int, y1: int, t: String) -> void:
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			_tset(x, y, t)

func _hline(x0: int, x1: int, y: int, t: String = "p") -> void:
	for x in range(mini(x0, x1), maxi(x0, x1) + 1):
		_tset(x, y, t)

func _vline(x: int, y0: int, y1: int, t: String = "p") -> void:
	for y in range(mini(y0, y1), maxi(y0, y1) + 1):
		_tset(x, y, t)

func _ellipse(cx: float, cy: float, rx: float, ry: float, t: String) -> void:
	for y in H:
		for x in W:
			if pow((x + 0.5 - cx) / rx, 2) + pow((y + 0.5 - cy) / ry, 2) <= 1.0:
				_tset(x, y, t)

func _tall_rect(x0: int, y0: int, x1: int, y1: int) -> void:
	# bordes irregulares para que no parezca un rectángulo
	for y in range(y0, y1 + 1):
		var cut_l := rng.randi_range(0, 2) if (y == y0 or y == y1 or rng.randf() < 0.35) else 0
		var cut_r := rng.randi_range(0, 2) if (y == y0 or y == y1 or rng.randf() < 0.35) else 0
		for x in range(x0 + cut_l, x1 - cut_r + 1):
			if x >= 0 and y >= 0 and x < W and y < H and terr[y][x] == "g":
				tall[y][x] = true

func _cell(x: int, y: int) -> String:
	return terr[clampi(y, 0, H - 1)][clampi(x, 0, W - 1)]

func _vertex_has(vx: int, vy: int, t: String) -> bool:
	var cells := [_cell(vx - 1, vy - 1), _cell(vx, vy - 1), _cell(vx - 1, vy), _cell(vx, vy)]
	if t == "w":
		return cells.count("w") + cells.count("b") == 4
	return cells.has(t)

func _build_layers() -> void:
	var ts: TileSet = load(TILESET)
	var ground := TileMapLayer.new()
	ground.name = "Ground"
	ground.tile_set = ts
	var detail := TileMapLayer.new()
	detail.name = "Detail"
	detail.tile_set = ts
	var rows := {"p": 2 if forest else 0, "w": 3 if forest else 1, "s": 4}
	if swamp:
		rows = {"p": 6, "w": 7, "s": 4}
	elif biome == "alpine":
		rows = {"p": 9, "w": 10, "s": 4}
	elif biome == "mine":
		rows = {"p": 11, "w": 12, "s": 4}
	for y in H:
		for x in W:
			var chosen := ""
			var mask := 0
			for t in ["w", "s", "p"]:
				var m := 0
				if _vertex_has(x, y, t): m |= 8
				if _vertex_has(x + 1, y, t): m |= 4
				if _vertex_has(x, y + 1, t): m |= 2
				if _vertex_has(x + 1, y + 1, t): m |= 1
				if m != 0:
					chosen = t
					mask = m
					break
			if chosen == "":
				var r := rng.randf()
				var v := 0 if r < 0.95 else (1 if r < 0.99 else 2)
				if swamp:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(v, 8))
				elif biome == "alpine":
					ground.set_cell(Vector2i(x, y), 0, Vector2i(v, 13))
				elif biome == "mine":
					ground.set_cell(Vector2i(x, y), 0, Vector2i(4 + v, 13))
				else:
					ground.set_cell(Vector2i(x, y), 0, Vector2i(v + (4 if forest else 0), 5))
			elif swamp and chosen == "w" and mask == 15 and terr[y][x] == "w" and rng.randf() < 0.03:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(4, 8)) # nenúfar
			else:
				ground.set_cell(Vector2i(x, y), 0, Vector2i(mask, rows[chosen]))
			if tall[y][x]:
				if swamp:
					detail.set_cell(Vector2i(x, y), 0, Vector2i(3, 8))
				elif biome == "alpine":
					detail.set_cell(Vector2i(x, y), 0, Vector2i(3, 13))
				elif biome == "mine":
					detail.set_cell(Vector2i(x, y), 0, Vector2i(7, 13))
				else:
					detail.set_cell(Vector2i(x, y), 0, Vector2i(7 if forest else 3, 5))
			if terr[y][x] == "b":
				detail.set_cell(Vector2i(x, y), 0, Vector2i(5, 8)) # pasarela
	root.add_child(ground)
	root.add_child(detail)

	# Agua y bordes: colisión
	var walls := StaticBody2D.new()
	walls.name = "Walls"
	root.add_child(walls)
	for y in H:
		var x := 0
		while x < W:
			if terr[y][x] == "w":
				var x0 := x
				while x < W and terr[y][x] == "w":
					x += 1
				_wall(walls, Rect2((x0) * T + 3, y * T + 3, (x - x0) * T - 6, T - 6))
			else:
				x += 1
	_wall(walls, Rect2(-T, -T, (W + 2) * T, T))
	_wall(walls, Rect2(-T, H * T, (W + 2) * T, T))
	_wall(walls, Rect2(-T, 0, T, H * T))
	_wall(walls, Rect2(W * T, 0, T, H * T))

	objects = Node2D.new()
	objects.name = "Objects"
	objects.y_sort_enabled = true
	root.add_child(objects)
	var spawns := Node2D.new()
	spawns.name = "Spawns"
	root.add_child(spawns)
	var player: Node = load("res://scenes/characters/player.tscn").instantiate()
	player.name = "Player"
	player.unique_name_in_owner = true
	objects.add_child(player)
	var moco: Node = load("res://scenes/world/moco_follower.tscn").instantiate()
	moco.name = "Moco"
	objects.add_child(moco)
	var ui := CanvasLayer.new()
	ui.name = "UILayer"
	ui.layer = 10
	root.add_child(ui)
	var inv: Node = load("res://scenes/ui/inventory_ui.tscn").instantiate()
	inv.name = "InventoryUI"
	ui.add_child(inv)

func _wall(body: StaticBody2D, r: Rect2) -> void:
	var c := CollisionShape2D.new()
	c.name = "Wall%d" % body.get_child_count()
	var s := RectangleShape2D.new()
	s.size = r.size
	c.shape = s
	c.position = r.position + r.size / 2.0
	body.add_child(c)

# ---------------- objetos ----------------
func _px(cx: float, cy: float) -> Vector2:
	return Vector2(cx * T + T / 2.0, (cy + 1) * T)

# Hay camino, agua o pasarela a menos de `margin` celdas? (para no tapar caminos con árboles)
func _near_path(cx: int, cy: int, margin: int) -> bool:
	for y in range(cy - margin - 2, cy + margin + 1):
		for x in range(cx - margin - 1, cx + margin + 2):
			if x >= 0 and y >= 0 and x < W and y < H and terr[y][x] in ["p", "s", "b", "w"]:
				return true
	return false

func _free(cx: int, cy: int, w := 1, h := 1) -> bool:
	for y in range(cy - h + 1, cy + 1):
		for x in range(cx - w / 2, cx + (w + 1) / 2):
			if x < 0 or y < 0 or x >= W or y >= H or used[y][x] or terr[y][x] != "g" or tall[y][x]:
				return false
	return true

func _mark(cx: int, cy: int, w := 1, h := 1) -> void:
	for y in range(cy - h + 1, cy + 1):
		for x in range(cx - w / 2, cx + (w + 1) / 2):
			if x >= 0 and y >= 0 and x < W and y < H:
				used[y][x] = true

# Sprite apoyado en su base (para el orden por Y) con colisión opcional en el pie
func _prop(name: String, cx: float, cy: float, col := Vector2.ZERO, col_offset := 0.0) -> Node2D:
	var tex: Texture2D = load(OBJ + name + ".png")
	var node: Node2D
	if col != Vector2.ZERO:
		node = StaticBody2D.new()
		var c := CollisionShape2D.new()
		c.name = "Collision"
		var s := RectangleShape2D.new()
		s.size = col
		c.shape = s
		c.position = Vector2(0, -col.y / 2.0 - col_offset)
		node.add_child(c)
	else:
		node = Node2D.new()
	node.name = "%s_%d" % [name.to_pascal_case(), objects.get_child_count()]
	node.position = _px(cx, cy)
	var spr := Sprite2D.new()
	spr.name = "Sprite"
	spr.texture = tex
	spr.centered = false
	spr.offset = Vector2(-tex.get_width() / 2.0, -tex.get_height())
	node.add_child(spr)
	objects.add_child(node)
	_mark(int(cx), int(cy), maxi(1, tex.get_width() / T), 1)
	return node

func _building(name: String, door_x: int, door_y: int) -> void:
	var tex: Texture2D = load(OBJ + name + ".png")
	var wall_h := int(tex.get_height() * 0.5)
	_prop(name, door_x, door_y, Vector2(tex.get_width() - 8, wall_h))
	var wcells := int(ceil(tex.get_width() / float(T)))
	var hcells := int(ceil(tex.get_height() / float(T)))
	_mark(door_x, door_y, wcells + 1, hcells)

func _tree(cx: int, cy: int, kind := "") -> void:
	var name := kind if kind != "" else (("pine" if rng.randf() < 0.6 else "tree") if forest else ("tree" if rng.randf() < 0.7 else "tree2"))
	if swamp and kind == "":
		var r := rng.randf()
		name = "dead_tree" if r < 0.45 else ("dead_tree2" if r < 0.8 else "pine")
	elif biome == "alpine" and kind == "":
		name = "pine_snow" if rng.randf() < 0.75 else "pine"
	elif biome == "mine" and kind == "":
		name = "cave_wall" if rng.randf() < 0.5 else "cave_wall2"
	if name.begins_with("cave_wall") or name.begins_with("cliff"):
		_prop(name, cx, cy, Vector2(30, 14))
		_mark(cx, cy, 2, 2)
		return
	_prop(name, cx, cy, Vector2(10, 6))
	_mark(cx, cy, 2, 2)

func _npc(name: String, frames: String, cx: float, cy: float, props: Dictionary) -> Node:
	var n: Node2D = load("res://scenes/world/npc.tscn").instantiate()
	n.name = name
	n.position = _px(cx, cy)
	n.frames = load(CH + frames) if frames.begins_with("npc_") or frames.begins_with("moco") else load(frames)
	for k in props:
		n.set(k, props[k])
	objects.add_child(n)
	_mark(int(cx), int(cy))
	return n

func _spawn(name: String, cx: float, cy: float) -> void:
	var m := Marker2D.new()
	m.name = name
	m.position = _px(cx, cy) - Vector2(0, 2)
	root.get_node("Spawns").add_child(m)

func _exit(cx: float, cy: float, h_cells: int, target_map: String, target_spawn: String) -> void:
	var e: Area2D = load("res://scenes/world/map_exit.tscn").instantiate()
	e.name = "ExitTo" + target_map.to_pascal_case()
	e.position = Vector2(cx * T + T / 2.0, cy * T + T / 2.0)
	e.target_map = target_map
	e.target_spawn = target_spawn
	root.add_child(e)
	e.size = Vector2(T, h_cells * T)

# Salida en un borde de arriba/abajo (ancha en vez de alta). `lock` = jefe que hay que vencer antes.
func _exit_h(cx: float, cy: float, w_cells: int, target_map: String, target_spawn: String, lock := "", lock_lines := PackedStringArray(), push := Vector2.ZERO) -> Node:
	var e: Area2D = load("res://scenes/world/map_exit.tscn").instantiate()
	e.name = "ExitTo" + target_map.to_pascal_case()
	e.position = Vector2(cx * T + T / 2.0, cy * T + T / 2.0)
	e.target_map = target_map
	e.target_spawn = target_spawn
	e.required_defeated = lock
	e.locked_lines = lock_lines
	e.push = push
	root.add_child(e)
	e.size = Vector2(w_cells * T, T)
	return e

func _moco_trigger(cx: float, cy: float, w_cells: int, h_cells: int, id: String, lines: PackedStringArray) -> void:
	var t: Area2D = load("res://scenes/world/moco_trigger.tscn").instantiate()
	t.name = "MocoTrigger_" + id.to_pascal_case()
	t.position = Vector2(cx * T + T / 2.0, cy * T + T / 2.0)
	t.trigger_id = id
	t.size = Vector2(w_cells * T, h_cells * T)
	t.lines = lines
	root.add_child(t)

func _danger(x0: int, y0: int, x1: int, y1: int, zone_id: String) -> void:
	var a := Area2D.new()
	a.name = "Danger%d" % root.get_child_count()
	a.set_script(load("res://DangerZone.gd"))
	a.zone_id = zone_id
	var c := CollisionShape2D.new()
	c.name = "Shape"
	var s := RectangleShape2D.new()
	s.size = Vector2((x1 - x0 + 1) * T, (y1 - y0 + 1) * T)
	c.shape = s
	c.position = Vector2(x0 * T, y0 * T) + s.size / 2.0
	a.add_child(c)
	root.add_child(a)

# Pocos árboles sueltos, separados entre sí y lejos de los caminos
func _scatter_trees(count: int) -> void:
	var placed := 0
	for i in 600:
		if placed >= count:
			return
		var x := rng.randi_range(4, W - 5)
		var y := rng.randi_range(5, H - 4)
		if _free(x, y, 5, 4) and not _near_path(x, y, 2):
			_tree(x, y)
			_mark(x, y, 5, 4)
			placed += 1

func _scatter(name: String, count: int, col := Vector2.ZERO, tries := 400) -> void:
	var placed := 0
	for i in tries:
		if placed >= count:
			return
		var x := rng.randi_range(3, W - 4)
		var y := rng.randi_range(4, H - 3)
		if _free(x, y, 3, 3) and not _near_path(x, y, 1):
			_prop(name, x, y, col)
			_mark(x, y, 2, 2)
			placed += 1

func _save_map(path: String) -> void:
	_own(root, root)
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else -1
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	print("saved ", path, " nodes=", root.get_child_count())
	root.free()

func _own(owner_node: Node, node: Node) -> void:
	for child in node.get_children():
		child.owner = owner_node
		if child.scene_file_path == "":
			_own(owner_node, child)

# ---------------- Raíz Baja ----------------
func _build_town() -> void:
	_init_map(46, 34, false, "raiz_baja", 101)
	# caminos y plaza
	_hline(2, 45, 17)
	_vline(22, 11, 30)
	_rect(17, 13, 27, 21, "s")
	_vline(12, 16, 17)
	_vline(32, 14, 17)
	_vline(33, 17, 25)
	_vline(11, 17, 27)
	_vline(6, 11, 17)
	_vline(40, 14, 17)
	_hline(22, 26, 29)
	# laguna y estanque
	_ellipse(41.0, 5.5, 4.6, 3.4, "w")
	_ellipse(5.5, 29.0, 3.8, 2.8, "w")
	_build_layers()

	# edificios (celda de la puerta)
	_building("house_tavern", 22, 11)
	_building("house_store", 12, 15)
	_building("house_smithy", 32, 13)
	_building("house_mage", 33, 24)
	_building("house_rogue", 11, 26)
	_building("house_home", 6, 10)
	_building("house_home2", 40, 13)

	# NPCs
	_npc("Bautista", "npc_bautista_frames.tres", 24, 12, {"npc_name": "Bautista", "quest_giver": "bautista", "action": "rest", "rest_cost": 15,
		"lines": PackedStringArray(["Bienvenido a La Raíz Tranquila, la única taberna de Raíz Baja.", "Si venís del bosque hecho puré, una noche acá te deja como nuevo."])})
	_npc("Mirta", "npc_mirta_frames.tres", 14, 16, {"npc_name": "Doña Mirta", "quest_giver": "mirta", "action": "shop", "shop_id": "almacen_mirta", "interact_label": "Comprar"})
	_npc("Orvan", "npc_orvan_frames.tres", 34, 14, {"npc_name": "Maese Orvan", "quest_giver": "orvan", "action": "shop", "shop_id": "forja_orvan", "interact_label": "Comprar"})
	_npc("Fen", "npc_fen_frames.tres", 35, 25, {"npc_name": "Fen", "quest_giver": "fen", "action": "shop", "shop_id": "torre_fen", "interact_label": "Comprar"})
	_npc("Nilo", "npc_nilo_frames.tres", 13, 27, {"npc_name": "Nilo", "quest_giver": "nilo", "action": "shop", "shop_id": "callejon_nilo", "interact_label": "Comprar", "facing": "left"})
	_npc("Guardia", "npc_guardia_frames.tres", 43, 19, {"npc_name": "Guardia", "quest_giver": "guardia", "action": "talk", "facing": "left", "lines": PackedStringArray([
		"Los soldados de la Casa Pura andan revisando aldeas. Buscan 'marginados'.",
		"Vos tenés cara de mozo de cuadra, nada más. ¿No? Bueno."])})
	_npc("Aldeana", "npc_aldeana_frames.tres", 25, 19, {"npc_name": "Aldeana", "action": "talk", "lines": PackedStringArray([
		"Dicen que Maese Orvan era el mejor herrero del reino. Ahora grita de cariño.",
		"Fen vino del Archivo con una mochila llena de varas. Nadie pregunta de dónde las sacó."])})
	_npc("Aldeano", "npc_aldeano_frames.tres", 4, 18, {"npc_name": "Aldeano", "action": "talk", "facing": "right", "lines": PackedStringArray([
		"En el callejón de abajo está Nilo. Vende cosas para los que se mueven rápido... y en silencio.",
		"Equiparte cosas de una rama te ayuda: las armas escalan con fuerza, mente o agilidad."])})

	# decorados
	_prop("well", 19, 15, Vector2(22, 10))
	for p in [Vector2(16, 13), Vector2(28, 13)]:
		_prop("lamp", p.x, p.y, Vector2(6, 4))
	_prop("signpost", 43, 15, Vector2(6, 4))
	for p in [Vector2(15, 8), Vector2(36, 21), Vector2(27, 26)]:
		_prop("bush", p.x, p.y, Vector2(12, 6))
	for p in [Vector2(4, 22), Vector2(31, 6), Vector2(38, 29)]:
		_prop("rock", p.x, p.y, Vector2(12, 6))

	# árboles del borde (con hueco al este para ir al bosque)
	for x in range(0, W, 2):
		_tree(x, 1)
		_tree(x + 1, H - 1)
	for y in range(3, H - 1, 2):
		_tree(0, y)
		if y < 14 or y > 20:
			_tree(W - 1, y)
	for p in [Vector2(3, 6), Vector2(16, 30), Vector2(36, 31), Vector2(30, 4)]:
		if _free(int(p.x), int(p.y), 2, 2):
			_tree(int(p.x), int(p.y))

	_spawn("start", 22, 19)
	_spawn("tavern", 22, 12)
	_spawn("from_forest", 43, 17)
	_exit(45, 17, 5, "bosque_susurrante", "from_town")
	_save_map("res://scenes/maps/raiz_baja.tscn")

# ---------------- Bosque Susurrante ----------------
func _build_forest() -> void:
	_init_map(56, 40, true, "bosque_susurrante", 202)
	# camino serpenteante hasta el claro del Rey Gelatino
	_hline(0, 14, 20)
	_vline(14, 12, 20)
	_hline(14, 30, 12)
	_vline(30, 12, 27)
	_hline(30, 44, 27)
	_vline(44, 9, 27)
	_hline(44, 51, 9)
	_hline(44, 55, 27)
	_ellipse(24.0, 32.0, 5.0, 3.0, "w")
	_ellipse(9.0, 7.0, 3.0, 2.0, "w")
	# pasto alto (acá aparecen enemigos)
	var patches := [[3, 22, 12, 28], [16, 14, 27, 19], [32, 14, 41, 24], [17, 3, 27, 9], [46, 13, 53, 23], [33, 29, 42, 34]]
	for r in patches:
		_tall_rect(r[0], r[1], r[2], r[3])
	_build_layers()
	for r in patches:
		_danger(r[0], r[1], r[2], r[3], "bosque_susurrante")

	# claro del jefe
	for y in range(5, 13):
		for x in range(46, 55):
			used[y][x] = true
	var boss := _npc("ReyGelatino", "res://assets/art/objects/rey_gelatino_frames.tres", 51, 8, {
		"npc_name": "Rey Gelatino", "action": "battle", "enemy_id": "rey_gelatino", "interact_label": "Enfrentar",
		"lines": PackedStringArray([
			"¡¿Un marginado en MI bosque?!",
			"Moco|Hola, Majestad. Lindo día. ¿Esa corona es nueva? Parece de plástico.",
			"¡¿MOCO?! ¡Desterrado! ¡Traidor! ¡Demasiado sólido!",
			"Moco|Prefiero sólido que gelatinoso por dentro. Y por fuera. Y en la personalidad.",
			"¡Cuando termine con tu amigo, te voy a absorber a vos también!",
			"Moco|Dale, que yo hago de público. Ah, y apuntale a la panza: ahí no tiene corona."])})
	boss.sprite_offset = Vector2(0, -12)
	boss.collision_size = Vector2(24, 10)
	_prop("signpost", 42, 9, Vector2(6, 4))
	_prop("signpost", 3, 18, Vector2(6, 4))

	# borde denso
	for x in range(0, W, 2):
		_tree(x, 1)
		_tree(x + 1, H - 1)
	for y in range(3, H - 1, 2):
		if y < 17 or y > 23:
			_tree(0, y)
		if y < 24 or y > 30:
			_tree(W - 1, y)
	# pocos árboles sueltos, alguna piedra, arbusto y tronco
	_scatter_trees(16)
	_scatter("rock", 5, Vector2(12, 6))
	_scatter("bush", 5, Vector2(12, 6))
	_scatter("stump", 2, Vector2(10, 5))
	_scatter("log", 1, Vector2(24, 6))

	_moco_trigger(4, 20, 2, 5, "bosque_entrada", PackedStringArray([
		"Moco|Ah, el Bosque Susurrante. Huele a hongo y a gente que no se baña.",
		"Moco|Los árboles susurran. Mayormente chismes. Dicen que tenés el linaje roto. No les hagas caso. Bueno, un poco sí.",
		"Moco|En el pasto alto salen bichos. Yo me quedo atrás, por estrategia. No por miedo."]))
	_moco_trigger(44, 13, 3, 3, "rey_cerca", PackedStringArray([
		"Moco|Esperá, esperá. ¿Ves esa mancha verde con corona allá arriba?",
		"Moco|Ese es el Rey Gelatino. Mi ex rey. Me echó del reino por ser 'demasiado sólido'.",
		"Moco|Yo le dije que la solidez es una virtud. Me tiró por la ventana. No había ventana. La hizo.",
		"Moco|Si lo vencés, prometo no opinar por un día entero. Mentira. Pero va a ser lindo verlo."]))
	_spawn("start", 2, 20)
	_spawn("from_town", 2, 20)
	_exit(0, 20, 5, "raiz_baja", "from_forest")
	_prop("signpost", 52, 25, Vector2(6, 4))
	_moco_trigger(50, 27, 2, 4, "camino_pantano", PackedStringArray([
		"Moco|Para allá está el Pantano Lodazal. Huele a rana mojada y a decisiones malas.",
		"Moco|Ahí los bichos son más duros. Si todavía no le ganaste al Rey Gelatino, yo lo pensaría dos veces. Bah, tres."]))
	_spawn("from_swamp", 53, 27)
	_exit(55, 27, 5, "pantano_lodazal", "from_forest")
	_save_map("res://scenes/maps/bosque_susurrante.tscn")

# ---------------- Pantano Lodazal ----------------
func _build_swamp() -> void:
	_init_map(50, 38, false, "pantano_lodazal", 303)
	# senderos de barro
	_hline(0, 14, 19)
	_vline(9, 15, 19)
	_vline(14, 8, 19)
	_hline(14, 26, 8)
	_vline(26, 8, 12)
	_vline(24, 0, 8)    # sendero al norte, hacia el Paso del Cuervo
	# lagunas del pantano
	_ellipse(30.0, 20.0, 9.5, 7.0, "w")
	_ellipse(11.0, 31.0, 6.0, 3.5, "w")
	_ellipse(41.0, 6.0, 5.0, 3.0, "w")
	_ellipse(46.0, 33.0, 4.0, 3.0, "w")
	# pasarelas sobre el agua
	_vline(26, 13, 27, "b")
	_hline(27, 39, 20, "b")
	_vline(26, 28, 32)
	_hline(26, 44, 32)
	_vline(44, 21, 32)
	_hline(40, 46, 20)
	# claro de la bruja
	_ellipse(46.0, 19.0, 3.5, 3.0, "p")
	# juncos altos (acá aparecen enemigos)
	var patches := [[2, 22, 8, 27], [16, 11, 22, 16], [29, 2, 35, 6], [33, 28, 41, 31], [2, 2, 10, 7], [16, 20, 20, 30]]
	for r in patches:
		_tall_rect(r[0], r[1], r[2], r[3])
	_build_layers()
	for r in patches:
		_danger(r[0], r[1], r[2], r[3], "pantano_lodazal")

	# casa de Ilse, cerca de la entrada
	_building("house_ilse", 9, 14)
	_npc("Ilse", "npc_ilse_frames.tres", 11, 16, {"npc_name": "Ilse", "action": "talk", "quest_giver": "ilse", "facing": "left",
		"lines": PackedStringArray([
			"Hola. Soy Ilse. Vivo acá desde la Quiebra. No, no duermo. Gracias por preguntar.",
			"El pantano antes era un jardín. Después llegó la Bruja Cenagosa y todo se volvió barro."])})
	_prop("cauldron", 6, 16, Vector2(14, 6))
	_prop("toadstools", 12, 13)

	# la Bruja Cenagosa
	for y in range(15, 23):
		for x in range(42, 50):
			used[y][x] = true
	var witch := _npc("BrujaCenagosa", "res://assets/art/objects/bruja_frames.tres", 46, 19, {
		"npc_name": "Bruja Cenagosa", "action": "battle", "enemy_id": "bruja_cenagosa", "interact_label": "Enfrentar", "facing": "left",
		"lines": PackedStringArray([
			"Vaya, vaya. Un linaje roto chapoteando en mi barro.",
			"Moco|Buenas, señora. Lindo caldero. ¿Eso que hierve es sopa o es el último que vino?",
			"Un slime que habla. Te voy a usar de gelatina para el postre.",
			"Moco|Eso dijo el Rey Gelatino. Ahora es un charco con opiniones.",
			"El fragmento del Cáliz es MÍO. Lo que se rompe, se queda roto.",
			"Moco|Cuidado con sus maldiciones: te bajan el daño. Si tenés con qué limpiarte, usalo."])})
	witch.sprite_offset = Vector2(0, -28)
	witch.collision_size = Vector2(26, 10)
	_prop("cauldron", 44, 18, Vector2(14, 6))
	_prop("toadstools", 48, 21)

	# borde de árboles secos (hueco al oeste para volver al bosque)
	for x in range(0, W, 2):
		if x < 21 or x > 27:
			_tree(x, 1)
		_tree(x + 1, H - 1)
	for y in range(3, H - 1, 2):
		if y < 16 or y > 22:
			_tree(0, y)
		_tree(W - 1, y)
	_scatter_trees(12)
	_scatter("reeds", 5)
	_scatter("toadstools", 3)
	_scatter("rock", 4, Vector2(12, 6))
	_scatter("stump", 2, Vector2(10, 5))

	_moco_trigger(3, 19, 2, 5, "pantano_entrada", PackedStringArray([
		"Moco|El Pantano Lodazal. Acá el barro te llega a las rodillas. A mí me llega a todo.",
		"Moco|En los juncos salen ranas venenosas, mosquitos enormes y espantapájaros que caminan solos.",
		"Moco|Los espantapájaros aguantan los golpes. Con magia se queman lindo. Digo, se derrotan."]))
	_moco_trigger(40, 20, 2, 3, "bruja_cerca", PackedStringArray([
		"Moco|¿Sentís ese olor a caldo de sapo? Es la Bruja Cenagosa.",
		"Moco|Dicen que guarda un fragmento del Cáliz. Y que maldice a todo el que le cae mal. O sea, a todos.",
		"Moco|Llevá pociones. Muchas. Yo llevo opiniones, que pesan menos."]))
	_spawn("start", 2, 19)
	_spawn("from_forest", 2, 19)
	_exit(0, 19, 5, "bosque_susurrante", "from_swamp")
	_spawn("from_paso", 24, 2)
	_exit_h(24, 0, 3, "paso_del_cuervo", "from_swamp", "bruja_cenagosa", PackedStringArray([
		"Moco|Ese sendero sube a la montaña, al Paso del Cuervo.",
		"Moco|Pero con la Bruja suelta a nuestras espaldas, ni loco. Primero ella. Después el frío."]), Vector2(0, 24))
	_save_map("res://scenes/maps/pantano_lodazal.tscn")

# ---------------- Paso del Cuervo (pueblo de montaña) ----------------
func _build_paso() -> void:
	_init_map(46, 34, false, "paso_del_cuervo", 404)
	_vline(23, 8, 33)            # camino principal, de la mina al sur
	_hline(5, 40, 19)            # calle del pueblo
	_vline(14, 16, 19)
	_vline(32, 16, 19)
	_vline(14, 19, 26)
	_vline(32, 19, 26)
	_ellipse(40.0, 29.0, 4.2, 2.6, "w")  # laguna helada
	_build_layers()

	# acantilado al norte, con la boca de la mina en el medio
	for x in range(0, W, 2):
		for cy in [3, 6]:
			if x < 19 or x > 27 or cy == 3:
				_tree(x, cy, "cliff" if (x / 2 + cy) % 2 == 0 else "cliff2")
	_prop("mine_entrance", 23, 7)
	_mark(23, 7, 6, 5)
	_building("house_posada", 14, 15)
	_building("house_fragua", 32, 15)
	_building("house_buhonero", 14, 25)
	_building("house_tadeo", 32, 25)
	_building("house_paso", 40, 13)
	_prop("tent", 7, 23, Vector2(34, 10))
	_prop("campfire", 10, 24, Vector2(12, 6))
	_prop("signpost", 25, 30, Vector2(6, 4))
	_prop("well", 20, 16, Vector2(22, 10))

	_npc("Tora", "npc_tora_frames.tres", 16, 16, {"npc_name": "Tora", "action": "rest", "rest_cost": 40, "quest_giver": "tora",
		"lines": PackedStringArray(["Bienvenido a El Cuervo Dormido. Acá hace frío, pero la sopa quema.",
			"Desde que llegó la Casa Pura, la mitad del pueblo trabaja en la mina. La otra mitad llora."])})
	_npc("Brida", "npc_brida_frames.tres", 34, 16, {"npc_name": "Brida", "action": "shop", "shop_id": "fragua_brida", "interact_label": "Comprar", "quest_giver": "brida"})
	_npc("Gaspar", "npc_gaspar_frames.tres", 16, 26, {"npc_name": "Gaspar", "action": "shop", "shop_id": "buhonero_gaspar", "interact_label": "Comprar"})
	_npc("Tadeo", "npc_tadeo_frames.tres", 30, 26, {"npc_name": "Abuelo Tadeo", "action": "talk", "quest_giver": "tadeo", "facing": "right",
		"lines": PackedStringArray(["Cuarenta años picando piedra en Hierroviejo. Nunca vi tanta crueldad como la de Brunn.",
			"Mi nieto Nico tiene el don. Por eso se lo llevaron. Dicen que los Marginados encuentran fragmentos."])})
	_npc("Lina", "npc_lina_frames.tres", 10, 22, {"npc_name": "Lina", "action": "talk", "quest_giver": "lina", "facing": "right",
		"lines": PackedStringArray(["Me escapé de la mina por un conducto de aire. Todavía tengo carbón en las orejas.",
			"Los guardias de la Casa Pura llevan una insignia con el Cáliz. Como si fuera suyo."])})

	for p in [Vector2(3, 10), Vector2(6, 30), Vector2(18, 31), Vector2(42, 8), Vector2(43, 22), Vector2(28, 31)]:
		if _free(int(p.x), int(p.y), 2, 2):
			_tree(int(p.x), int(p.y))
	for p in [Vector2(9, 12), Vector2(37, 22), Vector2(29, 10)]:
		_prop("boulder", p.x, p.y, Vector2(22, 8))
	# bordes con pinos (abierto al sur para volver al pantano)
	for y in range(6, H - 1, 2):
		_tree(0, y)
		_tree(W - 1, y)
	for x in range(0, W, 2):
		if x < 20 or x > 26:
			_tree(x, H - 1)

	_moco_trigger(23, 29, 3, 2, "paso_entrada", PackedStringArray([
		"Moco|El Paso del Cuervo. Hace tanto frío que me estoy volviendo sólido. El Rey estaría orgulloso. No.",
		"Moco|¿Ves la boca de la mina, arriba? Ahí la Casa Pura tiene a los Marginados picando piedra.",
		"Moco|Hablá con la gente. Si alguien tiene un ! en la cabeza, tiene trabajo para vos."]))
	_spawn("start", 23, 31)
	_spawn("from_swamp", 23, 31)
	_spawn("from_mina", 23, 9)
	_exit_h(23, 33, 5, "pantano_lodazal", "from_paso")
	_exit_h(23, 7, 2, "minas_hierroviejo", "from_paso")
	_save_map("res://scenes/maps/paso_del_cuervo.tscn")

# ---------------- Minas de Hierroviejo ----------------
func _build_mines() -> void:
	_init_map(52, 36, false, "minas_hierroviejo", 505)
	_vline(25, 26, 35)
	_hline(8, 25, 26)
	_vline(8, 10, 26)
	_hline(8, 40, 10)
	_vline(40, 10, 27)
	_ellipse(24.0, 18.0, 9.0, 3.6, "w")   # abismo
	_hline(14, 34, 18, "b")               # puente de madera sobre el abismo
	_hline(8, 13, 18)
	_hline(35, 40, 18)
	_ellipse(45.0, 28.0, 5.5, 4.0, "p")   # sala del capataz
	_hline(40, 44, 27)
	var patches := [[11, 28, 21, 33], [11, 12, 21, 15], [28, 3, 37, 7], [42, 12, 49, 18], [2, 14, 6, 23], [28, 21, 37, 25]]
	for r in patches:
		_tall_rect(r[0], r[1], r[2], r[3])
	_build_layers()
	for r in patches:
		_danger(r[0], r[1], r[2], r[3], "minas_hierroviejo")
	var dark := CanvasModulate.new()
	dark.name = "Darkness"
	dark.color = Color(0.74, 0.71, 0.84)
	root.add_child(dark)

	# el Capataz Brunn
	for y in range(23, 33):
		for x in range(40, 51):
			used[y][x] = true
	var boss := _npc("CapatazBrunn", "res://assets/art/objects/brunn_frames.tres", 46, 27, {
		"npc_name": "Capataz Brunn", "action": "battle", "enemy_id": "capataz_brunn", "interact_label": "Enfrentar", "facing": "left",
		"lines": PackedStringArray([
			"¿Y vos quién sos? ¿Un minero nuevo? Tenés cara de picar poco.",
			"Moco|Es el que le ganó al Rey Gelatino y a la Bruja. Vos sos el tercero de la lista. Por orden de feos.",
			"¡Un slime que habla! Lo voy a vender como lámpara.",
			"Ah, ya entiendo. Sos un Marginado con un fragmento encima. El Duque Varek paga bien por esos.",
			"Moco|Cuidado: pega dos latigazos por turno. Si podés, defendete o curate seguido."])})
	boss.sprite_offset = Vector2(0, -29)
	boss.collision_size = Vector2(28, 10)
	_prop("chains", 49, 25)
	_npc("Nico", "npc_nico_frames.tres", 48, 30, {"npc_name": "Nico", "action": "talk", "facing": "left", "show_after_defeated": "capataz_brunn",
		"lines": PackedStringArray([
			"¡Me salvaste! Soy Nico, el nieto de Tadeo. Brunn nos hacía buscar fragmentos con las manos.",
			"Los demás mineros ya están saliendo. Decile a mi abuelo que estoy bien. Bueno, con hambre, pero bien."])})

	# objetos de mina: pocos
	_prop("support_beam", 25, 31)
	_prop("support_beam", 8, 14)
	_prop("mine_cart", 22, 27, Vector2(22, 8))
	_prop("mine_cart", 38, 9, Vector2(22, 8))
	for p in [Vector2(5, 30), Vector2(44, 6), Vector2(17, 23)]:
		_prop("crystal", p.x, p.y, Vector2(14, 6))
	for p in [Vector2(31, 30), Vector2(13, 7)]:
		_prop("ore_rock", p.x, p.y, Vector2(16, 6))
	for p in [Vector2(24, 25), Vector2(9, 9), Vector2(39, 11), Vector2(42, 26)]:
		_prop("lantern", p.x, p.y)
	# paredes de roca alrededor y algunas columnas sueltas
	for x in range(0, W, 2):
		_tree(x, 1)
		if x < 22 or x > 28:
			_tree(x, H - 1)
	for y in range(3, H - 1, 2):
		_tree(0, y)
		_tree(W - 1, y)
	_scatter_trees(8)
	_scatter("stalagmite", 4, Vector2(10, 6))

	_moco_trigger(25, 31, 3, 2, "mina_entrada", PackedStringArray([
		"Moco|Las Minas de Hierroviejo. Oscuro, húmedo y con eco. Eco. Eco. Me encanta.",
		"Moco|En los escombros salen murciélagos, gólems y guardias de la Casa Pura.",
		"Moco|Los gólems son de hierro: los golpes les hacen poco. La magia, en cambio, les hace cosquillas de las malas."]))
	_moco_trigger(40, 21, 2, 3, "brunn_cerca", PackedStringArray([
		"Moco|Shh. ¿Oís eso? Latigazos. Y alguien que llora.",
		"Moco|Ahí abajo está el capataz. Brunn. Un noble menor de la Casa Pura con complejo de grande.",
		"Moco|Si lo vencés, liberamos a los mineros. Y conseguimos otro fragmento. Doble premio."]))
	_spawn("start", 25, 33)
	_spawn("from_paso", 25, 33)
	_exit_h(25, 35, 3, "paso_del_cuervo", "from_mina")
	_save_map("res://scenes/maps/minas_hierroviejo.tscn")
