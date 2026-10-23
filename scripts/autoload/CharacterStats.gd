extends Node

signal stats_changed
signal tp_changed(current_tp: int)
signal skill_leveled_up(skill_id: String, new_level: int)
signal branch_leveled_up(branch: String, new_level: int)
signal equipment_changed
signal class_changed(class_id: String)

# --- PUNTOS DE TÉCNICA (PT) ---
const MAX_TP: int = 200

# --- PROGRESIÓN DE HABILIDADES Y RAMAS ---
const USES_PER_SKILL_LEVEL: int = 20       # usos necesarios para subir una habilidad de nivel
const MAX_SKILL_LEVEL: int = 3
const BRANCH_EXP_PER_SKILL_LEVEL: int = 50 # exp de rama que da cada nivel de habilidad
const SKILL_LEVEL_BONUS: float = 0.25      # +25% de potencia por nivel de habilidad
const BRANCHES: Array[String] = ["guerrero", "mago", "asesino"]
# Prefijo de cada rama en player_saves (warrior_level, mage_level, assassin_level)
const BRANCH_SAVE_PREFIX: Dictionary = {"guerrero": "warrior", "mago": "mage", "asesino": "assassin"}

# Experiencia y Nivel
var level: int = 1
var current_xp: int = 0
var xp_to_next_level: int = 100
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

# Hasta 4 técnicas y 4 magias. Cada slot se abre con este nivel general.
const SLOT_UNLOCK_LEVELS: Dictionary = {1: 1, 2: 5, 3: 15, 4: 30}
const MAX_SLOTS_PER_TYPE: int = 4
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

# Progreso por habilidad: { skill_id: {"level": int, "uses": int} }
var skill_progress: Dictionary = {}

# Equipamiento
var equip_hp: int = 0
var equip_mp: int = 0
var equip_attack: int = 0
var equip_defense: int = 0

func _ready() -> void:
	current_hp = get_max_hp()
	current_mp = get_max_mp()

# --- MÉTODOS DE CÁLCULO ---
func get_max_hp() -> int:
	return int((50 + (strength * 10) + equip_hp) * _pct("hp_pct"))

func get_max_mp() -> int:
	return int((20 + (magic * 8) + equip_mp) * _pct("mp_pct"))

func get_attack() -> int:
	return int(((strength * 2) + equip_attack) * _pct("atk_pct"))

func get_defense() -> int:
	return int((int((strength * 0.5) + (agility * 0.5)) + equip_defense) * _pct("def_pct"))

func get_evasion() -> float:
	return agility * 0.5 + get_passive_bonus("evasion")

func get_crit_chance() -> float:
	return (agility * 0.3) + (magic * 0.1) + get_passive_bonus("crit")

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

func get_stat_value(stat_name: String) -> int:
	match stat_name:
		"fuerza":
			return strength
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

func get_skill_uses(skill_id: String) -> int:
	return int(skill_progress.get(skill_id, {}).get("uses", 0))

func get_skill_multiplier(skill_id: String) -> float:
	return 1.0 + SKILL_LEVEL_BONUS * (get_skill_level(skill_id) - 1)

# Daño bruto de una habilidad: (poder base + estadística de escalado x 1.5) x nivel de habilidad.
# Las físicas (básico/técnica) suman además el ataque del equipamiento.
func get_skill_damage(skill: Dictionary) -> int:
	var skill_id: String = skill.get("id", "")
	var stat := get_stat_value(skill.get("scaling_stat", "fuerza"))
	var base := (int(skill.get("power", 0)) + stat * 1.5) * get_skill_multiplier(skill_id)
	if skill.get("skill_type", "") != "magia":
		base += equip_attack
	else:
		base *= _pct("magic_pct")
	return maxi(1, int(base))

# Requisitos de una habilidad: nivel de su rama y, si es exclusiva, pertenecer a esa clase (o haberla sido)
func get_skill_lock_reason(skill: Dictionary) -> String:
	var branch := str(skill.get("class_type", ""))
	var req_branch := int(skill.get("required_branch_level", 1))
	if get_branch_level(branch) < req_branch:
		return "Rama Nv %d" % req_branch
	var req_class := str(skill.get("required_class_id", ""))
	if req_class != "" and not get_class_lineage().has(req_class):
		return "Clase %s" % DataManager.get_class_data(req_class).get("name", req_class.capitalize())
	return ""

func can_use_skill(skill: Dictionary) -> bool:
	return not skill.is_empty() and get_skill_lock_reason(skill) == ""

# Potencia de buffs/debuffs: (poder base + estadística de escalado x 0.5) x nivel de habilidad.
func get_skill_effect_power(skill: Dictionary) -> int:
	var skill_id: String = skill.get("id", "")
	var stat := get_stat_value(skill.get("scaling_stat", "fuerza"))
	return maxi(1, int((int(skill.get("power", 0)) + stat * 0.5) * get_skill_multiplier(skill_id)))

# Registra un uso; al llegar a USES_PER_SKILL_LEVEL sube de nivel y da exp a la rama.
func register_skill_use(skill: Dictionary) -> void:
	var skill_id: String = skill.get("id", "")
	if skill_id == "":
		return
	var progress: Dictionary = skill_progress.get(skill_id, {"level": 1, "uses": 0})
	if int(progress["level"]) >= MAX_SKILL_LEVEL:
		skill_progress[skill_id] = progress
		return

	progress["uses"] = int(progress["uses"]) + 1
	if int(progress["uses"]) >= USES_PER_SKILL_LEVEL:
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

func get_slot_index(slot: String) -> int:
	if slot == "basic":
		return 1
	return int(slot.get_slice("_", slot.get_slice_count("_") - 1))

func get_slot_unlock_level(slot: String) -> int:
	return int(SLOT_UNLOCK_LEVELS.get(get_slot_index(slot), 1))

func is_slot_unlocked(slot: String) -> bool:
	return SLOT_TYPES.has(slot) and level >= get_slot_unlock_level(slot)

# Slots obligatorios: básico, técnica 1 y magia 1 nunca quedan vacíos
func is_required_slot(slot: String) -> bool:
	return get_slot_index(slot) == 1

func is_skill_equipped(skill_id: String) -> bool:
	return skill_id != "" and equipped_skills.values().has(skill_id)

# Equipa una habilidad del catálogo en un slot compatible.
# Si ya estaba en el slot hermano (ej. Técnica 1 <-> Técnica 2) se intercambian.
func equip_skill(slot: String, skill_id: String) -> bool:
	if not is_slot_unlocked(slot):
		return false
	var skill: Dictionary = DataManager.get_skill(skill_id)
	if skill.is_empty() or skill.get("skill_type", "") != SLOT_TYPES[slot] or not can_use_skill(skill):
		return false

	var previous: String = equipped_skills[slot]
	for other in SLOT_TYPES.keys():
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

# --- RAMAS ---
func get_branch_exp_to_next(branch_level: int) -> int:
	return 100 * branch_level

func add_branch_exp(branch: String, amount: int) -> void:
	if not branches.has(branch):
		return
	var data: Dictionary = branches[branch]
	data["exp"] = int(data["exp"]) + amount
	while int(data["exp"]) >= get_branch_exp_to_next(int(data["level"])):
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
		stat_points += 3
		xp_to_next_level = int(xp_to_next_level * 1.5)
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
			"level": maxi(1, int(data.get(prefix + "_level", 1))),
			"exp": int(data.get(prefix + "_exp", 0)),
		}

	current_tp = clampi(int(data.get("current_tp", 0)), 0, MAX_TP)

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

	# Recalcular la experiencia requerida según el nivel cargado
	xp_to_next_level = 100
	for i in range(1, level):
		xp_to_next_level = int(xp_to_next_level * 1.5)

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
	current_tp = 0
	
	xp_to_next_level = 100
	current_hp = get_max_hp()
	current_mp = get_max_mp()
	stats_changed.emit()
