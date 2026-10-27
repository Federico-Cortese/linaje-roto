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
## none | double_attack | poison_attack | physical_resist | regen | tp_steal
@export var trait_type: String = "none"
@export var trait_value: int = 0
@export var zone_id: String = ""
@export var is_boss: bool = false
@export var is_final_boss: bool = false
@export var drops_fragment: bool = false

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
	var sprite_path := str(data.get("sprite", ""))
	if sprite_path != "" and ResourceLoader.exists(sprite_path):
		e.sprite = load(sprite_path)
	return e
