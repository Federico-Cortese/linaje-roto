extends AnimatedSprite2D

## Enemigo de combate animado. battle.gd arma el "idle" con los 2 cuadros de enemy_<id>.png;
## si existe "enemy_<id>_anim.png" (tira de cuadros del mismo tamaño, hecha por
## tools/art/enemigos.py), este script pone esa tira en su lugar. No dibuja nada.

@export var fps: float = 8.0

var _swapping := false

func _ready() -> void:
	sprite_frames_changed.connect(_on_frames_changed)

func _on_frames_changed() -> void:
	if _swapping or sprite_frames == null or not sprite_frames.has_animation("idle"):
		return
	if sprite_frames.get_frame_count("idle") == 0:
		return
	var first := sprite_frames.get_frame_texture("idle", 0) as AtlasTexture
	if first == null or first.atlas == null:
		return
	var path := first.atlas.resource_path
	if path == "" or path.ends_with("_anim.png"):
		return
	var anim_path := path.get_basename() + "_anim.png"
	if not ResourceLoader.exists(anim_path):
		return
	var strip: Texture2D = load(anim_path)
	var size := first.region.size
	var count := floori(float(strip.get_width()) / size.x)
	var sf := SpriteFrames.new()
	sf.add_animation("idle")
	sf.set_animation_speed("idle", fps)
	for i in count:
		var a := AtlasTexture.new()
		a.atlas = strip
		a.region = Rect2(i * size.x, 0, size.x, size.y)
		sf.add_frame("idle", a)
	_swapping = true
	sprite_frames = sf
	_swapping = false
