extends CanvasLayer

## Menú único del personaje. El layout vive en inventory_ui.tscn; este script carga los datos.
##   Pestañas: Personaje (stats + mochila) · Equipo · Habilidades · Evolución · Bestiario · Misiones · Tutoriales · Viajes

enum Tab { PERSONAJE, EQUIPO, HABILIDADES, EVOLUCION, BESTIARIO, MISIONES, TUTORIALES, VIAJES, LOGROS }
const TAB_TITLES: Array[String] = ["Personaje", "Equipo", "Habilidades", "Evolución", "Bestiario", "Misiones", "Tutoriales", "Viajes", "Logros"]

const ITEM_SLOT := preload("res://scenes/ui/components/item_slot.tscn")

@onready var root: Control = %Root
@onready var panel: PanelContainer = %Panel
@onready var btn_close: Button = %BtnClose
@onready var level_label: Label = %LevelLabel
@onready var points_label: Label = %PointsLabel
@onready var xp_bar: ProgressBar = %XPBar
@onready var hp_bar = %HPBar
@onready var mp_bar = %MPBar
@onready var tp_bar = %TPBar
@onready var stat_rows: Array = [%StatFuerza, %StatMente, %StatAgilidad]
@onready var attack_value: Label = %AttackValue
@onready var defense_value: Label = %DefenseValue
@onready var evasion_value: Label = %EvasionValue
@onready var crit_value: Label = %CritValue
@onready var passives_title: Label = %PassivesTitle
@onready var passives_box: VBoxContainer = %PassivesBox
@onready var items_title: Label = %ItemsTitle
@onready var item_grid: GridContainer = %ItemGrid
@onready var item_name: Label = %ItemName
@onready var item_desc: Label = %ItemDesc
@onready var btn_use: Button = %BtnUse
@onready var tabs: TabContainer = %Tabs
@onready var evolution_panel = %Evolucion
@onready var attributes_title: Label = $Root/Panel/VBox/Tabs/Personaje/CharacterCard/VBox/AttributesTitle
@onready var tutorial_list: VBoxContainer = %TutorialList

var selected_index: int = -1
var _slots: Array = []
var travel_list: VBoxContainer
var logros_list: VBoxContainer

func _ready() -> void:
	add_to_group("inventory_ui")
	root.visible = false
	btn_close.pressed.connect(_close)
	btn_use.pressed.connect(_on_use_pressed)
	_build_travel_tab()
	logros_list = _build_list_tab("Logros")
	for i in TAB_TITLES.size():
		tabs.set_tab_title(i, TAB_TITLES[i])
	evolution_panel.evolved.connect(func(_id): update_ui())

	# Las casillas se crean una sola vez; después solo se actualizan
	for i in InventoryManager.max_slots:
		var slot := ITEM_SLOT.instantiate()
		item_grid.add_child(slot)
		slot.item_pressed.connect(_select_item)
		_slots.append(slot)

	CharacterStats.stats_changed.connect(update_ui)
	CharacterStats.tp_changed.connect(func(_tp): update_ui())
	CharacterStats.gear_changed.connect(update_ui)
	CharacterStats.gold_changed.connect(func(_g): update_ui())
	InventoryManager.inventory_updated.connect(update_ui)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_inventory") or (root.visible and event.is_action_pressed("ui_cancel")):
		toggle_menu()
		get_viewport().set_input_as_handled()

# --- API pública ---
func toggle_menu() -> void:
	if root.visible:
		_close()
	else:
		_open()

# Abre el menú directo en una pestaña (ej. open_tab(Tab.HABILIDADES))
func open_tab(tab: int) -> void:
	if not root.visible:
		_open()
	tabs.current_tab = tab

func _open() -> void:
	AudioManager.play_sfx("ui_open")
	selected_index = -1
	evolution_panel.hide_message()
	update_ui()
	root.visible = true
	get_tree().paused = true
	get_tree().call_group("player", "set_hud_visible", false)
	root.modulate.a = 0.0
	panel.pivot_offset = panel.size / 2.0
	panel.scale = Vector2(0.92, 0.92)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(root, "modulate:a", 1.0, 0.15)
	tween.tween_property(panel, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _close() -> void:
	AudioManager.play_sfx("ui_close")
	root.visible = false
	get_tree().paused = false
	get_tree().call_group("player", "set_hud_visible", true)

func update_ui() -> void:
	if not is_node_ready():
		return
	_refresh_tutorials()
	_refresh_travel()
	_refresh_logros()
	_refresh_character()
	_refresh_items()
	_refresh_details()

# --- Viajes: volver a cualquier lugar donde ya estuviste ---
func _build_travel_tab() -> void:
	var scroll := ScrollContainer.new()
	scroll.name = "Viajes"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	travel_list = VBoxContainer.new()
	travel_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	travel_list.add_theme_constant_override("separation", 10)
	scroll.add_child(travel_list)

func _refresh_travel() -> void:
	for c in travel_list.get_children():
		c.queue_free()
	var intro := Label.new()
	intro.text = "Viajá al instante a cualquier lugar donde ya estuviste. Aparecés en la entrada."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.theme_type_variation = &"LabelSoft"
	travel_list.add_child(intro)
	var visited := CharacterStats.get_visited()
	for map_id in GameFlow.MAPS:
		if not visited.has(map_id):
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 64)
		b.add_theme_font_size_override("font_size", 24)
		var here: bool = map_id == GameFlow.current_map
		b.text = str(GameFlow.MAPS[map_id]["name"]) + ("   (estás acá)" if here else "")
		b.disabled = here
		b.theme_type_variation = &"BtnSave"
		b.pressed.connect(_travel.bind(map_id))
		travel_list.add_child(b)
	var hint := Label.new()
	hint.text = "Los lugares nuevos aparecen acá apenas entrás."
	hint.theme_type_variation = &"LabelSoft"
	travel_list.add_child(hint)

func _travel(map_id: String) -> void:
	AudioManager.play_sfx("map_enter")
	_close()
	GameFlow.go_to_map(map_id, "start")

func _build_list_tab(tab_name: String) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.name = tab_name
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	return list

# --- Logros ---
func _refresh_logros() -> void:
	for c in logros_list.get_children():
		c.queue_free()
	var done := Logros.unlocked_list()
	var head := Label.new()
	head.text = "Logros: %d de %d. Cada uno da oro la primera vez.%s" % [done.size(), Logros.DEFS.size(),
		("   ·   Nueva partida+ %d" % GameFlow.ng_plus_level()) if GameFlow.ng_plus_level() > 0 else ""]
	head.theme_type_variation = &"LabelGold"
	logros_list.add_child(head)
	for id in Logros.DEFS:
		var d: Array = Logros.DEFS[id]
		var got: bool = done.has(id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var mark := Label.new()
		mark.text = "Hecho" if got else "-"
		mark.custom_minimum_size = Vector2(70, 0)
		mark.theme_type_variation = &"LabelGold" if got else &"LabelSoft"
		row.add_child(mark)
		var txt := Label.new()
		txt.text = "%s  ·  %s" % [d[0], d[1]]
		txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not got:
			txt.theme_type_variation = &"LabelSoft"
		row.add_child(txt)
		var gold := Label.new()
		gold.text = "%d oro" % int(d[2])
		gold.theme_type_variation = &"LabelSoft"
		row.add_child(gold)
		logros_list.add_child(row)

# --- Tutoriales: todos los textos para releer cuando quieras ---
func _refresh_tutorials() -> void:
	if tutorial_list.get_child_count() > 0:
		return
	for id in TutorialManager.ORDER:
		var data: Array = TutorialManager.TUTORIALS.get(id, [])
		if data.is_empty():
			continue
		var title := Label.new()
		title.text = str(data[0])
		title.theme_type_variation = &"LabelGold"
		tutorial_list.add_child(title)
		var body := Label.new()
		body.text = str(data[1])
		body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.custom_minimum_size = Vector2(300, 0)
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tutorial_list.add_child(body)
		tutorial_list.add_child(HSeparator.new())

# --- Personaje ---
func _refresh_character() -> void:
	var cs := CharacterStats
	level_label.text = "Nivel %d  ·  %s  ·  %d oro" % [cs.level, cs.get_class_name(), cs.gold] \
		+ ("  ·  NP+%d" % GameFlow.ng_plus_level() if GameFlow.ng_plus_level() > 0 else "")
	# Los puntos para repartir se ven arriba de los atributos (donde se usan); acá, la experiencia
	points_label.text = "XP %d / %d" % [cs.current_xp, cs.xp_to_next_level]
	if cs.stat_points > 0:
		attributes_title.text = "Atributos  ·  ¡%d %s para repartir! Tocá +" % [cs.stat_points, "punto" if cs.stat_points == 1 else "puntos"]
		attributes_title.theme_type_variation = &"LabelGold"
	else:
		attributes_title.text = "Atributos"
		attributes_title.theme_type_variation = &"LabelSoft"
	xp_bar.max_value = cs.xp_to_next_level
	xp_bar.value = cs.current_xp
	xp_bar.tooltip_text = "%d / %d XP" % [cs.current_xp, cs.xp_to_next_level]

	hp_bar.set_value(cs.current_hp, cs.get_max_hp())
	mp_bar.set_value(cs.current_mp, cs.get_max_mp())
	tp_bar.set_value(cs.current_tp, cs.MAX_TP)
	for row in stat_rows:
		row.refresh()

	attack_value.text = str(cs.get_attack())
	defense_value.text = str(cs.get_defense())
	evasion_value.text = "%.1f%%" % cs.get_evasion()
	crit_value.text = "%.1f%%" % cs.get_crit_chance()

	for child in passives_box.get_children():
		passives_box.remove_child(child)
		child.queue_free()
	var passives := cs.get_active_passives()
	passives_title.visible = not passives.is_empty()
	for data in passives:
		var label := Label.new()
		label.text = "%s: %s" % [data.get("passive_name", ""), cs.describe_passive(data)]
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.theme_type_variation = &"LabelGold"
		label.add_theme_font_size_override("font_size", 13)
		passives_box.add_child(label)

# --- Objetos ---
func _refresh_items() -> void:
	var items := InventoryManager.items
	items_title.text = "Objetos  ·  %d/%d espacios" % [items.size(), InventoryManager.max_slots]
	if selected_index >= items.size():
		selected_index = -1
	for i in _slots.size():
		_slots[i].setup(i, items[i] if i < items.size() else {})
		_slots[i].set_selected(i == selected_index)

func _select_item(index: int) -> void:
	selected_index = index
	for i in _slots.size():
		_slots[i].set_selected(i == index)
	_refresh_details()

func _refresh_details() -> void:
	if selected_index < 0 or selected_index >= InventoryManager.items.size():
		item_name.text = "Tocá un objeto para ver qué hace y usarlo." if not InventoryManager.items.is_empty() else "No tenés objetos."
		item_name.theme_type_variation = &"LabelSoft"
		item_desc.text = ""
		btn_use.visible = false
		return

	var slot: Dictionary = InventoryManager.items[selected_index]
	var item: ItemData = slot["item"]
	item_name.text = "%s  ·  x%d" % [item.name, int(slot["quantity"])]
	item_name.theme_type_variation = &""

	item_desc.text = item.get_summary() if item.get_summary() != "" else "Sin descripción."
	btn_use.visible = true

	if item.is_equippable():
		var target: String = CharacterStats.get_default_slot_for(item)
		var reason: String = CharacterStats.get_equip_block_reason(item, target)
		btn_use.text = "Equipar" if reason == "" else reason
		btn_use.disabled = reason != ""
		btn_use.tooltip_text = "Se pone en %s. Para elegir otra mano o accesorio usá la pestaña Equipo." % CharacterStats.EQUIP_SLOT_LABELS.get(target, target)
		return

	if item.is_material():
		btn_use.visible = false
		return

	var full_hp := CharacterStats.current_hp >= CharacterStats.get_max_hp()
	var full_mp := CharacterStats.current_mp >= CharacterStats.get_max_mp()
	btn_use.text = "Usar"
	if item.battle_only():
		btn_use.text = "Solo en combate"
		btn_use.disabled = true
		btn_use.tooltip_text = "Se usa durante una pelea"
		return
	btn_use.disabled = (not item.restores_hp() or full_hp) and (not item.restores_mp() or full_mp)
	btn_use.tooltip_text = "Ya estás al máximo" if btn_use.disabled else ""

func _on_use_pressed() -> void:
	if selected_index < 0 or selected_index >= InventoryManager.items.size():
		return
	var item: ItemData = InventoryManager.items[selected_index]["item"]
	InventoryManager.use_item(selected_index)
	AudioManager.play_sfx("equip" if item.is_equippable() else "potion")
	if item.is_equippable():
		selected_index = -1
		update_ui()
