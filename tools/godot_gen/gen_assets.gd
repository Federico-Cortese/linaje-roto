extends Node

# Genera SpriteFrames (.tres) de personajes y el TileSet del terreno a partir de los PNG de assets/art.

const ART := "res://assets/art/"

func _ready() -> void:
	_person_frames("characters/player.png", "characters/player_frames.tres", true)
	for npc in ["mirta", "bautista", "orvan", "fen", "nilo", "aldeano", "aldeana", "guardia"]:
		_person_frames("characters/npc_%s.png" % npc, "characters/npc_%s_frames.tres" % npc, false)
	_strip_frames("characters/moco.png", "characters/moco_frames.tres", 2, 2.5)
	_strip_frames("objects/rey_gelatino_map.png", "objects/rey_gelatino_frames.tres", 2, 2.0)
	_battle_frames()
	_tileset()
	print("GEN ASSETS OK")
	get_tree().quit()

func _atlas(tex: Texture2D, rect: Rect2) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	a.region = rect
	return a

# Hoja 3 columnas x 4 filas (abajo, arriba, izquierda, derecha); cuadros 16x24
func _person_frames(src: String, dst: String, walk: bool) -> void:
	var tex: Texture2D = load(ART + src)
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var dirs := ["down", "up", "left", "right"]
	for row in dirs.size():
		var d: String = dirs[row]
		var idle := "idle_" + d
		sf.add_animation(idle)
		sf.set_animation_speed(idle, 1.0)
		sf.add_frame(idle, _atlas(tex, Rect2(0, row * 24, 16, 24)))
		if walk:
			var w := "walk_" + d
			sf.add_animation(w)
			sf.set_animation_speed(w, 8.0)
			for col in [1, 0, 2, 0]:
				sf.add_frame(w, _atlas(tex, Rect2(col * 16, row * 24, 16, 24)))
	_save(sf, dst)

func _strip_frames(src: String, dst: String, count: int, fps: float) -> void:
	var tex: Texture2D = load(ART + src)
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	sf.add_animation("idle")
	sf.set_animation_speed("idle", fps)
	var w := tex.get_width() / count
	for i in count:
		sf.add_frame("idle", _atlas(tex, Rect2(i * w, 0, w, tex.get_height())))
	_save(sf, dst)

# player_battle.png: 5 cuadros 32x28 (quieto, quieto, preparar, golpe, golpeado)
func _battle_frames() -> void:
	var tex: Texture2D = load(ART + "battle/player_battle.png")
	var f := func(i): return _atlas(tex, Rect2(i * 32, 0, 32, 28))
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	for spec in [["idle", [0, 1], 2.0, true], ["attack", [2, 3, 3], 8.0, false], ["cast", [2, 2, 0], 6.0, false], ["hurt", [4, 4], 6.0, false]]:
		sf.add_animation(spec[0])
		sf.set_animation_speed(spec[0], spec[2])
		sf.set_animation_loop(spec[0], spec[3])
		for i in spec[1]:
			sf.add_frame(spec[0], f.call(i))
	_save(sf, "battle/player_battle_frames.tres")

func _tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = load(ART + "tiles/terrain.png")
	src.texture_region_size = Vector2i(16, 16)
	var size: Vector2i = src.get_atlas_grid_size()
	for y in size.y:
		for x in size.x:
			if y == 5 and x > 9:
				continue
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	_save(ts, "tiles/terrain_tileset.tres")

func _save(res: Resource, dst: String) -> void:
	var path := ART + dst
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else -1
	var err := ResourceSaver.save(res, path)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	print("saved ", path, " ", err)
