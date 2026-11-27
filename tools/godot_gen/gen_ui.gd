extends Node

# Genera las escenas de UI y de mundo base (editables en el editor).

func _ready() -> void:
	_shop_row()
	_dialog_box()
	_shop_ui()
	_title_menu()
	_intro()
	_player()
	_npc()
	_map_exit()
	print("GEN UI OK")
	get_tree().quit()

# ---------- helpers ----------
func _own(root: Node, node: Node = null) -> void:
	if node == null:
		node = root
	for child in node.get_children():
		if child.owner == null:
			child.owner = root
		if child.scene_file_path == "":
			_own(root, child)

func _save(root: Node, path: String) -> void:
	_own(root)
	var packed := PackedScene.new()
	assert(packed.pack(root) == OK)
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else -1
	assert(ResourceSaver.save(packed, path) == OK)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	print("saved ", path)
	root.free()

func _u(n: Node) -> Node:
	n.unique_name_in_owner = true
	return n

func _label(name: String, text: String, variation: StringName = &"", size: int = 0) -> Label:
	var l := Label.new()
	l.name = name
	l.text = text
	l.theme_type_variation = variation
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
	return l

func _button(name: String, text: String, variation: StringName, min_size := Vector2(0, 52), font := 0) -> Button:
	var b := Button.new()
	b.name = name
	b.text = text
	b.theme_type_variation = variation
	b.custom_minimum_size = min_size
	if font > 0:
		b.add_theme_font_size_override("font_size", font)
	return b

func _vbox(name: String, sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = name
	v.add_theme_constant_override("separation", sep)
	return v

func _hbox(name: String, sep := 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.name = name
	h.add_theme_constant_override("separation", sep)
	return h

func _margin(name: String, m: int) -> MarginContainer:
	var c := MarginContainer.new()
	c.name = name
	for side in ["left", "right", "top", "bottom"]:
		c.add_theme_constant_override("margin_" + side, m)
	return c

func _full(c: Control, l := 0.0, t := 0.0, r := 0.0, b := 0.0) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = -r
	c.offset_bottom = -b
	return c

func _spacer() -> Control:
	var s := Control.new()
	s.name = "Spacer"
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return s

# ---------- componentes ----------
func _shop_row() -> void:
	var btn := Button.new()
	btn.name = "ShopRow"
	btn.custom_minimum_size = Vector2(0, 60)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.theme_type_variation = &"BtnItem"
	btn.set_script(load("res://scripts/ui/components/ShopRow.gd"))
	var margin := _margin("Margin", 8)
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)
	var h := _hbox("HBox", 10)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(h)
	var icon := TextureRect.new()
	icon.name = "ItemIcon"
	icon.custom_minimum_size = Vector2(40, 40)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_u(icon))
	var texts := _vbox("Texts", 0)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texts.alignment = BoxContainer.ALIGNMENT_CENTER
	texts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(texts)
	for l in [_label("ItemName", "Objeto", &"", 16), _label("DetailLabel", "", &"LabelSoft", 12)]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		texts.add_child(_u(l))
	var price := _label("PriceLabel", "0 oro", &"LabelGold", 16)
	price.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(_u(price))
	var frame := Panel.new()
	frame.name = "SelectedFrame"
	frame.visible = false
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.theme_type_variation = &"PanelFrameSelected"
	btn.add_child(_u(frame))
	_save(btn, "res://scenes/ui/components/shop_row.tscn")

# ---------- diálogo ----------
func _dialog_box() -> void:
	var layer := CanvasLayer.new()
	layer.name = "DialogBox"
	layer.layer = 50
	layer.set_script(load("res://scripts/ui/DialogBox.gd"))
	var root := _full(Control.new())
	root.name = "Root"
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(_u(root))
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.theme_type_variation = &"PanelMain"
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 60
	panel.offset_right = -60
	panel.offset_top = -220
	panel.offset_bottom = -24
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var margin := _margin("Margin", 10)
	panel.add_child(margin)
	var v := _vbox("VBox", 6)
	margin.add_child(v)
	v.add_child(_u(_label("NameLabel", "Nombre", &"LabelGold", 22)))
	var text := _label("TextLabel", "Texto", &"", 22)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_u(text))
	var choices := _vbox("Choices", 6)
	choices.visible = false
	v.add_child(_u(choices))
	var hint := _label("HintLabel", "Tocá para seguir  ▸", &"LabelSoft", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_u(hint))
	_save(layer, "res://scenes/ui/dialog_box.tscn")

# ---------- tienda ----------
func _shop_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ShopUI"
	layer.layer = 40
	layer.set_script(load("res://scripts/ui/ShopUI.gd"))
	var root := _full(Control.new())
	root.name = "Root"
	layer.add_child(_u(root))
	var dim := _full(ColorRect.new())
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.55)
	root.add_child(dim)
	var panel := _full(PanelContainer.new(), 40, 30, 40, 30)
	panel.name = "Panel"
	panel.theme_type_variation = &"PanelMain"
	root.add_child(panel)
	var margin := _margin("Margin", 8)
	panel.add_child(margin)
	var v := _vbox("VBox", 10)
	margin.add_child(v)

	var header := _hbox("Header", 12)
	v.add_child(header)
	var titles := _vbox("Titles", 0)
	header.add_child(titles)
	titles.add_child(_u(_label("TitleLabel", "Tienda", &"LabelTitle")))
	titles.add_child(_u(_label("KeeperLabel", "Atiende", &"LabelSoft", 14)))
	header.add_child(_spacer())
	var gold := _label("GoldLabel", "0 oro", &"LabelGold", 22)
	gold.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(_u(gold))
	header.add_child(_u(_button("BtnClose", "X", &"BtnFlee", Vector2(56, 48), 20)))

	var tabs := _hbox("Tabs", 8)
	v.add_child(tabs)
	tabs.add_child(_u(_button("BtnBuyTab", "Comprar", &"BtnSave", Vector2(160, 46), 18)))
	tabs.add_child(_u(_button("BtnSellTab", "Vender", &"BtnItem", Vector2(160, 46), 18)))

	var body := _hbox("Body", 12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(body)
	var left := PanelContainer.new()
	left.name = "ListCard"
	left.theme_type_variation = &"PanelCard"
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 1.4
	body.add_child(left)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	var list := _vbox("List", 6)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_u(list))

	var right := PanelContainer.new()
	right.name = "DetailsCard"
	right.theme_type_variation = &"PanelDetails"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(right)
	var dv := _vbox("VBox", 8)
	right.add_child(dv)
	dv.add_child(_u(_label("ItemName", "", &"LabelGold", 20)))
	var desc := _label("ItemDesc", "", &"", 16)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_u(desc))
	var msg := _label("MessageLabel", "", &"LabelOk", 15)
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(_u(msg))
	dv.add_child(_u(_button("BtnAction", "Comprar", &"BtnSave", Vector2(0, 56), 18)))
	_save(layer, "res://scenes/ui/shop_ui.tscn")

# ---------- menú principal ----------
func _title_menu() -> void:
	var root := _full(Control.new())
	root.name = "TitleMenu"
	root.set_script(load("res://scripts/ui/TitleMenu.gd"))
	var bg := _full(TextureRect.new())
	bg.name = "Background"
	bg.texture = load("res://assets/art/ui/title_bg.png")
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# animación del título (rayo + logo), cuadros generados por tools/art/titulo.py
	bg.set_script(load("res://scripts/ui/SheetAnimation.gd"))
	bg.set("intro_sheet", load("res://assets/art/ui/title_intro.png"))
	bg.set("intro_frames", 58)
	bg.set("intro_columns", 8)
	bg.set("loop_sheet", load("res://assets/art/ui/title_loop.png"))
	bg.set("loop_frames", 36)
	bg.set("loop_columns", 6)
	root.add_child(bg)
	# velo que oscurece la zona de los botones pero no el logo
	var dim := _full(TextureRect.new())
	dim.name = "Dim"
	dim.texture = load("res://assets/art/ui/title_dim.png")
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)

	var center := _full(VBoxContainer.new(), 0, 150, 0, 30)
	center.name = "Center"
	center.alignment = BoxContainer.ALIGNMENT_BEGIN
	center.add_theme_constant_override("separation", 6)
	root.add_child(center)
	var title := _label("Title", "Linaje Roto", &"LabelGameTitle")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = Color(1, 1, 1, 0)  # el logo está dibujado en el fondo; el Label solo guarda el lugar
	center.add_child(title)
	var sub := _label("Subtitle", "Un linaje roto puede aprenderlo todo", &"LabelSubtitle", 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(sub)
	var gap := Control.new()
	gap.name = "Gap"
	gap.custom_minimum_size = Vector2(0, 24)
	center.add_child(gap)

	var holder := CenterContainer.new()
	holder.name = "Holder"
	center.add_child(holder)
	var main_box := _vbox("MainBox", 12)
	main_box.custom_minimum_size = Vector2(380, 0)
	holder.add_child(_u(main_box))
	main_box.add_child(_u(_button("BtnNew", "Nueva partida", &"BtnGold", Vector2(380, 60), 22)))
	main_box.add_child(_u(_button("BtnContinue", "Continuar", &"BtnSave", Vector2(380, 60), 22)))
	var info := _label("SaveInfo", "", &"LabelSoft", 14)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_box.add_child(_u(info))
	main_box.add_child(_u(_button("BtnOptions", "Opciones", &"BtnItem", Vector2(380, 56), 20)))
	main_box.add_child(_u(_button("BtnQuit", "Salir", &"BtnFlee", Vector2(380, 56), 20)))

	var options := PanelContainer.new()
	options.name = "OptionsPanel"
	options.theme_type_variation = &"PanelMain"
	options.custom_minimum_size = Vector2(520, 0)
	holder.add_child(_u(options))
	var ov := _vbox("VBox", 12)
	options.add_child(ov)
	ov.add_child(_label("OptionsTitle", "Opciones", &"LabelTitle"))
	for spec in [["Música", "slider"], ["Efectos", "slider"], ["Pantalla completa", "check"], ["Velocidad del texto", "option"]]:
		var row := _hbox("Row" + str(spec[0]).replace(" ", ""), 12)
		ov.add_child(row)
		var l := _label("Label", spec[0], &"", 18)
		l.custom_minimum_size = Vector2(220, 0)
		row.add_child(l)
		var control: Control
		match spec[1]:
			"slider":
				var s := HSlider.new()
				s.value = 80
				s.editable = false
				control = s
			"check":
				var c := CheckButton.new()
				c.disabled = true
				control = c
			_:
				var o := OptionButton.new()
				o.add_item("Normal")
				o.disabled = true
				control = o
		control.name = "Control"
		control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(control)
	var soon := _label("Soon", "Próximamente: todavía no se puede cambiar nada.", &"LabelSoft", 15)
	soon.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ov.add_child(soon)
	ov.add_child(_u(_button("BtnOptionsBack", "Volver", &"BtnSave", Vector2(0, 52), 20)))

	var confirm := ConfirmationDialog.new()
	confirm.name = "ConfirmNew"
	confirm.title = "Nueva partida"
	confirm.dialog_text = "Ya tenés una partida guardada.\nSi empezás de nuevo se borra todo tu progreso.\n¿Seguro?"
	confirm.ok_button_text = "Empezar de nuevo"
	confirm.cancel_button_text = "Cancelar"
	root.add_child(_u(confirm))
	_save(root, "res://scenes/ui/title_menu.tscn")

# ---------- intro ----------
func _intro() -> void:
	var root := _full(Control.new())
	root.name = "Intro"
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.set_script(load("res://scripts/ui/Intro.gd"))
	var bg := _full(ColorRect.new())
	bg.name = "Black"
	bg.color = Color(0.03, 0.02, 0.06)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var pic := _full(TextureRect.new(), 140, 24, 140, 200)
	pic.name = "Picture"
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_script(load("res://scripts/ui/SheetAnimation.gd"))  # viñetas animadas (hojas *_anim.png)
	root.add_child(_u(pic))
	var panel := PanelContainer.new()
	panel.name = "TextPanel"
	panel.theme_type_variation = &"PanelMain"
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 140
	panel.offset_right = -140
	panel.offset_top = -180
	panel.offset_bottom = -20
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var v := _vbox("VBox", 6)
	panel.add_child(v)
	var text := _label("TextLabel", "", &"", 23)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_u(text))
	var hint := _label("HintLabel", "Tocá para seguir  ▸", &"LabelSoft", 14)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_u(hint))
	var skip := _button("BtnSkip", "Saltar  ▸▸", &"BtnItem", Vector2(150, 48), 18)
	skip.anchor_left = 1.0
	skip.anchor_right = 1.0
	skip.offset_left = -174
	skip.offset_right = -24
	skip.offset_top = 20
	skip.offset_bottom = 68
	root.add_child(_u(skip))
	_save(root, "res://scenes/ui/intro.tscn")

# ---------- jugador ----------
func _player() -> void:
	var p := CharacterBody2D.new()
	p.name = "Player"
	p.set_script(load("res://scripts/Player.gd"))
	p.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load("res://assets/art/characters/player_frames.tres")
	spr.animation = &"idle_down"
	spr.offset = Vector2(0, -12)
	p.add_child(spr)
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(10, 6)
	col.shape = shape
	col.position = Vector2(0, -3)
	p.add_child(col)
	var cam := Camera2D.new()
	cam.name = "Camera2D"
	cam.zoom = Vector2(3, 3)
	cam.position = Vector2(0, -8)
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 8.0
	p.add_child(cam)

	var hud := CanvasLayer.new()
	hud.name = "PlayerHUD"
	hud.layer = 5
	p.add_child(hud)
	var info := PanelContainer.new()
	info.name = "InfoPanel"
	info.theme_type_variation = &"PanelHUD"
	info.offset_left = 16
	info.offset_top = 16
	info.custom_minimum_size = Vector2(300, 0)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(info)
	var iv := _vbox("VBox", 4)
	info.add_child(iv)
	iv.add_child(_u(_label("InfoLabel", "Nv 1 · Marginado", &"", 16)))
	var bar: Node = load("res://scenes/ui/components/resource_bar.tscn").instantiate()
	bar.name = "HPBar"
	bar.label_text = "Vida"
	bar.bar_style = &"BarHP"
	iv.add_child(_u(bar))
	iv.add_child(_u(_label("GoldLabel", "0 oro", &"LabelGold", 16)))

	var actions := _vbox("ActionButtons", 10)
	actions.anchor_left = 1.0
	actions.anchor_right = 1.0
	actions.offset_left = -172
	actions.offset_right = -20
	actions.offset_top = 20
	hud.add_child(actions)
	actions.add_child(_u(_button("BtnOpenInventory", "Inventario", &"BtnInventory", Vector2(148, 64), 18)))
	actions.add_child(_u(_button("BtnSaveGame", "Guardar", &"BtnSave", Vector2(148, 64), 18)))

	var talk := _button("BtnInteract", "Hablar", &"BtnGold", Vector2(220, 64), 20)
	talk.anchor_left = 0.5
	talk.anchor_right = 0.5
	talk.anchor_top = 1.0
	talk.anchor_bottom = 1.0
	talk.offset_left = -110
	talk.offset_right = 110
	talk.offset_top = -96
	talk.offset_bottom = -32
	hud.add_child(_u(talk))

	var toast := _label("ToastLabel", "", &"LabelGold", 26)
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.offset_left = -300
	toast.offset_right = 300
	toast.offset_top = 24
	toast.offset_bottom = 64
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_constant_override("outline_size", 6)
	toast.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_u(toast))
	_save(p, "res://scenes/characters/player.tscn")

func _npc() -> void:
	var n := StaticBody2D.new()
	n.name = "NPC"
	n.set_script(load("res://scripts/world/NPC.gd"))
	var spr := AnimatedSprite2D.new()
	spr.name = "AnimatedSprite2D"
	spr.sprite_frames = load("res://assets/art/characters/npc_aldeano_frames.tres")
	spr.animation = &"idle_down"
	spr.offset = Vector2(0, -12)
	n.add_child(spr)
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(12, 8)
	col.shape = shape
	col.position = Vector2(0, -3)
	n.add_child(col)
	_save(n, "res://scenes/world/npc.tscn")

func _map_exit() -> void:
	var a := Area2D.new()
	a.name = "MapExit"
	a.set_script(load("res://scripts/world/MapExit.gd"))
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(16, 48)
	col.shape = shape
	a.add_child(col)
	_save(a, "res://scenes/world/map_exit.tscn")
