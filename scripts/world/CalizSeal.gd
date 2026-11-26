extends Node2D

## Losa con un cáliz tallado al lado del pozo de Raíz Baja. Tiene cinco huecos: cada
## Fragmento del Cáliz que juntás hace brillar uno. Con los cinco se abre y baja al
## Santuario del Cáliz (`target_map`). El dibujo es una hoja de 6 cuadros (0 a 5 puestos).

const REQUIRED: int = 5

@export var target_map: String = "santuario_caliz"
@export var target_spawn: String = "start"
@export var interact_label: String = "Mirar la losa"

@onready var sprite: Sprite2D = $Sprite
@onready var glow: Sprite2D = get_node_or_null("Glow")

var _busy := false

func _ready() -> void:
	add_to_group("interactable")
	CharacterStats.fragment_obtained.connect(func(_id): _refresh())
	_refresh()
	if glow:
		var t := create_tween().set_loops()
		t.tween_property(glow, "modulate:a", 0.35, 0.9).set_trans(Tween.TRANS_SINE)
		t.tween_property(glow, "modulate:a", 1.0, 0.9).set_trans(Tween.TRANS_SINE)

func is_open() -> bool:
	return CharacterStats.fragments.size() >= REQUIRED

func _refresh() -> void:
	sprite.frame = mini(CharacterStats.fragments.size(), REQUIRED)
	if glow:
		glow.visible = is_open()
	interact_label = "Bajar" if is_open() else "Mirar la losa"

func interact(_player: Node2D) -> void:
	if _busy:
		return
	_busy = true
	var count := mini(CharacterStats.fragments.size(), REQUIRED)
	if not is_open():
		var lines: Array = [["", "Una losa vieja al lado del pozo, con un cáliz tallado. Alrededor tiene cinco huecos con forma de esquirla. (%d de %d brillan)" % [count, REQUIRED]]]
		if count == 0:
			lines.append(["Moco", "Cinco huecos. Yo no tengo nada con forma de esquirla. Tengo forma de gota, que es parecido pero no."])
		else:
			lines.append(["Moco", "Cada fragmento que juntás enciende un hueco. Cuando estén los cinco... algo va a pasar. O nada. Pero yo apuesto a algo."])
		await Dialog.say_lines(lines)
		_busy = false
		return
	if not bool(CharacterStats.get_flag("santuario_abierto", false)):
		CharacterStats.set_flag("santuario_abierto", true)
		AudioManager.play_sfx("fragment")
		await Dialog.say_lines([
			["", "Los cinco fragmentos brillan a la vez. La losa tiembla, se corre sola y deja ver una escalera que baja por debajo del pozo."],
			["Moco", "¿Una escalera secreta abajo del pozo? Yo tiré monedas ahí durante años. Quiero mis monedas."]])
	var choice: int = await Dialog.ask("", "La escalera baja al Santuario del Cáliz.", ["Bajar", "Todavía no"])
	_busy = false
	if choice == 0:
		GameFlow.go_to_map(target_map, target_spawn)
