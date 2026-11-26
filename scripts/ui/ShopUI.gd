extends CanvasLayer

## Tienda (autoload "Shop"). Comprar lo que vende el mercader y vender lo de tu mochila
## a la mitad de su valor. Lo que vende cada tienda se edita en el backoffice (pestaña Tiendas).
## El layout vive en shop_ui.tscn.   await Shop.open("forja_orvan")

signal closed

const SHOP_ROW := preload("res://scenes/ui/components/shop_row.tscn")
const FOCUS_LABELS: Dictionary = {"guerrero": "Guerrero", "mago": "Mago", "asesino": "Asesino"}

@onready var root: Control = %Root
@onready var title_label: Label = %TitleLabel
@onready var keeper_label: Label = %KeeperLabel
@onready var gold_label: Label = %GoldLabel
@onready var btn_close: Button = %BtnClose
@onready var btn_buy_tab: Button = %BtnBuyTab
@onready var btn_sell_tab: Button = %BtnSellTab
@onready var list: VBoxContainer = %List
@onready var item_name: Label = %ItemName
@onready var item_desc: Label = %ItemDesc
@onready var message_label: Label = %MessageLabel
@onready var btn_action: Button = %BtnAction

var shop_id: String = ""
var selling := false
var selected := -1
var _stock: Array = [] # [{item: ItemData, price: int}]

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	root.visible = false
	btn_close.pressed.connect(close)
	btn_buy_tab.pressed.connect(_set_mode.bind(false))
	btn_sell_tab.pressed.connect(_set_mode.bind(true))
	btn_action.pressed.connect(_on_action)
	CharacterStats.gold_changed.connect(func(_g): if root.visible: _refresh())

func open(id: String) -> void:
	shop_id = id
	var shop: Dictionary = DataManager.get_shop(id)
	title_label.text = str(shop.get("name", "Tienda"))
	var focus := str(shop.get("class_focus", ""))
	keeper_label.text = "Atiende %s%s" % [shop.get("keeper", ""), ("  ·  Para la rama %s" % FOCUS_LABELS[focus]) if FOCUS_LABELS.has(focus) else ""]
	_stock.clear()
	for entry in shop.get("items", []):
		var item := InventoryManager.make_item(str(entry.get("item_id", "")))
		if item:
			_stock.append({"item": item, "price": int(entry.get("price", item.value))})
	selling = false
	selected = -1
	message_label.text = ""
	root.visible = true
	get_tree().paused = true
	get_tree().call_group("player", "set_hud_visible", false)
	_refresh()
	await closed

func close() -> void:
	root.visible = false
	get_tree().paused = false
	get_tree().call_group("player", "set_hud_visible", true)
	closed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if root.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()

func _set_mode(sell: bool) -> void:
	selling = sell
	selected = -1
	message_label.text = ""
	_refresh()

func _refresh() -> void:
	gold_label.text = "%d oro" % CharacterStats.gold
	btn_buy_tab.theme_type_variation = &"BtnSave" if not selling else &"BtnItem"
	btn_sell_tab.theme_type_variation = &"BtnSave" if selling else &"BtnItem"
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var rows := _rows()
	if selected >= rows.size():
		selected = -1
	for i in rows.size():
		var r: Dictionary = rows[i]
		var row := SHOP_ROW.instantiate()
		list.add_child(row)
		row.setup(i, r.item, r.detail, r.price, selling or CharacterStats.gold >= r.price, r.warn)
		row.set_selected(i == selected)
		row.row_pressed.connect(_select)
	if rows.is_empty():
		var empty := Label.new()
		empty.text = "Tu mochila está vacía." if selling else "No hay nada a la venta."
		empty.theme_type_variation = &"LabelSoft"
		list.add_child(empty)
	_refresh_details(rows)

func _rows() -> Array:
	var rows: Array = []
	if selling:
		for slot in InventoryManager.items:
			var item: ItemData = slot["item"]
			rows.append({"item": item, "price": InventoryManager.get_sell_price(item), "detail": "Tenés %d" % int(slot["quantity"]),
				"warn": "No se vende" if item.is_unique() else ""})
	else:
		for entry in _stock:
			var item: ItemData = entry.item
			var warn := ""
			if item.is_equippable() and CharacterStats.level < item.required_level:
				warn = "Necesita nivel %d" % item.required_level
			rows.append({"item": item, "price": entry.price, "detail": _compare(item), "warn": warn})
	return rows

# Contra lo que tenés puesto en ese espacio
func _compare(item: ItemData) -> String:
	if item.is_consumable():
		return " · ".join(item.get_bonus_lines())
	var slot: String = CharacterStats.get_default_slot_for(item)
	var current: ItemData = CharacterStats.get_equipped_item(slot)
	var text := item.diff_text(current)
	return text if text != "" else "Igual a lo que tenés"

func _select(index: int) -> void:
	selected = index
	message_label.text = ""
	for row in list.get_children():
		if row.has_method("set_selected"):
			row.set_selected(row.index == index)
	_refresh_details(_rows())

func _refresh_details(rows: Array) -> void:
	if selected < 0 or selected >= rows.size():
		item_name.text = "Elegí algo para %s." % ("vender" if selling else "ver")
		item_name.theme_type_variation = &"LabelSoft"
		item_desc.text = "Se vende a la mitad de su valor." if selling else "Lo que dice al lado de cada objeto es la diferencia con lo que tenés puesto."
		btn_action.visible = false
		return
	var r: Dictionary = rows[selected]
	var item: ItemData = r.item
	item_name.text = item.name
	item_name.theme_type_variation = &"LabelGold"
	item_desc.text = item.get_summary()
	btn_action.visible = true
	if selling:
		btn_action.text = "No se vende: es única" if item.is_unique() else "Vender por %d oro" % r.price
		btn_action.disabled = item.is_unique()
	else:
		btn_action.text = "Comprar por %d oro" % r.price
		btn_action.disabled = CharacterStats.gold < r.price

func _on_action() -> void:
	var rows := _rows()
	if selected < 0 or selected >= rows.size():
		return
	var r: Dictionary = rows[selected]
	if selling:
		if r.item.is_unique():
			return
		InventoryManager.remove_at(selected) # las filas de venta siguen el orden de la mochila
		CharacterStats.add_gold(r.price)
		AudioManager.play_sfx("coin")
		message_label.text = "Vendiste %s." % r.item.name
		message_label.theme_type_variation = &"LabelOk"
	else:
		if InventoryManager.is_full() and InventoryManager.find_index(r.item.id) < 0:
			AudioManager.play_sfx("ui_error")
			message_label.text = "Tu mochila está llena."
			message_label.theme_type_variation = &"LabelMissing"
			return
		if not CharacterStats.spend_gold(r.price):
			AudioManager.play_sfx("ui_error")
			message_label.text = "No te alcanza el oro."
			message_label.theme_type_variation = &"LabelMissing"
			return
		InventoryManager.add_item_by_id(r.item.id)
		AudioManager.play_sfx("buy")
		message_label.text = "Compraste %s. Está en tu mochila (Inventario → Equipo para ponértelo)." % r.item.name if r.item.is_equippable() else "Compraste %s." % r.item.name
		message_label.theme_type_variation = &"LabelOk"
	_refresh()
