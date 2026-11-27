extends Node

## Anima los objetos del mapa que tienen una tira <nombre>_anim.png junto a su PNG
## (árboles que se mecen, humo de chimeneas, faroles que titilan...).
## Los cuadros de la tira tienen el mismo ancho que el PNG quieto; el alto puede ser mayor
## y se apoya en la misma base. Cada objeto arranca en un cuadro distinto según su lugar,
## así los árboles no se mueven todos a la vez. MapBase lo agrega solo al cargar el mapa.

const FPS: float = 6.0

var _props: Array = []  # [Sprite2D, cantidad de cuadros, desfase]
var _time: float = 0.0

func scan(objects: Node) -> void:
	if objects == null:
		return
	for child in objects.get_children():
		var spr := child.get_node_or_null("Sprite") as Sprite2D
		if spr == null and child is Sprite2D:
			spr = child
		if spr != null:
			_try(spr)
	set_process(not _props.is_empty())

func _try(spr: Sprite2D) -> void:
	if spr.texture == null or spr.hframes != 1 or spr.vframes != 1:
		return
	var path: String = spr.texture.resource_path
	if not path.ends_with(".png"):
		return
	var anim_path := path.get_basename() + "_anim.png"
	if not ResourceLoader.exists(anim_path):
		return
	var sheet := load(anim_path) as Texture2D
	var fw: int = spr.texture.get_width()
	var old_h: int = spr.texture.get_height()
	var frames := int(sheet.get_width() / fw)
	if frames < 2:
		return
	var grow := sheet.get_height() - old_h
	spr.texture = sheet
	spr.hframes = frames
	# misma base: lo que crece, crece para arriba
	spr.offset.y -= grow / 2.0 if spr.centered else float(grow)
	var p := spr.global_position
	var phase := absi(int(p.x) * 7 + int(p.y) * 13) % frames
	spr.frame = phase
	_props.append([spr, frames, phase])

func _process(delta: float) -> void:
	_time += delta
	var tick := int(_time * FPS)
	for entry in _props:
		var spr: Sprite2D = entry[0]
		if is_instance_valid(spr):
			spr.frame = (tick + entry[2]) % entry[1]
