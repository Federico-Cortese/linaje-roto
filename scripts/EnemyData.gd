class_name EnemyData
extends Resource

## Datos de un enemigo. Normalmente se arma desde el catálogo del servidor (from_dict),
## que se administra en la pestaña Enemigos del Backoffice.

@export var id: String = "slime"
@export var name: String = "Slime"
@export_multiline var description: String = ""
@export var level: int = 1
@export var sprite: Texture2D
@export var max_hp: int = 40
@export var attack: int = 10
@export var defense: int = 2
@export var evasion: float = 5.0
@export var crit_chance: float = 3.0
@export var xp_reward: int = 25
## none | double_attack | poison_attack | physical_resist | magic_resist | regen | tp_steal | curse
@export var trait_type: String = "none"
@export var trait_value: int = 0
@export var zone_id: String = ""
@export var is_boss: bool = false
@export var is_final_boss: bool = false
@export var drops_fragment: bool = false
@export var gold_reward: int = 0
@export var family: String = "bestia"
## Botín: [{"item_id", "chance", "min_qty", "max_qty"}]
@export var drops: Array = []
## Movimientos especiales (además del golpe básico). Cada uno:
## {"id", "name", "power" (x ataque; 0 = sin daño), "hits", "chance", "phase" (0 siempre, 2 solo en segunda fase),
##  "ultimate" (solo jefes: se usa al pasar a la segunda fase), "effects": [{"type", "value"}], "text"}
@export var moves: Array = []
## Efectos que no le hacen nada (ej. ["veneno"]). Los jefes siempre son inmunes a aturdir.
@export var immunities: Array = []
## Tipos de daño que le pegan +50% (ej. ["fuego", "contundente"])
@export var weaknesses: Array = []

func is_weak_to(element: String) -> bool:
	return element != "" and weaknesses.has(element)

func is_immune(effect_type: String) -> bool:
	if effect_type == "aturdir" and is_boss:
		return true
	return immunities.has(effect_type)

static func from_dict(data: Dictionary) -> EnemyData:
	var e := EnemyData.new()
	e.id = str(data.get("id", "enemy"))
	e.name = str(data.get("name", e.id))
	e.description = str(data.get("description", ""))
	e.level = maxi(1, int(data.get("level", 1)))
	e.max_hp = maxi(1, int(data.get("max_hp", 30)))
	e.attack = int(data.get("attack", 10))
	e.defense = int(data.get("defense", 0))
	e.evasion = float(data.get("evasion", 5.0))
	e.crit_chance = float(data.get("crit_chance", 3.0))
	e.xp_reward = int(data.get("xp_reward", 10))
	e.trait_type = str(data.get("trait", "none"))
	e.trait_value = int(data.get("trait_value", 0))
	e.zone_id = str(data.get("zone_id", ""))
	e.is_boss = bool(data.get("is_boss", false))
	e.is_final_boss = bool(data.get("is_final_boss", false))
	e.drops_fragment = bool(data.get("drops_fragment", false))
	e.gold_reward = int(data.get("gold_reward", 0))
	e.family = str(data.get("family", "bestia"))
	var raw_drops = data.get("drops", [])
	e.drops = raw_drops if raw_drops is Array else []
	var raw_moves = data.get("moves", [])
	e.moves = raw_moves.filter(func(m): return m is Dictionary) if raw_moves is Array else []
	var raw_imm = data.get("immunities", [])
	e.immunities = raw_imm.map(func(x): return str(x)) if raw_imm is Array else []
	var raw_weak = data.get("weaknesses", [])
	e.weaknesses = raw_weak.map(func(x): return str(x)) if raw_weak is Array else []
	# Sprite: el del backoffice (ruta res://) o el del juego por id (assets/art/battle/enemy_<id>.png).
	# La hoja tiene 2 cuadros en fila.
	var sprite_path := str(data.get("sprite", ""))
	var by_id := "res://assets/art/battle/enemy_%s.png" % e.id
	if sprite_path != "" and ResourceLoader.exists(sprite_path):
		e.sprite = load(sprite_path)
	elif ResourceLoader.exists(by_id):
		e.sprite = load(by_id)
	else:
		e.sprite = load("res://assets/art/battle/enemy_slime.png")
	return e
