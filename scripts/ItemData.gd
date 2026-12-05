class_name ItemData
extends Resource

# Un ítem del catálogo (tabla items del backoffice).
# equip_slot: none | weapon | shield | head | chest | legs | feet | accessory
# En consumibles (equip_slot = none) hp/mp son lo que recuperan; en equipables, bonus al máximo.
# Los consumibles además leen "passive_effect" del backoffice, separado por punto y coma:
#   cura=30   recupera el 30% de la vida máxima (hp queda como mínimo)
#   mana=30   recupera el 30% del maná máximo (mp queda como mínimo)
#   purifica  te limpia de todos tus males (en combate)
#   disipa    le saca todas sus mejoras al enemigo (en combate)

const SLOT_LABELS: Dictionary = {
	"weapon": "Arma",
	"shield": "Escudo",
	"head": "Casco",
	"chest": "Pechera",
	"legs": "Pantalones",
	"feet": "Botas",
	"material": "Material",
	"accessory": "Accesorio",
}
const SCALING_LABELS: Dictionary = {"fuerza": "Fuerza", "magia": "Mente", "agilidad": "Agilidad"}

@export var id: String = ""
@export var name: String = "Objeto"
@export var icon: Texture2D
@export var description: String = ""
@export var type_name: String = ""
@export var value: int = 0
@export var equip_slot: String = "none"
@export var scaling_stat: String = ""
@export var required_level: int = 1
@export var atk: int = 0
@export var def: int = 0
@export var fuerza: int = 0
@export var mente: int = 0
@export var agilidad: int = 0
@export var hp: int = 0
@export var mp: int = 0
@export var heal_pct: int = 0
@export var mana_pct: int = 0
@export var cleanses: bool = false
@export var dispels: bool = false
## Pasivas de equipo (accesorios únicos, etc.), de passive_effect: "robo_vida=10; guardia=15"
@export var passives: Dictionary = {}

const PASSIVE_TEXT: Dictionary = {
	"robo_vida": "Robás el %d%% del daño como vida", "guardia": "-%d%% de daño recibido",
	"fuerza": "+%d%% de daño físico", "poder_arcano": "+%d%% de daño mágico",
	"flujo_mana": "Recuperás %d%% de maná por turno", "regeneracion": "Recuperás %d%% de vida por turno",
	"critico": "+%d de crítico", "dano_critico": "Los críticos pegan +%d%%", "evasion": "+%d de evasión",
}

# Compatibilidad con el código viejo de pociones
var heal_amount: int:
	get: return heal_for(CharacterStats.get_max_hp()) if is_consumable() else 0
	set(v): hp = v
var mana_amount: int:
	get: return mana_for(CharacterStats.get_max_mp()) if is_consumable() else 0
	set(v): mp = v

static var _icon_cache: Dictionary = {}

static func from_dict(d: Dictionary) -> ItemData:
	var item := ItemData.new()
	item.id = str(d.get("id", ""))
	item.name = str(d.get("name", "Objeto"))
	item.description = _str_or_empty(d.get("description"))
	item.value = int(d.get("value", 0))
	item.equip_slot = _str_or_empty(d.get("equip_slot"))
	if item.equip_slot == "":
		item.equip_slot = "none"
	item.scaling_stat = _str_or_empty(d.get("scaling_stat"))
	item.required_level = maxi(1, int(d.get("required_level", 1)))
	for f in ["atk", "def", "fuerza", "mente", "agilidad", "hp", "mp"]:
		item.set(f, int(d.get(f, 0)))
	item.icon = _find_icon(item.id, item.equip_slot, _str_or_empty(d.get("image")))
	if item.is_consumable():
		item._parse_effects(_str_or_empty(d.get("passive_effect")))
	elif item.is_equippable():
		item._parse_passives(_str_or_empty(d.get("passive_effect")))
	return item

func _parse_passives(text: String) -> void:
	for raw in text.replace(",", ";").split(";", false):
		var parts := raw.strip_edges().to_lower().split("=", true, 1)
		var key := parts[0].strip_edges()
		if PASSIVE_TEXT.has(key) and parts.size() == 2:
			passives[key] = int(passives.get(key, 0)) + clampi(int(parts[1]), 0, 200)

func _parse_effects(text: String) -> void:
	for raw in text.replace(",", ";").split(";", false):
		var parts := raw.strip_edges().to_lower().split("=", true, 1)
		var key := parts[0].strip_edges()
		var value := int(parts[1]) if parts.size() == 2 else 0
		match key:
			"cura", "cura_pct":
				heal_pct = clampi(value, 0, 100)
			"mana", "mana_pct":
				mana_pct = clampi(value, 0, 100)
			"purifica", "purificar":
				cleanses = true
			"disipa", "disipar":
				dispels = true

## Cuánta vida recupera con esa vida máxima (el % o el fijo, lo que sea más)
func heal_for(max_hp: int) -> int:
	return maxi(hp, int(max_hp * heal_pct / 100.0)) if is_consumable() else 0

func mana_for(max_mp: int) -> int:
	return maxi(mp, int(max_mp * mana_pct / 100.0)) if is_consumable() else 0

func restores_hp() -> bool:
	return hp > 0 or heal_pct > 0

func restores_mp() -> bool:
	return mp > 0 or mana_pct > 0

## Solo sirve en combate (limpiar males o sacarle mejoras al enemigo, sin curar nada)
func battle_only() -> bool:
	return is_consumable() and (cleanses or dispels) and not restores_hp() and not restores_mp()

# Ícono: primero el del juego (assets/art/items/<id>.png), después el del backoffice,
# y si no hay ninguno, uno genérico según el espacio de equipo.
static func _find_icon(item_id: String, slot: String, data_url: String) -> Texture2D:
	var local := "res://assets/art/items/%s.png" % item_id
	if ResourceLoader.exists(local):
		return load(local)
	var from_db := _decode_icon(item_id, data_url)
	if from_db:
		return from_db
	var generic := "res://assets/art/items/_%s.png" % (slot if slot != "" else "none")
	return load(generic) if ResourceLoader.exists(generic) else null

static func _str_or_empty(v) -> String:
	return "" if v == null else str(v)

# Las imágenes del backoffice vienen como data URL en base64
static func _decode_icon(item_id: String, data_url: String) -> Texture2D:
	if data_url == "":
		return null
	if _icon_cache.has(item_id):
		return _icon_cache[item_id]
	var comma := data_url.find(",")
	var b64 := data_url.substr(comma + 1) if comma >= 0 else data_url
	var bytes := Marshalls.base64_to_raw(b64)
	var img := Image.new()
	var err := ERR_FILE_UNRECOGNIZED
	if data_url.contains("image/png"):
		err = img.load_png_from_buffer(bytes)
	elif data_url.contains("image/jpeg") or data_url.contains("image/jpg"):
		err = img.load_jpg_from_buffer(bytes)
	elif data_url.contains("image/webp"):
		err = img.load_webp_from_buffer(bytes)
	else:
		err = img.load_png_from_buffer(bytes)
	var tex: Texture2D = ImageTexture.create_from_image(img) if err == OK else null
	_icon_cache[item_id] = tex
	return tex

func is_consumable() -> bool:
	return equip_slot == "none" or equip_slot == ""

# Materiales: los sueltan los enemigos; sirven para misiones y para vender
func is_material() -> bool:
	return equip_slot == "material"

func is_equippable() -> bool:
	return not is_consumable() and not is_material()

# Únicos (una vez por partida), no se venden: armas del Cáliz, armadura de Ferrastral, sellos de la Centinela
func is_unique() -> bool:
	return id.begins_with("caliz_") or id.ends_with("_ferrastral_caballero") or id.ends_with("_ferrastral_mago") \
		or id.ends_with("_ferrastral_asesino") or id.begins_with("sello_centinela_") or id == "emblema_linaje" \
		or id.begins_with("trofeo_")

func is_weapon() -> bool:
	return equip_slot == "weapon"

func get_slot_label() -> String:
	return SLOT_LABELS.get(equip_slot, "Objeto")

# Líneas cortas de bonus para mostrar en la interfaz
func get_bonus_lines() -> Array[String]:
	var lines: Array[String] = []
	if is_consumable():
		if heal_pct > 0: lines.append("Recupera %d%% de tu vida" % heal_pct + (" (mín. %d)" % hp if hp > 0 else ""))
		elif hp > 0: lines.append("Recupera %d de vida" % hp)
		if mana_pct > 0: lines.append("Recupera %d%% de tu maná" % mana_pct + (" (mín. %d)" % mp if mp > 0 else ""))
		elif mp > 0: lines.append("Recupera %d de maná" % mp)
		if restores_hp(): lines.append("Cura veneno y quemadura")
		if cleanses: lines.append("Te limpia de todos tus males")
		if dispels: lines.append("Le saca sus mejoras al enemigo")
		return lines
	if atk > 0: lines.append("Ataque +%d" % atk)
	if def > 0: lines.append("Defensa +%d" % def)
	if fuerza > 0: lines.append("Fuerza +%d" % fuerza)
	if mente > 0: lines.append("Mente +%d" % mente)
	if agilidad > 0: lines.append("Agilidad +%d" % agilidad)
	if hp > 0: lines.append("Vida máx. +%d" % hp)
	if mp > 0: lines.append("Maná máx. +%d" % mp)
	if is_weapon() and scaling_stat != "":
		lines.append("Escala con %s" % SCALING_LABELS.get(scaling_stat, scaling_stat))
	for key in passives:
		lines.append("Pasiva: " + PASSIVE_TEXT[key] % int(passives[key]))
	return lines

func get_summary() -> String:
	var parts := get_bonus_lines()
	var text := description
	if not parts.is_empty():
		text = ("%s\n%s" % [description, " · ".join(parts)]).strip_edges()
	if is_equippable():
		text = "%s · Nv %d\n%s" % [get_slot_label(), required_level, text]
	elif is_material():
		text = "Material · se usa en misiones o se vende\n%s" % text
	return text

# Diferencia de estadísticas contra otro ítem (ej. lo que tenés puesto): "+3 ATQ  -1 DEF"
const DIFF_FIELDS: Array = [["atk", "ATQ"], ["def", "DEF"], ["fuerza", "FUE"], ["mente", "MEN"], ["agilidad", "AGI"], ["hp", "VID"], ["mp", "MAN"]]

func diff_text(current: ItemData) -> String:
	var parts: Array[String] = []
	for pair in DIFF_FIELDS:
		var field: String = pair[0]
		var delta := int(get(field)) - (int(current.get(field)) if current else 0)
		if delta != 0:
			parts.append("%s%d %s" % ["+" if delta > 0 else "", delta, pair[1]])
	if is_weapon() and scaling_stat != "":
		parts.append("escala %s" % SCALING_LABELS.get(scaling_stat, scaling_stat))
	return "  ".join(parts)
