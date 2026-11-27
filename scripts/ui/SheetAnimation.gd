class_name SheetAnimation
extends TextureRect

## Muestra cuadros ya dibujados por tools/art (no dibuja nada en tiempo de ejecución).
## Las hojas son cuadros de frame_size puestos de izquierda a derecha y de arriba abajo.
## Dos usos:
## - Título: intro_sheet se ve una vez y después loop_sheet queda en loop (se configuran en la escena).
## - Viñetas de la intro y los finales: show_slide("res://.../intro_1.png") muestra el PNG,
##   o su loop si existe "intro_1_anim.png" (hoja llena, la cantidad de cuadros sale del tamaño).

@export var intro_sheet: Texture2D
@export var intro_frames: int = 0
@export var intro_columns: int = 1
@export var loop_sheet: Texture2D
@export var loop_frames: int = 0
@export var loop_columns: int = 1
@export var frame_size: Vector2i = Vector2i(320, 180)
@export var fps: float = 12.0

## Ruta de la última viñeta pedida con show_slide.
var slide_path := ""

var _atlas: AtlasTexture
var _time := 0.0
var _in_loop := false
var _shown := -1

func _ready() -> void:
	if intro_sheet and intro_frames > 0:
		_start(intro_sheet, false)
	elif loop_sheet and loop_frames > 0:
		_start(loop_sheet, true)
	else:
		set_process(false)

func show_slide(path: String) -> void:
	slide_path = path
	var anim := path.get_basename() + "_anim.png"
	if ResourceLoader.exists(anim):
		intro_sheet = null
		loop_sheet = load(anim)
		loop_columns = floori(float(loop_sheet.get_width()) / frame_size.x)
		loop_frames = loop_columns * floori(float(loop_sheet.get_height()) / frame_size.y)
		_start(loop_sheet, true)
	else:
		set_process(false)
		texture = load(path)

func _start(sheet: Texture2D, looping: bool) -> void:
	_atlas = AtlasTexture.new()
	_atlas.atlas = sheet
	texture = _atlas
	_time = 0.0
	_in_loop = looping
	_shown = -1
	_show(0, loop_columns if looping else intro_columns)
	set_process(true)

func _process(delta: float) -> void:
	_time += delta
	var frame := int(_time * fps)
	if not _in_loop:
		if frame < intro_frames:
			_show(frame, intro_columns)
			return
		if not loop_sheet or loop_frames <= 0:
			set_process(false)
			return
		_in_loop = true
		_time -= intro_frames / fps
		_atlas.atlas = loop_sheet
		_shown = -1
		frame = int(_time * fps)
	_show(frame % loop_frames, loop_columns)

func _show(frame: int, columns: int) -> void:
	if frame == _shown:
		return
	_shown = frame
	var x := (frame % columns) * frame_size.x
	var y := floori(float(frame) / columns) * frame_size.y
	_atlas.region = Rect2(x, y, frame_size.x, frame_size.y)
	queue_redraw()
