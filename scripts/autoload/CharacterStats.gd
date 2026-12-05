extends Node

signal stats_changed
signal tp_changed(current_tp: int)
signal skill_leveled_up(skill_id: String, new_level: int)
signal branch_leveled_up(branch: String, new_level: int)
signal equipment_changed      # habilidades equipadas
signal gear_changed           # ítems equipados
signal class_changed(class_id: String)
signal fragment_obtained(fragment_id: String)
signal gold_changed(gold: int)
signal bestiary_changed
signal enemy_mastered(enemy_id: String)

# --- PUNTOS DE TÉCNICA (PT) ---
const MAX_TP: int = 200
# Ultis: se usan con 100 PT o más y gastan todos los PT. Con 200 PT son x1,5.
const ULTI_MIN_TP: int = 100
const ULTI_MAX_BONUS: float = 0.5
# Las habilidades del Héroe toman el 60% de la suma de fuerza, magia y agilidad
const HERO_ALL_STATS_FACTOR: float = 0.6

# --- PROGRESIÓN DE HABILIDADES Y RAMAS ---
# Usos necesarios para subir una habilidad de nivel (el contador vuelve a 0 al subir):
# [Nv1 -> Nv2, Nv2 -> Nv3]. Los ataques básicos se usan mucho más, por eso piden más.
const SKILL_USES_TO_LEVEL: Array[int] = [5, 10]
const BASIC_USES_TO_LEVEL: Array[int] = [10, 20]
const MAX_SKILL_LEVEL: int = 3
# Cada nivel que sube una habilidad da 1 punto a su rama.
# Rama Nv 1 -> 2: 3 puntos · Nv 2 -> 3: 4 puntos · Nv 3 -> 4: 5 puntos... (ver get_branch_exp_to_next)
const BRANCH_EXP_PER_SKILL_LEVEL: int = 1

# Experiencia por diferencia de nivel: -25% por cada nivel que le llevás al enemigo
# (acumulativo, mínimo 5%) y +25% por cada nivel que te lleva él (máximo x2,5)
const XP_PENALTY_PER_LEVEL: float = 0.75
const XP_MIN_MULTIPLIER: float = 0.05
const XP_BONUS_PER_LEVEL: float = 0.25
const XP_MAX_MULTIPLIER: float = 2.5
const SKILL_LEVEL_BONUS: float = 0.25      # +25% de potencia por nivel de habilidad
const BRANCHES: Array[String] = ["guerrero", "mago", "asesino"]
# Prefijo de cada rama en player_saves (warrior_level, mage_level, assassin_level)
const BRANCH_SAVE_PREFIX: Dictionary = {"guerrero": "warrior", "mago": "mage", "asesino": "assassin"}

# Experiencia y Nivel
var level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 40

# XP para pasar al siguiente nivel: 40, 98, 167, 243, 324, 411, 502, 597, 696...
# Pensada para un juego corto sin grindeo: recorriendo cada zona una vez (y haciendo
# las misiones) llegás al nivel justo para su jefe. Ver tools/balance/progresion.py
static func xp_for_level(lvl: int) -> int:
	return int(round(40.0 * pow(maxi(1, lvl), 1.3)))
var stat_points: int = 0

# Atributos Primarios
var strength: int = 10
var magic: int = 10
var agility: int = 10

# Estado Actual
var current_hp: int
var current_mp: int

var current_tp: int = 0

# Clase y ramas
var current_class_id: String = "marginado"
var branches: Dictionary = {
	"guerrero": {"level": 1, "exp": 0},
	"mago": {"level": 1, "exp": 0},
	"asesino": {"level": 1, "exp": 0},
}

# Movimientos equipados (ids del catálogo "skills")
var equipped_skills: Dictionary = {
	"basic": "warrior_basic",
	"technique_1": "warrior_tech_1",
	"magic_1": "warrior_magic_1",
	"technique_2": "",
	"magic_2": "",
	"technique_3": "",
	"magic_3": "",
	"technique_4": "",
	"magic_4": "",
}

# 6 espacios libres: cada uno lleva una técnica o una magia, como quieras repartirlas.
# Empezás con 3 y se abre uno más en cada nivel de evolución de clase (7, 17 y 27).
# Las claves son las columnas de siempre en el server (technique_1, magic_1...), en este orden.
const FREE_SLOTS: Array[String] = ["technique_1", "magic_1", "technique_2", "magic_2", "technique_3", "magic_3"]
const FREE_SLOT_LEVELS: Array[int] = [1, 1, 1, 7, 17, 27]
const STAT_POINTS_PER_LEVEL: int = 4
const SLOT_TYPES: Dictionary = {
	"basic": "basico",
	"technique_1": "tecnica",
	"technique_2": "tecnica",
	"technique_3": "tecnica",
	"technique_4": "tecnica",
	"magic_1": "magia",
	"magic_2": "magia",
	"magic_3": "magia",
	"magic_4": "magia",
}

# Efectos de pasiva soportados (columna passive_stat de la tabla classes)
const PASSIVE_LABELS: Dictionary = {
	"hp_pct": "%% de vida máxima",
	"mp_pct": "%% de maná máximo",
	"atk_pct": "%% de ataque",
	"def_pct": "%% de defensa",
	"magic_pct": "%% de daño mágico",
	"crit": "%% de crítico",
	"evasion": "%% de evasión",
	"tp_gain_pct": "%% de PT generados",
	"all_pct": "%% de vida, maná, ataque y defensa",
}

# Fragmentos del Cáliz obtenidos (ids de los jefes vencidos)
var fragments: Array[String] = []

# Oro y banderas de historia ({"map": "raiz_baja", "intro_done": true, "defeated": [...]})
const STARTING_GOLD: int = 60
var gold: int = STARTING_GOLD
var story_flags: Dictionary = {}
var _default_equipped_skills: Dictionary = {}

# Bestiario: veces que venciste a cada enemigo { "slime": 12 }
var bestiary: Dictionary = {}
const FAMILY_LABELS: Dictionary = {
	"slime": "Slimes", "planta": "Plantas", "bestia": "Bestias", "humano": "Humanos", "insecto": "Insectos",
	"no_muerto": "No muertos", "constructo": "Constructos", "dragon": "Dragones", "magico": "Seres mágicos",
}

# Progreso por habilidad: { skill_id: {"level": int, "uses": int} }
var skill_progress: Dictionary = {}

# --- EQUIPAMIENTO ---
# Espacio -> id del ítem puesto ("" = vacío). Los datos del ítem salen del catálogo (DataManager).
const EQUIP_SLOTS: Array[String] = ["main_hand", "off_hand", "head", "chest", "legs", "feet", "accessory_1", "accessory_2"]
const EQUIP_SLOT_LABELS: Dictionary = {
	"main_hand": "Mano derecha",
	"off_hand": "Mano izquierda",
	"head": "Casco",
	"chest": "Pechera",
	"legs": "Pantalones",
	"feet": "Botas",
	"accessory_1": "Accesorio 1",
	"accessory_2": "Accesorio 2",
}
const OFF_HAND_WEAPON_FACTOR: float = 0.5   # un arma en la mano izquierda pega la mitad
const OFF_SCALING_FACTOR: float = 0.5       # arma usada con una habilidad de otra estadística

var equipment: Dictionary = {}
var starter_kit_received: bool = false
var _equip_cache: Dictionary = {}
var _equip_cache_valid: bool = false

# Bonus planos del equipo (se calculan solos)
var equip_hp: int:
	get: return _equip_sum("hp")
var equip_mp: int:
	get: return _equip_sum("mp")
var equip_defense: int:
	get: return _equip_sum("def")
# Ataque del equipo para el ataque básico: mano derecha completa, izquierda a la mitad
var equip_attack: int:
	get: return get_weapon_attack("")

func _ready() -> void:
	_default_equipped_skills = equipped_skills.duplicate()
	DataManager.items_updated.connect(_invalidate_equipment)
	current_hp = get_max_hp()
	current_mp = get_max_mp()

func _invalidate_equipment() -> void:
	_equip_cache_valid = false

func get_equipped_item(slot: String) -> ItemData:
	if not _equip_cache_valid:
		_equip_cache.clear()
		for s in EQUIP_SLOTS:
			var item_id: String = equipment.get(s, "")
			if item_id == "":
				continue
			var data: Dictionary = DataManager.get_item_by_id(item_id)
			if not data.is_empty():
				_equip_cache[s] = ItemData.from_dict(data)
		_equip_cache_valid = not DataManager.items.is_empty()
	return _equip_cache.get(slot, null)

func _equip_sum(field: String) -> int:
	var total := 0
	for slot in EQUIP_SLOTS:
		var item := get_equipped_item(slot)
		if item and not (field == "atk" and item.is_weapon()):
			total += int(item.get(field))
	return total

# Ataque que aportan las armas a una habilidad que escala con `scaling`.
# Arma de la misma estadística: completo. De otra: la mitad. Mano izquierda: la mitad de eso.
# scaling "" = ataque básico/genérico (no penaliza por estadística).
func get_weapon_attack(scaling: String) -> int:
	var wanted := "" if scaling == "todas" else _normalize_stat(scaling)
	var total := 0.0
	for slot in ["main_hand", "off_hand"]:
		var item := get_equipped_item(slot)
		if item == null or not item.is_weapon():
			continue
		var value := float(item.atk)
		if wanted != "" and _normalize_stat(item.scaling_stat) != wanted:
			value *= OFF_SCALING_FACTOR
		if slot == "off_hand":
			value *= OFF_HAND_WEAPON_FACTOR
		total += value
	return int(round(total)) + _equip_sum("atk")

func _normalize_stat(stat: String) -> String:
	return "magia" if stat == "mente" else stat

func get_equip_stat_bonus(stat_name: String) -> int:
	match _normalize_stat(stat_name):
		"fuerza": return _equip_sum("fuerza")
		"magia": return _equip_sum("mente")
		"agilidad": return _equip_sum("agilidad")
	return 0

func get_total_strength() -> int:
	return strength + get_equip_stat_bonus("fuerza")

func get_total_magic() -> int:
	return magic + get_equip_stat_bonus("magia")

func get_total_agility() -> int:
	return agility + get_equip_stat_bonus("agilidad")

# Qué espacios acepta un ítem
func get_slots_for(item: ItemData) -> Array[String]:
	match item.equip_slot:
		"weapon": return ["main_hand", "off_hand"]
		"shield": return ["off_hand"]
		"accessory": return ["accessory_1", "accessory_2"]
		"head", "chest", "legs", "feet": return [item.equip_slot]
	return []

func get_default_slot_for(item: ItemData) -> String:
	var slots := get_slots_for(item)
	if slots.is_empty():
		return ""
	if item.equip_slot == "accessory":
		for s in slots:
			if equipment.get(s, "") == "":
				return s
	return slots[0]

func get_equip_block_reason(item: ItemData, slot: String) -> String:
	if item == null or item.is_consumable():
		return "Ese objeto no se puede equipar."
	if not get_slots_for(item).has(slot):
		return "Eso no va en %s." % EQUIP_SLOT_LABELS.get(slot, slot).to_lower()
	if level < item.required_level:
		return "Necesitás nivel %d para usarlo." % item.required_level
	return ""

func set_equipment_slot(slot: String, item_id: String) -> void:
	if not EQUIP_SLOTS.has(slot):
		return
	if item_id == "":
		equipment.erase(slot)
	else:
		equipment[slot] = item_id
	_equip_cache_valid = false
	current_hp = mini(current_hp, get_max_hp())
	current_mp = mini(current_mp, get_max_mp())
	gear_changed.emit()
	stats_changed.emit()

# --- ORO ---
func add_gold(amount: int) -> void:
	gold = maxi(0, gold + amount)
	gold_changed.emit(gold)

func spend_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

# --- BESTIARIO ---
func get_kills(enemy_id: String) -> int:
	return int(bestiary.get(enemy_id, 0))

func get_mastery_kills(enemy: Dictionary) -> int:
	return maxi(1, int(enemy.get("mastery_kills", 10)))

func is_mastered(enemy_id: String) -> bool:
	var data: Dictionary = DataManager.get_enemy(enemy_id)
	return not data.is_empty() and get_kills(enemy_id) >= get_mastery_kills(data)

# Suma una victoria. Devuelve true si con esta lo dominaste.
func record_kill(enemy_id: String) -> bool:
	var was := is_mastered(enemy_id)
	bestiary[enemy_id] = get_kills(enemy_id) + 1
	bestiary_changed.emit()
	QuestManager.on_enemy_killed(enemy_id)
	if not was and is_mastered(enemy_id):
		enemy_mastered.emit(enemy_id)
		return true
	return false

# % extra de daño contra una familia: suma el bonus de cada enemigo dominado de esa familia
func get_family_damage_bonus(family: String) -> int:
	var total := 0
	for enemy_id in bestiary.keys():
		var data: Dictionary = DataManager.get_enemy(str(enemy_id))
		if data.is_empty() or str(data.get("family", "")) != family:
			continue
		if get_kills(str(enemy_id)) >= get_mastery_kills(data):
			total += int(data.get("mastery_bonus", 10))
	return total

func get_family_label(family: String) -> String:
	return FAMILY_LABELS.get(family, family.capitalize())

# --- BANDERAS DE HISTORIA ---
func get_flag(key: String, default_value = null):
	return story_flags.get(key, default_value)

func set_flag(key: String, value) -> void:
	story_flags[key] = value

# --- Lugares visitados (para el viaje rápido) ---
func mark_visited(map_id: String) -> void:
	var v = story_flags.get("visited", [])
	if not v is Array:
		v = []
	if not v.has(map_id):
		v.append(map_id)
	story_flags["visited"] = v

## Lugares a los que ya fuiste. Para las partidas de antes de la 1.6 se deduce de lo que hiciste.
func get_visited() -> Array:
	var out: Array = ["raiz_baja"]
	var v = story_flags.get("visited", [])
	if v is Array:
		for m in v:
			if not out.has(m):
				out.append(m)
	var cur := str(story_flags.get("map", ""))
	if cur != "" and not out.has(cur):
		out.append(cur)
	var by_boss := {"rey_gelatino": ["bosque_susurrante"], "bruja_cenagosa": ["bosque_susurrante", "pantano_lodazal"],
		"capataz_brunn": ["pantano_lodazal", "paso_del_cuervo", "minas_hierroviejo"],
		"la_archivista": ["paso_del_cuervo", "archivo_astro"], "capitana_selene": ["archivo_astro", "barrios_niebla"],
		"duque_varek": ["barrios_niebla", "ciudadela_altalinaje"], "coloso_ferrastral": ["minas_hierroviejo", "veta_profunda"],
		"la_centinela": ["paso_del_cuervo", "cumbre_cuervo"]}
	for boss in by_boss:
		if has_defeated(boss):
			for m in by_boss[boss]:
				if not out.has(m):
					out.append(m)
	if str(story_flags.get("arma_caliz", "")) != "" and not out.has("santuario_caliz"):
		out.append("santuario_caliz")
	return out

func has_defeated(enemy_id: String) -> bool:
	var list = story_flags.get("defeated", [])
	return list is Array and list.has(enemy_id)

func mark_defeated(enemy_id: String) -> void:
	var list = story_flags.get("defeated", [])
	if not list is Array:
		list = []
	if not list.has(enemy_id):
		list.append(enemy_id)
	story_flags["defeated"] = list

func has_received_starter_kit() -> bool:
	return starter_kit_received

func mark_starter_kit_received() -> void:
	starter_kit_received = true

func _equipment_to_dictionary() -> Dictionary:
	var result := {}
	for slot in EQUIP_SLOTS:
		if equipment.get(slot, "") != "":
			result[slot] = equipment[slot]
	if starter_kit_received:
		result["starter_kit"] = "1"
	return result

# --- MÉTODOS DE CÁLCULO ---
func get_max_hp() -> int:
	return int((50 + (get_total_strength() * 10) + equip_hp) * _pct("hp_pct"))

func get_max_mp() -> int:
	return int((20 + (get_total_magic() * 8) + equip_mp) * _pct("mp_pct"))

func get_attack() -> int:
	return int(((get_total_strength() * 2) + equip_attack) * _pct("atk_pct"))

func get_defense() -> int:
	return int((int((get_total_strength() * 0.5) + (get_total_agility() * 0.5)) + equip_defense) * _pct("def_pct"))

func get_evasion() -> float:
	return get_total_agility() * 0.5 + get_passive_bonus("evasion")

func get_crit_chance() -> float:
	return (get_total_agility() * 0.3) + (get_total_magic() * 0.1) + get_passive_bonus("crit")

# --- CLASES Y PASIVAS ---
# Linaje de la clase actual: [clase actual, padre, abuelo, ...]
func get_class_lineage() -> Array[String]:
	var lineage: Array[String] = []
	var class_id := current_class_id
	while class_id != "" and not lineage.has(class_id):
		lineage.append(class_id)
		class_id = str(DataManager.get_class_data(class_id).get("parent_class_id", ""))
	return lineage

func get_current_class() -> Dictionary:
	return DataManager.get_class_data(current_class_id)

func get_class_name() -> String:
	return str(get_current_class().get("name", current_class_id.capitalize()))

# Las pasivas se acumulan a lo largo del linaje: al evolucionar conservás las de tus clases
# anteriores. La de Marginado solo cuenta mientras seguís siendo Marginado.
func get_active_passives() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for class_id in get_class_lineage():
		if class_id == "marginado" and current_class_id != "marginado":
			continue
		var data: Dictionary = DataManager.get_class_data(class_id)
		if not data.is_empty() and str(data.get("passive_stat", "")) != "":
			result.append(data)
	return result

## Pasivas del equipo puesto (accesorios únicos...): suma de ese efecto en todas las piezas
func get_equipment_passive(key: String) -> int:
	var total := 0
	for s in EQUIP_SLOTS:
		var item := get_equipped_item(s)
		if item:
			total += int(item.passives.get(key, 0))
	return total

func get_passive_bonus(stat: String) -> float:
	var total := 0.0
	for data in get_active_passives():
		var passive_stat := str(data.get("passive_stat", ""))
		if passive_stat == stat or (passive_stat == "all_pct" and stat in ["hp_pct", "mp_pct", "atk_pct", "def_pct"]):
			total += float(data.get("passive_value", 0))
	return total

func _pct(stat: String) -> float:
	return 1.0 + get_passive_bonus(stat) / 100.0

func describe_passive(data: Dictionary) -> String:
	var stat := str(data.get("passive_stat", ""))
	var desc := str(data.get("passive_description", ""))
	if desc != "":
		return desc
	if PASSIVE_LABELS.has(stat):
		return "+%d%s" % [int(data.get("passive_value", 0)), PASSIVE_LABELS[stat] % []]
	return "Sin pasiva"

# --- EVOLUCIÓN DE CLASES ---
func get_branch_level(branch: String) -> int:
	return int(branches.get(branch, {}).get("level", 1))

# Lista de requisitos con su estado: [{ "label", "ok" }]
func get_evolution_checks(target: Dictionary) -> Array[Dictionary]:
	var checks: Array[Dictionary] = []
	var req_level := int(target.get("req_level", 1))
	checks.append({"label": "Nivel %d (tenés %d)" % [req_level, level], "ok": level >= req_level})

	var branch := str(target.get("focus_branch", ""))
	var req_branch := int(target.get("req_branch_level", 1))
	if branch != "" and req_branch > 1:
		checks.append({"label": "Rama %s Nv %d (tenés %d)" % [branch.capitalize(), req_branch, get_branch_level(branch)],
			"ok": get_branch_level(branch) >= req_branch})

	var req_fragments := int(target.get("req_fragments", 0))
	if req_fragments > 0:
		checks.append({"label": "Fragmentos del Cáliz %d (tenés %d)" % [req_fragments, fragments.size()], "ok": fragments.size() >= req_fragments})

	for entry in [["req_fuerza", "Fuerza", strength], ["req_magia", "Mente", magic], ["req_agilidad", "Agilidad", agility]]:
		var needed := int(target.get(entry[0], 0))
		if needed > 0:
			checks.append({"label": "%s %d (tenés %d)" % [entry[1], needed, entry[2]], "ok": int(entry[2]) >= needed})
	return checks

func meets_evolution_requirements(target: Dictionary) -> bool:
	for check in get_evolution_checks(target):
		if not check["ok"]:
			return false
	return true

# Evoluciones posibles desde la clase actual. Las secretas solo aparecen al cumplir sus requisitos.
func get_evolution_options() -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	for data in DataManager.get_child_classes(current_class_id):
		# Las clases por evento (ej. Héroe) no se eligen desde el menú
		if str(data.get("unlock_mode", "evolution")) == "event":
			continue
		if bool(data.get("is_secret", false)) and not meets_evolution_requirements(data):
			continue
		options.append(data)
	return options

func evolve_to(class_id: String) -> bool:
	var target: Dictionary = DataManager.get_class_data(class_id)
	if target.is_empty() or str(target.get("parent_class_id", "")) != current_class_id:
		return false
	if not meets_evolution_requirements(target):
		return false
	var hp_ratio: float = float(current_hp) / maxi(1, get_max_hp())
	var mp_ratio: float = float(current_mp) / maxi(1, get_max_mp())
	current_class_id = class_id
	# Las nuevas pasivas pueden cambiar los máximos: conservamos el porcentaje actual
	current_hp = int(get_max_hp() * hp_ratio)
	current_mp = int(get_max_mp() * mp_ratio)
	class_changed.emit(class_id)
	stats_changed.emit()
	return true

# Valor total (base + equipo) de una estadística
func get_stat_value(stat_name: String) -> int:
	match stat_name:
		"todas":
			# Las habilidades del Héroe escalan con todo: fuerza, magia y agilidad
			return int((get_total_strength() + get_total_magic() + get_total_agility()) * HERO_ALL_STATS_FACTOR)
		"fuerza":
			return get_total_strength()
		"magia", "mente":
			return get_total_magic()
		"agilidad":
			return get_total_agility()
	return get_total_strength()

func get_base_stat_value(stat_name: String) -> int:
	match stat_name:
		"magia", "mente":
			return magic
		"agilidad":
			return agility
	return strength

# --- PUNTOS DE TÉCNICA ---
func add_tp(amount: int) -> void:
	if amount <= 0:
		return
	current_tp = min(MAX_TP, current_tp + amount)
	tp_changed.emit(current_tp)

func consume_tp(amount: int) -> bool:
	if current_tp >= amount:
		current_tp -= amount
		tp_changed.emit(current_tp)
		return true
	return false

# PT generados por habilidades: aplican la pasiva tp_gain_pct
func add_generated_tp(amount: int) -> void:
	add_tp(int(round(amount * _pct("tp_gain_pct"))))

func reset_tp() -> void:
	current_tp = 0
	tp_changed.emit(current_tp)

# --- HABILIDADES ---
func get_skill_level(skill_id: String) -> int:
	return int(skill_progress.get(skill_id, {}).get("level", 1))

## Usos que le faltan a la habilidad para pasar del nivel actual al siguiente
func get_uses_to_next_level(skill: Dictionary) -> int:
	var table: Array[int] = BASIC_USES_TO_LEVEL if str(skill.get("skill_type", "")) == "basico" else SKILL_USES_TO_LEVEL
	var lvl := get_skill_level(str(skill.get("id", "")))
	return table[clampi(lvl - 1, 0, table.size() - 1)]

func get_skill_uses(skill_id: String) -> int:
	return int(skill_progress.get(skill_id, {}).get("uses", 0))

func get_skill_multiplier(skill_id: String) -> float:
	return 1.0 + SKILL_LEVEL_BONUS * (get_skill_level(skill_id) - 1)

# Daño bruto de una habilidad: (poder base + estadística de escalado x 1.5) x nivel de habilidad.
# Suma el ataque de las armas: completo si el arma escala con la misma estadística, la mitad si no.
func get_skill_damage(skill: Dictionary) -> int:
	var skill_id: String = skill.get("id", "")
	var scaling: String = skill.get("scaling_stat", "fuerza")
	var stat := get_stat_value(scaling)
	var base := (int(skill.get("power", 0)) + stat * 1.5) * get_skill_multiplier(skill_id)
	base += get_weapon_attack(scaling)
	if skill.get("skill_type", "") == "magia":
		base *= _pct("magic_pct")
	return maxi(1, int(base))

# --- TIPOS DE HABILIDAD Y EFECTOS ---
# category: ofensiva | estado | potenciacion | recuperacion
#   ofensiva: el Poder es el daño; los efectos usan su propio valor.
#   estado / potenciacion / recuperacion: el Poder es el valor del PRIMER efecto.
const CATEGORY_LABELS: Dictionary = {"ofensiva": "Ofensiva", "estado": "Efecto de estado", "potenciacion": "Potenciación", "recuperacion": "Recuperación"}

# Efectos que el combate entiende. target: enemy (estado sobre el enemigo), self (mejora tuya con turnos),
# instant (al momento) y hit (modifica el golpe).
const EFFECTS: Dictionary = {
	"veneno": {"name": "Veneno", "target": "enemy"},
	"quemadura": {"name": "Quemadura", "target": "enemy"},
	"sangrado": {"name": "Sangrado", "target": "enemy"},
	"vampirico": {"name": "Maldición vampírica", "target": "enemy"},
	"debilitado": {"name": "Debilitado", "target": "enemy"},
	"quebrado": {"name": "Quebrado", "target": "enemy"},
	"ralentizado": {"name": "Ralentizado", "target": "enemy"},
	"marcado": {"name": "Marcado", "target": "enemy"},
	"cegado": {"name": "Cegado", "target": "enemy"},
	"aturdir": {"name": "Aturdido", "target": "enemy"},
	"fuerza": {"name": "Fuerza", "target": "self"},
	"poder_arcano": {"name": "Poder arcano", "target": "self"},
	"guardia": {"name": "Guardia", "target": "self"},
	"evasion": {"name": "Evasión", "target": "self"},
	"critico": {"name": "Crítico", "target": "self"},
	"furia": {"name": "Furia", "target": "self"},
	"regeneracion": {"name": "Regeneración", "target": "self"},
	"flujo_mana": {"name": "Flujo de maná", "target": "self"},
	"escudo": {"name": "Escudo", "target": "self"},
	"espinas": {"name": "Espinas", "target": "self"},
	"contraataque": {"name": "Contraataque", "target": "self"},
	"curar": {"name": "Curar", "target": "instant"},
	"restaurar_mp": {"name": "Maná", "target": "instant"},
	"purificar": {"name": "Purificar", "target": "instant"},
	"disipar": {"name": "Disipar", "target": "instant"},
	"robo_vida": {"name": "Robo de vida", "target": "hit"},
	"robo_mana": {"name": "Robo de maná", "target": "hit"},
	"perforante": {"name": "Perforante", "target": "hit"},
	"ejecucion": {"name": "Ejecución", "target": "hit"},
	"critico_seguro": {"name": "Siempre crítico", "target": "hit"},
	"certero": {"name": "Certero", "target": "hit"},
	"hibrido": {"name": "Híbrido", "target": "hit"},
	"consumir_pt": {"name": "Gasta PT", "target": "hit"},
	"botin": {"name": "Botín", "target": "hit"},
}
# Topes para que nada se rompa
# (los efectos duran todo el combate, así que los topes evitan que se apilen sin fin)
const CAP_PERCENT: Dictionary = {
	"debilitado": 60, "quebrado": 80, "guardia": 70, "aturdir": 90, "cegado": 60, "sangrado": 8,
	"fuerza": 100, "poder_arcano": 100, "furia": 60, "marcado": 60, "critico": 50, "evasion": 40,
	"regeneracion": 10, "flujo_mana": 10, "espinas": 100, "contraataque": 150,
}
const EXECUTE_HP_RATIO: float = 0.35

# --- Tipos de daño y debilidades ---
# Cada habilidad puede tener un tipo (columna element). Si el enemigo es débil a ese tipo, recibe +50%.
const ELEMENTS: Dictionary = {
	"contundente": "Contundente", "cortante": "Cortante", "perforante": "Perforante",
	"fuego": "Fuego", "hielo": "Hielo", "rayo": "Rayo", "sombra": "Sombra", "luz": "Luz",
}
const WEAKNESS_MULT: float = 1.5

func skill_element(skill: Dictionary) -> String:
	var e := str(skill.get("element", "")) if skill.get("element") != null else ""
	return e if ELEMENTS.has(e) else ""

func element_label(element: String) -> String:
	return str(ELEMENTS.get(element, element.capitalize()))

# Debilidades que ya descubriste pegándole a cada enemigo (se guardan en la partida)
func known_weaknesses(enemy_id: String) -> Array:
	var all = story_flags.get("debilidades", {})
	return (all.get(enemy_id, []) as Array).duplicate() if all is Dictionary and all.get(enemy_id) is Array else []

## Devuelve true si es la primera vez que la descubrís
func discover_weakness(enemy_id: String, element: String) -> bool:
	var all = story_flags.get("debilidades", {})
	if not all is Dictionary:
		all = {}
	var list: Array = all.get(enemy_id, []) if all.get(enemy_id) is Array else []
	if list.has(element):
		return false
	list.append(element)
	all[enemy_id] = list
	story_flags["debilidades"] = all
	return true

func get_skill_category(skill: Dictionary) -> String:
	var c := str(skill.get("category", ""))
	if CATEGORY_LABELS.has(c):
		return c
	# Habilidades viejas sin categoría
	match str(skill.get("effect_type", "none")):
		"buff_atk", "buff_def", "buff_atk_def", "buff_magic", "buff_evasion", "buff_crit", "buff_evasion_crit":
			return "potenciacion"
		"heal", "mp_restore":
			return "recuperacion"
	return "ofensiva"

# Lista de efectos de la habilidad. Si no es ofensiva, el primero toma su valor del Poder.
func get_skill_effects(skill: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw = skill.get("effects", [])
	if raw is Array:
		for e in raw:
			if e is Dictionary and EFFECTS.has(str(e.get("type", ""))):
				result.append({"type": str(e["type"]), "value": int(e.get("value", 0)), "turns": int(e.get("turns", 0))})
	if result.is_empty():
		result = _legacy_effects(skill)
	if not result.is_empty() and get_skill_category(skill) != "ofensiva":
		result[0]["value"] = int(skill.get("power", result[0]["value"]))
	return result

func _legacy_effects(skill: Dictionary) -> Array[Dictionary]:
	var v := int(skill.get("effect_value", 0))
	var t := int(skill.get("effect_turns", 0))
	var p := int(skill.get("power", 0))
	var map := {
		"debuff_def": [["quebrado", 20, t]], "debuff_atk": [["debilitado", 20, t]],
		"buff_atk": [["fuerza", p, t]], "buff_def": [["guardia", p, t]], "buff_atk_def": [["fuerza", p, t], ["guardia", p, t]],
		"buff_magic": [["poder_arcano", v, t]], "buff_evasion": [["evasion", v, t]], "buff_crit": [["critico", v, t]],
		"buff_evasion_crit": [["evasion", v, t], ["critico", v, t]], "heal": [["curar", 25, 0]], "mp_restore": [["restaurar_mp", v, 0]],
		"poison": [["veneno", maxi(1, p / 2), t]], "stun": [["aturdir", v, maxi(1, t)]], "lifesteal": [["robo_vida", v, 0]], "mana_drain": [["robo_mana", v, 0]],
	}
	var result: Array[Dictionary] = []
	for e in map.get(str(skill.get("effect_type", "none")), []):
		result.append({"type": e[0], "value": e[1], "turns": e[2]})
	return result

# Las que no pegan se resuelven sin tirada de daño
func is_support_skill(skill: Dictionary) -> bool:
	return get_skill_category(skill) != "ofensiva"

# Valor final de un efecto, mejorado por el nivel de la habilidad (y la estadística en daños por turno y escudos)
func get_effect_amount(skill: Dictionary, effect: Dictionary) -> int:
	var mult := get_skill_multiplier(str(skill.get("id", "")))
	var stat := get_stat_value(str(skill.get("scaling_stat", "fuerza")))
	var v := float(effect.get("value", 0))
	var amount: float
	match str(effect.get("type", "")):
		"veneno", "vampirico":
			amount = (v + stat * 0.3) * mult
		"quemadura":
			amount = (v + stat * 0.25) * mult
		"escudo":
			amount = (v + stat * 1.5) * mult
		_:
			amount = v * mult
	var t := str(effect.get("type", ""))
	if CAP_PERCENT.has(t):
		amount = minf(amount, CAP_PERCENT[t])
	return maxi(0, int(round(amount)))

func get_mp_restore_amount(skill: Dictionary) -> int:
	for e in get_skill_effects(skill):
		if e["type"] == "restaurar_mp":
			return maxi(1, int(get_max_mp() * get_effect_amount(skill, e) / 100.0))
	return 0

# Texto de un efecto ya calculado (para la UI y el registro de combate)
func describe_effect(skill: Dictionary, e: Dictionary) -> String:
	var a := get_effect_amount(skill, e)
	# Los efectos duran todo el combate (hasta que alguien los limpie); el aturdir, un turno
	var tt := ""
	match str(e["type"]):
		"veneno": return "Veneno %d/turno%s" % [a, tt]
		"quemadura": return "Quemadura %d/turno, sin regenerar%s" % [a, tt]
		"sangrado": return "Sangrado %d%% de su vida/turno%s" % [a, tt]
		"vampirico": return "Le roba %d de vida/turno%s" % [a, tt]
		"debilitado": return "Debilitado -%d%% de ataque%s" % [a, tt]
		"quebrado": return "Quebrado -%d%% de defensa%s" % [a, tt]
		"ralentizado": return "Ralentizado -%d de evasión%s" % [a, tt]
		"marcado": return "Marcado +%d%% de daño recibido%s" % [a, tt]
		"cegado": return "Cegado: falla %d%% más%s" % [a, tt]
		"aturdir": return "%d%% de aturdir (pierde 1 turno)" % a
		"fuerza": return "+%d%% de daño físico%s" % [a, tt]
		"poder_arcano": return "+%d%% de daño mágico%s" % [a, tt]
		"guardia": return "-%d%% de daño recibido%s" % [a, tt]
		"evasion": return "+%d de evasión%s" % [a, tt]
		"critico": return "+%d de crítico%s" % [a, tt]
		"furia": return "+%d%% de daño, pero recibís +%d%%%s" % [a, a / 2, tt]
		"regeneracion": return "Recuperás %d%% de vida/turno%s" % [a, tt]
		"flujo_mana": return "Recuperás %d%% de maná/turno%s" % [a, tt]
		"escudo": return "Escudo de %d%s" % [a, tt]
		"espinas": return "Devolvés el %d%% del daño%s" % [a, tt]
		"contraataque": return "Al esquivar contraatacás (%d%%)%s" % [a, tt]
		"curar": return "Cura %d de vida" % int(get_max_hp() * a / 100.0)
		"restaurar_mp": return "Recupera %d de maná" % int(get_max_mp() * a / 100.0)
		"purificar": return "Te limpia de todos tus males"
		"disipar": return "Le saca todas sus mejoras al enemigo"
		"robo_vida": return "Roba el %d%% del daño como vida" % a
		"robo_mana": return "Roba el %d%% del daño como maná" % a
		"perforante": return "Ignora el %d%% de la defensa" % a
		"ejecucion": return "+%d%% si le queda poca vida" % a
		"critico_seguro": return "Siempre es crítico"
		"certero": return "No puede fallar"
		"hibrido": return "Suma tu Mente al daño"
		"consumir_pt": return "Gasta todos tus PT: +%d%% de daño cada 100 PT" % a
		"botin": return "+%d%% de oro si lo mata" % a
	return str(e["type"])

func describe_skill_effect(skill: Dictionary) -> String:
	var parts: Array[String] = []
	var hits := maxi(1, int(skill.get("hits", 1)))
	var element := skill_element(skill)
	if element != "" and not is_support_skill(skill):
		parts.append("Daño %s" % element_label(element).to_lower())
	if hits > 1:
		parts.append("%d golpes" % hits)
	for e in get_skill_effects(skill):
		parts.append(describe_effect(skill, e))
	if parts.is_empty():
		return "Solo daño"
	return "  ·  ".join(parts)

# Requisitos de una habilidad: nivel de su rama y, si es exclusiva, pertenecer a esa clase (o haberla sido)
func get_skill_lock_reason(skill: Dictionary) -> String:
	var branch := str(skill.get("class_type", ""))
	var req_branch := int(skill.get("required_branch_level", 1))
	if get_branch_level(branch) < req_branch:
		return "Rama Nv %d" % req_branch
	var req_class := str(skill.get("required_class_id", ""))
	if req_class != "" and not get_class_lineage().has(req_class):
		return "Clase %s" % DataManager.get_class_data(req_class).get("name", req_class.capitalize())
	# Árbol: algunas piden haber subido antes otra habilidad de la rama (las que ya tenés puestas no se bloquean)
	var req_skill := str(skill.get("required_skill_id", "")) if skill.get("required_skill_id") != null else ""
	if req_skill != "" and not is_skill_equipped(str(skill.get("id", ""))):
		var req_level := maxi(1, int(skill.get("required_skill_level", 2)))
		if get_skill_level(req_skill) < req_level:
			return "%s Nv %d" % [DataManager.get_skill(req_skill).get("name", req_skill), req_level]
	return ""

func can_use_skill(skill: Dictionary) -> bool:
	return not skill.is_empty() and get_skill_lock_reason(skill) == ""

# Registra un uso; al llegar a los usos necesarios (get_uses_to_next_level) sube de nivel y da exp a la rama.
func register_skill_use(skill: Dictionary) -> void:
	var skill_id: String = skill.get("id", "")
	if skill_id == "":
		return
	var progress: Dictionary = skill_progress.get(skill_id, {"level": 1, "uses": 0})
	if int(progress["level"]) >= MAX_SKILL_LEVEL:
		skill_progress[skill_id] = progress
		return

	var needed := get_uses_to_next_level(skill)
	progress["uses"] = int(progress["uses"]) + 1
	if int(progress["uses"]) >= needed:
		progress["uses"] = 0
		progress["level"] = int(progress["level"]) + 1
		skill_progress[skill_id] = progress
		skill_leveled_up.emit(skill_id, progress["level"])
		add_branch_exp(skill.get("class_type", ""), BRANCH_EXP_PER_SKILL_LEVEL)
	else:
		skill_progress[skill_id] = progress
	stats_changed.emit()

# --- EQUIPAMIENTO DE HABILIDADES ---
func get_highest_branch_level() -> int:
	var highest := 1
	for branch in BRANCHES:
		highest = maxi(highest, int(branches[branch]["level"]))
	return highest

## Acomoda lo equipado a los 6 espacios libres (las partidas viejas tenían 4 técnicas y 4 magias):
## lo que estaba equipado se reparte en orden en los espacios abiertos; lo que no entra se saca.
func _fit_equipped_to_free_slots() -> void:
	var keep: Array[String] = []
	for key in ["technique_1", "magic_1", "technique_2", "magic_2", "technique_3", "magic_3", "technique_4", "magic_4"]:
		var id := str(equipped_skills.get(key, ""))
		if id != "" and not keep.has(id):
			keep.append(id)
	for key in equipped_skills.keys():
		if key != "basic":
			equipped_skills[key] = ""
	var open := unlocked_free_slots()
	for i in mini(keep.size(), open.size()):
		equipped_skills[open[i]] = keep[i]

## Número del espacio (1..6); el básico es el 0.
func get_slot_index(slot: String) -> int:
	return FREE_SLOTS.find(slot) + 1

func get_slot_unlock_level(slot: String) -> int:
	var i := FREE_SLOTS.find(slot)
	return FREE_SLOT_LEVELS[i] if i >= 0 else 1

func is_slot_unlocked(slot: String) -> bool:
	if slot == "basic":
		return true
	return FREE_SLOTS.has(slot) and level >= get_slot_unlock_level(slot)

func unlocked_free_slots() -> Array[String]:
	var out: Array[String] = []
	for s in FREE_SLOTS:
		if is_slot_unlocked(s):
			out.append(s)
	return out

## Primer espacio abierto y vacío ("" si no hay).
func first_empty_slot() -> String:
	for s in unlocked_free_slots():
		if equipped_skills.get(s, "") == "":
			return s
	return ""

# El básico y el primer espacio nunca quedan vacíos
func is_required_slot(slot: String) -> bool:
	return slot == "basic" or slot == FREE_SLOTS[0]

## Tipo de lo que lleva un espacio: el básico siempre "basico"; los libres, técnica o magia.
func slot_accepts(slot: String, skill_type: String) -> bool:
	if slot == "basic":
		return skill_type == "basico"
	return FREE_SLOTS.has(slot) and skill_type in ["tecnica", "magia"]

func is_skill_equipped(skill_id: String) -> bool:
	return skill_id != "" and equipped_skills.values().has(skill_id)

# Equipa una habilidad del catálogo en un slot compatible.
# Si ya estaba en el slot hermano (ej. Técnica 1 <-> Técnica 2) se intercambian.
func equip_skill(slot: String, skill_id: String) -> bool:
	if not is_slot_unlocked(slot):
		return false
	var skill: Dictionary = DataManager.get_skill(skill_id)
	if skill.is_empty() or not slot_accepts(slot, str(skill.get("skill_type", ""))) or not can_use_skill(skill):
		return false

	var previous: String = equipped_skills[slot]
	for other in equipped_skills.keys():
		if other != slot and equipped_skills[other] == skill_id:
			# Un slot obligatorio (_1 / basic) nunca puede quedar vacío
			if previous == "" and is_required_slot(other):
				return false
			equipped_skills[other] = previous
	equipped_skills[slot] = skill_id
	equipment_changed.emit()
	return true

# Solo los slots secundarios se pueden vaciar
func unequip_slot(slot: String) -> void:
	if SLOT_TYPES.has(slot) and not is_required_slot(slot):
		equipped_skills[slot] = ""
		equipment_changed.emit()

# --- RECARGA DE HABILIDADES (en combate) ---
## Después de usar una técnica o magia hay que esperar unos turnos para repetirla:
## 1 turno las de rama, 2 las de Nv 4 de rama y las exclusivas de clase. El básico y la ulti, nada.
## Si el catálogo trae "cooldown", manda ese valor.
var skill_cooldowns: Dictionary = {}

func get_skill_cooldown(skill: Dictionary) -> int:
	var t := str(skill.get("skill_type", ""))
	if t == "basico" or t == "ulti" or str(skill.get("required_class_id", "")) == "heroe":
		return 0
	if skill.get("cooldown") != null and str(skill.get("cooldown")) != "":
		return maxi(0, int(skill.get("cooldown")))
	if str(skill.get("required_class_id", "")) != "" or int(skill.get("required_branch_level", 1)) >= 4:
		return 2
	return 1

## Turnos que faltan para poder usarla de nuevo (0 = lista).
func skill_turns_left(skill_id: String) -> int:
	return maxi(0, int(skill_cooldowns.get(skill_id, 0)))

func start_skill_cooldown(skill: Dictionary) -> void:
	var cd := get_skill_cooldown(skill)
	if cd > 0:
		skill_cooldowns[str(skill.get("id", ""))] = cd + 1

## Al empezar cada turno tuyo
func tick_skill_cooldowns() -> void:
	for id in skill_cooldowns.keys():
		skill_cooldowns[id] = int(skill_cooldowns[id]) - 1
		if int(skill_cooldowns[id]) <= 0:
			skill_cooldowns.erase(id)

func reset_skill_cooldowns() -> void:
	skill_cooldowns.clear()

# --- RAMAS ---
const MAX_BRANCH_LEVEL: int = 4

func get_branch_exp_to_next(branch_level: int) -> int:
	return branch_level + 2

# --- EXPERIENCIA POR ENEMIGO ---
func get_xp_multiplier(enemy_level: int) -> float:
	var diff := level - enemy_level
	if diff > 0:
		return maxf(XP_MIN_MULTIPLIER, pow(XP_PENALTY_PER_LEVEL, diff))
	return minf(XP_MAX_MULTIPLIER, 1.0 + XP_BONUS_PER_LEVEL * -diff)

func get_xp_for_enemy(base_xp: int, enemy_level: int) -> int:
	return maxi(1, int(round(base_xp * get_xp_multiplier(enemy_level))))

# --- FRAGMENTOS DEL CÁLIZ ---
func has_fragment(fragment_id: String) -> bool:
	return fragments.has(fragment_id)

func add_fragment(fragment_id: String) -> bool:
	if fragment_id == "" or fragments.has(fragment_id):
		return false
	fragments.append(fragment_id)
	fragment_obtained.emit(fragment_id)
	stats_changed.emit()
	return true

# --- DESPERTAR DEL HÉROE ---
# El Héroe despierta en la pelea contra el jefe final si nunca cambiaste de clase.
# --- ULTIS ---
## La ulti de tu clase actual ({} si no tiene: el Marginado no tiene)
func get_class_ulti() -> Dictionary:
	for skill in DataManager.skills.values():
		if str(skill.get("skill_type", "")) == "ulti" and str(skill.get("required_class_id", "")) == current_class_id:
			return skill
	return {}

## Multiplicador de la ulti según los PT que tengas: 100 PT = x1, 200 PT = x1,5
func get_ulti_multiplier(tp: int = -1) -> float:
	var points := current_tp if tp < 0 else tp
	return 1.0 + ULTI_MAX_BONUS * clampf((points - ULTI_MIN_TP) / float(MAX_TP - ULTI_MIN_TP), 0.0, 1.0)

## Habilidades propias de la clase actual que se suman como quinta opción (por ahora, las del Héroe)
func get_class_extra_skill(skill_type: String) -> Dictionary:
	if current_class_id != "heroe":
		return {}
	for skill in DataManager.skills.values():
		if str(skill.get("required_class_id", "")) == "heroe" and str(skill.get("skill_type", "")) == skill_type:
			return skill
	return {}

## El ataque básico que se usa en combate: el del Héroe reemplaza al equipado
func get_basic_skill() -> Dictionary:
	var hero_basic := get_class_extra_skill("basico")
	if not hero_basic.is_empty():
		return hero_basic
	return DataManager.get_skill(equipped_skills.get("basic", ""))

func can_awaken_hero() -> bool:
	return current_class_id == "marginado" and not DataManager.get_class_data("heroe").is_empty()

func awaken_hero() -> bool:
	if not can_awaken_hero():
		return false
	current_class_id = "heroe"
	current_hp = get_max_hp()
	current_mp = get_max_mp()
	class_changed.emit("heroe")
	stats_changed.emit()
	return true

func add_branch_exp(branch: String, amount: int) -> void:
	if not branches.has(branch):
		return
	var data: Dictionary = branches[branch]
	if int(data["level"]) >= MAX_BRANCH_LEVEL:
		data["exp"] = 0
		return
	data["exp"] = int(data["exp"]) + amount
	while int(data["level"]) < MAX_BRANCH_LEVEL and int(data["exp"]) >= get_branch_exp_to_next(int(data["level"])):
		data["exp"] = int(data["exp"]) - get_branch_exp_to_next(int(data["level"]))
		data["level"] = int(data["level"]) + 1
		branch_leveled_up.emit(branch, data["level"])
	stats_changed.emit()

# --- ASIGNACIÓN DE ATRIBUTOS ---
func add_stat_point(stat_name: String) -> bool:
	if stat_points <= 0:
		return false
		
	match stat_name:
		"fuerza":
			strength += 1
		"magia":
			magic += 1
		"agilidad":
			agility += 1
		_:
			return false
			
	stat_points -= 1
	stats_changed.emit()
	return true

# --- GESTIÓN DE ESTADO ---
func heal(amount: int) -> void:
	current_hp = min(get_max_hp(), current_hp + amount)
	stats_changed.emit()

func take_damage(amount: int) -> void:
	current_hp = max(0, current_hp - amount)
	stats_changed.emit()

func consume_mp(amount: int) -> bool:
	if current_mp >= amount:
		current_mp -= amount
		stats_changed.emit()
		return true
	return false

func add_xp(amount: int) -> void:
	current_xp += amount
	while current_xp >= xp_to_next_level:
		current_xp -= xp_to_next_level
		level += 1
		stat_points += STAT_POINTS_PER_LEVEL
		xp_to_next_level = xp_for_level(level)
		current_hp = get_max_hp()
		current_mp = get_max_mp()
	stats_changed.emit()

# --- CARGAR Y GUARDAR DATOS (SERIALIZACIÓN LIMPIA) ---

# Carga directa de la respuesta JSON proveniente de Go / Next.js
func load_from_dictionary(data: Dictionary) -> void:
	level = data.get("level", 1)
	current_xp = data.get("experience", 0)
	strength = data.get("fuerza", 10)
	magic = data.get("magia", 10)
	agility = data.get("agilidad", 10)
	stat_points = data.get("stat_points", 0)

	var class_id = data.get("current_class_id", "")
	current_class_id = class_id if class_id is String and class_id != "" else "marginado"

	for branch in BRANCHES:
		var prefix: String = BRANCH_SAVE_PREFIX[branch]
		branches[branch] = {
			"level": clampi(int(data.get(prefix + "_level", 1)), 1, MAX_BRANCH_LEVEL),
			"exp": int(data.get(prefix + "_exp", 0)),
		}

	current_tp = clampi(int(data.get("current_tp", 0)), 0, MAX_TP)

	fragments.clear()
	var saved_fragments = data.get("fragments", [])
	if saved_fragments is Array:
		for f in saved_fragments:
			if str(f) != "" and not fragments.has(str(f)):
				fragments.append(str(f))

	# La exp de rama ahora son puntos chicos: si una partida vieja trae más, se recorta
	for branch in BRANCHES:
		var b: Dictionary = branches[branch]
		b["exp"] = clampi(int(b["exp"]), 0, get_branch_exp_to_next(int(b["level"])) - 1)

	# Equipados: si el server tiene una fila guardada (básico presente), es la fuente de verdad
	# y los slots opcionales en null quedan vacíos. Si no, se mantienen los iniciales.
	var saved_basic = data.get("equipped_basic_id", null)
	if saved_basic is String and saved_basic != "":
		for slot in equipped_skills.keys():
			var value = data.get("equipped_" + slot + "_id", null)
			if value is String and value != "":
				equipped_skills[slot] = value
			elif not is_required_slot(slot):
				equipped_skills[slot] = ""

	_fit_equipped_to_free_slots()

	# Niveles y usos de cada habilidad
	var saved_progress = data.get("skill_progress", null)
	if saved_progress is Array:
		skill_progress.clear()
		for entry in saved_progress:
			if entry is Dictionary and str(entry.get("skill_id", "")) != "":
				skill_progress[str(entry["skill_id"])] = {
					"level": clampi(int(entry.get("current_level", 1)), 1, MAX_SKILL_LEVEL),
					"uses": maxi(0, int(entry.get("use_count", 0))),
				}

	gold = maxi(0, int(data.get("gold", STARTING_GOLD)))
	var flags = data.get("story_flags", {})
	story_flags = flags.duplicate(true) if flags is Dictionary else {}
	bestiary.clear()
	var saved_bestiary = data.get("bestiary", {})
	if saved_bestiary is Dictionary:
		for k in saved_bestiary:
			bestiary[str(k)] = maxi(0, int(saved_bestiary[k]))
	bestiary_changed.emit()
	gold_changed.emit(gold)
	# Antes se daban 3 puntos por nivel; ahora 4. Las partidas viejas reciben la diferencia una vez.
	if not bool(story_flags.get("puntos_4_por_nivel", false)):
		story_flags["puntos_4_por_nivel"] = true
		stat_points += (STAT_POINTS_PER_LEVEL - 3) * maxi(0, level - 1)

	# Equipo puesto (si el server no lo mandó, se deja como está)
	var saved_equipment = data.get("equipment", null)
	if saved_equipment is Dictionary:
		equipment.clear()
		for slot in EQUIP_SLOTS:
			var item_id = saved_equipment.get(slot, "")
			if item_id is String and item_id != "":
				equipment[slot] = item_id
		starter_kit_received = saved_equipment.has("starter_kit") or not equipment.is_empty()
		_equip_cache_valid = false
		gear_changed.emit()

	# Recalcular la experiencia requerida según el nivel cargado
	xp_to_next_level = xp_for_level(level)

	current_hp = get_max_hp()
	current_mp = get_max_mp()
	stats_changed.emit()

# Exporta los datos formateados listos para enviar por POST/PATCH
func to_dictionary() -> Dictionary:
	return {
		"level": level,
		"experience": current_xp,
		"fuerza": strength,
		"magia": magic,
		"agilidad": agility,
		"stat_points": stat_points,
		"current_class_id": current_class_id,
		"warrior_level": branches["guerrero"]["level"],
		"warrior_exp": branches["guerrero"]["exp"],
		"mage_level": branches["mago"]["level"],
		"mage_exp": branches["mago"]["exp"],
		"assassin_level": branches["asesino"]["level"],
		"assassin_exp": branches["asesino"]["exp"],
		"current_tp": current_tp,
		"skill_progress": _skill_progress_to_array(),
		"fragments": fragments.duplicate(),
		"equipment": _equipment_to_dictionary(),
		"gold": gold,
		"story_flags": story_flags.duplicate(true),
		"bestiary": bestiary.duplicate(),
	}.merged(_equipped_to_dictionary())

func _skill_progress_to_array() -> Array:
	var result := []
	for skill_id in skill_progress.keys():
		var progress: Dictionary = skill_progress[skill_id]
		result.append({
			"skill_id": skill_id,
			"current_level": int(progress.get("level", 1)),
			"use_count": int(progress.get("uses", 0)),
		})
	return result

func _equipped_to_dictionary() -> Dictionary:
	var result := {}
	for slot in equipped_skills.keys():
		result["equipped_" + slot + "_id"] = equipped_skills[slot]
	return result

func reset_to_defaults() -> void:
	strength = 10
	magic = 10
	agility = 10
	stat_points = 0
	current_xp = 0
	level = 1
	current_class_id = "marginado"
	for branch in BRANCHES:
		branches[branch] = {"level": 1, "exp": 0}
	skill_progress.clear()
	fragments.clear()
	equipment.clear()
	starter_kit_received = false
	_equip_cache_valid = false
	current_tp = 0
	gold = STARTING_GOLD
	story_flags = {"puntos_4_por_nivel": true}  # las partidas nuevas ya nacen con 4 por nivel
	bestiary.clear()
	bestiary_changed.emit()
	if not _default_equipped_skills.is_empty():
		equipped_skills = _default_equipped_skills.duplicate()
	gear_changed.emit()
	equipment_changed.emit()
	gold_changed.emit(gold)
	
	xp_to_next_level = xp_for_level(1)
	current_hp = get_max_hp()
	current_mp = get_max_mp()
	stats_changed.emit()
