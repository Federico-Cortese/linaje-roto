class_name Item
extends Resource

# Categorías de objetos
enum ItemType { CONSUMABLE, EQUIPMENT, MISC }

@export var id: String = ""
@export var name: String = ""
@export_multiline var description: String = ""
@export var icon: Texture2D
@export var type: ItemType = ItemType.CONSUMABLE

# --- PROPIEDADES DE CONSUMIBLES ---
@export var heal_amount: int = 0
@export var mana_amount: int = 0

# --- PROPIEDADES DE EQUIPAMIENTO ---
@export var bonus_hp: int = 0
@export var bonus_mp: int = 0
@export var bonus_attack: int = 0
@export var bonus_defense: int = 0
@export var bonus_evasion: float = 0.0
@export var bonus_crit: float = 0.0

# Función para ejecutar el efecto del objeto
func use() -> bool:
	match type:
		ItemType.CONSUMABLE:
			if heal_amount > 0:
				CharacterStats.heal(heal_amount)
			if mana_amount > 0:
				CharacterStats.restore_mp(mana_amount)
			return true # Se consumió con éxito
		ItemType.EQUIPMENT:
			# Aquí conectaremos la lógica de equipar más adelante
			return false
	return false
