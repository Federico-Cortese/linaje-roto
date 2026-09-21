extends CanvasLayer

@onready var panel_container: Control = $Control
@onready var stats_label: Label = $Control/BackgroundPanel/HBoxContainer/LeftSection/StatsLabel

# Referencias a las etiquetas individuales de estadísticas
@onready var str_label: Label = $Control/BackgroundPanel/HBoxContainer/LeftSection/StrRow/StrLabel
@onready var mag_label: Label = $Control/BackgroundPanel/HBoxContainer/LeftSection/MagRow/MagLabel
@onready var agi_label: Label = $Control/BackgroundPanel/HBoxContainer/LeftSection/AgiRow/AgiLabel

# Contenedor de items en el inventario
@onready var grid_container: GridContainer = $Control/BackgroundPanel/HBoxContainer/RightSection/ScrollContainer/GridContainer

# Botón de cierre
@onready var btn_close: Button = $Control/BackgroundPanel/BtnClose

# Botones de asignación de atributos
@onready var btn_str: Button = $Control/BackgroundPanel/HBoxContainer/LeftSection/StrRow/BtnAddStr
@onready var btn_mag: Button = $Control/BackgroundPanel/HBoxContainer/LeftSection/MagRow/BtnAddMag
@onready var btn_agi: Button = $Control/BackgroundPanel/HBoxContainer/LeftSection/AgiRow/BtnAddAgi

func _ready() -> void:
	add_to_group("inventory_ui")
	add_to_group("skills_menu") # Permite actualizar la UI externamente tras cargar
	panel_container.visible = false
	
	btn_close.pressed.connect(toggle_menu)
	
	# Escuchar los cambios en CharacterStats e InventoryManager
	if CharacterStats:
		CharacterStats.stats_changed.connect(update_ui)
	if InventoryManager:
		InventoryManager.inventory_updated.connect(update_ui)
	
	# Conectar botones de incremento
	btn_str.pressed.connect(func(): _on_add_stat("fuerza"))
	btn_mag.pressed.connect(func(): _on_add_stat("magia"))
	btn_agi.pressed.connect(func(): _on_add_stat("agilidad"))

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_inventory") or event.is_action_pressed("ui_cancel"):
		if panel_container.visible or event.is_action_pressed("ui_inventory"):
			toggle_menu()
			get_viewport().set_input_as_handled()

func toggle_menu() -> void:
	panel_container.visible = !panel_container.visible
	get_tree().paused = panel_container.visible
	
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_node("PlayerHUD/BtnOpenInventory"):
		player.get_node("PlayerHUD/BtnOpenInventory").visible = !panel_container.visible
	
	if panel_container.visible:
		update_ui()

func update_ui() -> void:
	if not CharacterStats:
		return

	# 1. Informes generales
	var stats_text := "Nivel: %d (XP: %d/%d)\n" % [CharacterStats.level, CharacterStats.current_xp, CharacterStats.xp_to_next_level]
	stats_text += "Puntos disponibles: %d\n\n" % CharacterStats.stat_points
	stats_text += "Ataque: %d | Defensa: %d" % [CharacterStats.get_attack(), CharacterStats.get_defense()]
	
	stats_label.text = stats_text
	
	# 2. Actualizar texto de atributos individuales
	str_label.text = "Fuerza: %d" % CharacterStats.strength
	mag_label.text = "Magia: %d" % CharacterStats.magic
	agi_label.text = "Agilidad: %d" % CharacterStats.agility
	
	# Mostrar u ocultar botones '+' según la disponibilidad de puntos
	var has_points := CharacterStats.stat_points > 0
	btn_str.visible = has_points
	btn_mag.visible = has_points
	btn_agi.visible = has_points

	# 3. Lista de objetos
	for child in grid_container.get_children():
		child.queue_free()

	if InventoryManager:
		for i in range(InventoryManager.items.size()):
			var slot_data = InventoryManager.items[i]
			var btn := Button.new()
			btn.text = "%s x%d" % [slot_data["item"].name, slot_data["quantity"]]
			
			btn.pressed.connect(func():
				InventoryManager.use_item(i)
				update_ui()
			)
			grid_container.add_child(btn)

func _on_add_stat(stat_name: String) -> void:
	if CharacterStats.add_stat_point(stat_name):
		update_ui()
