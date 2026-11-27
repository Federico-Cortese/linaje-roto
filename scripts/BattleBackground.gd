extends Sprite2D

## Fondo de combate animado. battle.gd sigue poniendo el PNG de la zona (bg_*.png); si
## existe su hoja "bg_*_anim.png" (cuadros de frame_size hechos por tools/art/fondos_combate.py),
## este script la pone en su lugar y la pasa en loop. No dibuja nada.

@export var fps: float = 12.0
@export var frame_size: Vector2i = Vector2i(320, 180)

var _time := 0.0
var _count := 0
var _swapping := false

func _ready() -> void:
	texture_changed.connect(_on_texture_changed)
	_on_texture_changed()

func _on_texture_changed() -> void:
	if _swapping or texture == null:
		return
	var path := texture.resource_path
	if path.ends_with("_anim.png"):
		return
	frame = 0
	var anim := path.get_basename() + "_anim.png"
	if path == "" or not ResourceLoader.exists(anim):
		hframes = 1
		vframes = 1
		_count = 0
		set_process(false)
		return
	var sheet: Texture2D = load(anim)
	_swapping = true
	texture = sheet
	_swapping = false
	hframes = floori(float(sheet.get_width()) / frame_size.x)
	vframes = floori(float(sheet.get_height()) / frame_size.y)
	_count = hframes * vframes
	_time = 0.0
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	frame = int(_time * fps) % _count
