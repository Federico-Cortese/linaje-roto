extends HBoxContainer

## Pestaña "Bestiario" del inventario. Registra a los enemigos que venciste y cuántas veces.
## Al vencer a uno suficientes veces lo dominás: +% de daño contra toda su familia.
## El layout vive en bestiary_panel.tscn.

const ENTRY := preload("res://scenes/ui/components/bestiary_entry.tscn")
const TRAIT_TEXT: Dictionary = {
	"none": "",
	"double_attack": "Ataca dos veces seguidas.",
	"poison_attack": "Envenena al golpear.",
	"physical_resist": "Resiste el daño físico: usá magia.",
	"regen": "Se regenera cada turno.",
	"tp_steal": "Te roba PT al golpear.",
	"magic_resist": "Resiste la magia: usá golpes.",
	"curse": "Te maldice: hacés menos daño.",
}

@onready var title_label: Label = %TitleLabel
@onready var bonus_label: Label = %BonusLabel
@onready var list: VBoxContainer = %List
@onready var portrait: TextureRect = %Portrait
@onready var enemy_name: Label = %EnemyName
@onready var enemy_info: Label = %EnemyInfo
@onready var enemy_desc: Label = %EnemyDesc
@onready var enemy_stats: Label = %EnemyStats
@onready var mastery_bar: ProgressBar = %MasteryBar
@onready var mastery_label: Label = %MasteryLabel

var selected_id: String = ""

func _ready() -> void:
	CharacterStats.bestiary_changed.connect(_refresh_if_visible)
	DataManager.enemies_updated.connect(_refresh_if_visible)
	visibility_changed.connect(_refresh_if_visible)

func _refresh_if_visible() -> void:
	if is_visible_in_tree():
		refresh()

func _sorted_enemies() -> Array:
	var all: Array = DataManager.enemies.values()
	all.sort_custom(func(a, b):
		var ka := [str(a.get("zone_id", "")), bool(a.get("is_boss", false)), int(a.get("level", 1)), str(a.get("id", ""))]
		var kb := [str(b.get("zone_id", "")), bool(b.get("is_boss", false)), int(b.get("level", 1)), str(b.get("id", ""))]
		for i in ka.size():
			if ka[i] != kb[i]:
				return ka[i] < kb[i]
		return false)
	return all

func refresh() -> void:
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var enemies := _sorted_enemies()
	var known := 0
	for data in enemies:
		var id := str(data.get("id", ""))
		var kills := CharacterStats.get_kills(id)
		if kills > 0:
			known += 1
		var row := ENTRY.instantiate()
		list.add_child(row)
		row.setup(data, kills, CharacterStats.is_mastered(id))
		row.set_selected(id == selected_id)
		row.entry_pressed.connect(_select)
	title_label.text = "Bestiario  ·  %d/%d registrados" % [known, enemies.size()]
	if enemies.is_empty():
		var empty := Label.new()
		empty.text = "No se cargó el catálogo de enemigos. ¿Está corriendo el servidor?"
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.theme_type_variation = &"LabelSoft"
		list.add_child(empty)
	_refresh_bonuses()
	_refresh_details()

func _refresh_bonuses() -> void:
	var parts: Array[String] = []
	for family in CharacterStats.FAMILY_LABELS:
		var bonus := CharacterStats.get_family_damage_bonus(family)
		if bonus > 0:
			parts.append("%s +%d%%" % [CharacterStats.get_family_label(family), bonus])
	bonus_label.text = ("Daño extra:  " + "  ·  ".join(parts)) if not parts.is_empty() else "Vencé muchas veces a un enemigo para dominarlo y pegarle más fuerte a su familia."

func _select(id: String) -> void:
	selected_id = id
	for row in list.get_children():
		if row.has_method("set_selected"):
			row.set_selected(row.enemy_id == id)
	_refresh_details()

func _refresh_details() -> void:
	var data: Dictionary = DataManager.get_enemy(selected_id)
	if data.is_empty():
		portrait.texture = null
		enemy_name.text = "Tocá un enemigo para ver su ficha."
		enemy_name.theme_type_variation = &"LabelSoft"
		for l in [enemy_info, enemy_desc, enemy_stats, mastery_label]:
			l.text = ""
		mastery_bar.visible = false
		return
	var kills := CharacterStats.get_kills(selected_id)
	var need := CharacterStats.get_mastery_kills(data)
	var family := str(data.get("family", "bestia"))
	var family_label := CharacterStats.get_family_label(family)
	portrait.texture = preload("res://scripts/ui/components/BestiaryEntry.gd").first_frame(selected_id)
	mastery_bar.visible = true
	mastery_bar.max_value = need
	mastery_bar.value = mini(kills, need)

	if kills <= 0:
		portrait.modulate = Color(0, 0, 0, 0.8)
		enemy_name.text = "???"
		enemy_name.theme_type_variation = &"LabelSoft"
		enemy_info.text = "Vive en: %s" % GameFlow.get_map_name(str(data.get("zone_id", "")))
		enemy_desc.text = "Todavía no lo venciste. Cuando lo hagas, queda registrado acá."
		enemy_stats.text = ""
		mastery_label.text = "0 / %d victorias" % need
		return

	portrait.modulate = Color.WHITE
	enemy_name.text = str(data.get("name", selected_id))
	enemy_name.theme_type_variation = &"LabelGold"
	var info := "Nv %d  ·  %s  ·  %s" % [int(data.get("level", 1)), family_label, GameFlow.get_map_name(str(data.get("zone_id", "")))]
	if bool(data.get("is_boss", false)):
		info += "  ·  Jefe"
	enemy_info.text = info
	var desc := str(data.get("description", ""))
	var trait_text: String = TRAIT_TEXT.get(str(data.get("trait", "none")), "")
	var weak_all: Array = data.get("weaknesses", []) if data.get("weaknesses") is Array else []
	var weak_known: Array = CharacterStats.known_weaknesses(selected_id).filter(func(e): return weak_all.has(e))
	var weak_text := ""
	if not weak_all.is_empty():
		weak_text = "\nDébil a: " + (", ".join(weak_known.map(func(e): return CharacterStats.element_label(e))) if not weak_known.is_empty() else "???")
		if weak_known.size() < weak_all.size() and not weak_known.is_empty():
			weak_text += " y algo más..."
	enemy_desc.text = (desc + ("\nRasgo: " + trait_text if trait_text != "" else "") + weak_text).strip_edges()
	enemy_stats.text = "Vida %d  ·  Ataque %d  ·  Defensa %d  ·  Evasión %d%%  ·  XP %d  ·  Oro %d" % [
		int(data.get("max_hp", 0)), int(data.get("attack", 0)), int(data.get("defense", 0)),
		int(data.get("evasion", 0)), int(data.get("xp_reward", 0)), int(data.get("gold_reward", 0))]
	var bonus := int(data.get("mastery_bonus", 10))
	if kills >= need:
		mastery_label.text = "¡Dominado! (%d victorias)  ·  +%d%% de daño contra %s" % [kills, bonus, family_label.to_lower()]
		mastery_label.theme_type_variation = &"LabelGold"
	else:
		mastery_label.text = "%d / %d victorias  ·  Al dominarlo: +%d%% de daño contra %s" % [kills, need, bonus, family_label.to_lower()]
		mastery_label.theme_type_variation = &"LabelSoft"
