extends Node

# Genera SpriteFrames (.tres) de personajes y el TileSet del terreno a partir de los PNG de assets/art.

const ART := "res://assets/art/"

func _ready() -> void:
	_person_frames("characters/player.png", "characters/player_frames.tres", true)
	for npc in ["mirta", "bautista", "orvan", "fen", "nilo", "aldeano", "aldeana", "guardia", "ilse", "tora", "brida", "gaspar", "tadeo", "lina", "nico", "ozias", "mora", "alba", "pip"]:
		_person_frames("characters/npc_%s.png" % npc, "characters/npc_%s_frames.tres" % npc, false)
	_strip_frames("characters/moco.png", "characters/moco_frames.tres", 2, 2.5)
	_strip_frames("objects/rey_gelatino_map.png", "objects/rey_gelatino_frames.tres", 2, 2.0)
	_strip_frames("objects/bruja_map.png", "objects/bruja_frames.tres", 2, 2.0)
	_strip_frames("objects/brunn_map.png", "objects/brunn_frames.tres", 2, 2.0)
	_strip_frames("objects/archivista_map.png", "objects/archivista_frames.tres", 2, 2.0)
	_strip_frames("objects/selene_map.png", "objects/selene_frames.tres", 2, 2.0)
	_strip_frames("objects/varek_map.png", "objects/varek_frames.tres", 2, 2.0)
	_strip_frames("objects/coloso_map.png", "objects/coloso_frames.tres", 2, 2.0)
	_strip_frames("objects/centinela_map.png", "objects/centinela_frames.tres", 2, 2.0)
	_strip_frames("fx/hero_aura.png", "fx/hero_aura_frames.tres", 2, 4.0)
	_fx_frames()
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

# player_battle_<arma>.png: 6 cuadros 32x28 (quieto, quieto, preparar, golpe, golpeado, magia)
func _battle_frames() -> void:
	for weapon in ["sword", "staff", "dagger", "heroe"]:
		var tex: Texture2D = load(ART + "battle/player_battle_%s.png" % weapon)
		var f := func(i): return _atlas(tex, Rect2(i * 32, 0, 32, 28))
		var sf := SpriteFrames.new()
		sf.remove_animation("default")
		for spec in [["idle", [0, 1], 2.0, true], ["attack", [2, 3, 3], 9.0, false], ["cast", [5, 5, 0], 6.0, false], ["hurt", [4, 4], 6.0, false]]:
			sf.add_animation(spec[0])
			sf.set_animation_speed(spec[0], spec[2])
			sf.set_animation_loop(spec[0], spec[3])
			for i in spec[1]:
				sf.add_frame(spec[0], f.call(i))
		_save(sf, "battle/player_battle_%s_frames.tres" % weapon)

# Efectos de combate: una animación por efecto (sin repetir)
func _fx_frames() -> void:
	var sf := SpriteFrames.new()
	sf.remove_animation("default")
	var specs := [["slash", 4, 18.0], ["hit", 3, 16.0], ["hit_enemy", 3, 16.0], ["orb_magic", 2, 10.0], ["orb_fire", 2, 10.0],
		["burst_magic", 4, 14.0], ["burst_fire", 4, 14.0], ["poison", 3, 8.0], ["curse", 3, 8.0], ["buff", 3, 8.0],
		["debuff", 3, 8.0], ["heal", 3, 8.0], ["mana", 3, 8.0], ["stun", 2, 6.0], ["shield", 1, 1.0]]
	for spec in specs:
		var tex: Texture2D = load(ART + "fx/%s.png" % spec[0])
		var w := tex.get_width() / int(spec[1])
		sf.add_animation(spec[0])
		sf.set_animation_speed(spec[0], spec[2])
		sf.set_animation_loop(spec[0], spec[0] in ["orb_magic", "orb_fire", "stun", "shield"])
		for i in int(spec[1]):
			sf.add_frame(spec[0], _atlas(tex, Rect2(i * w, 0, w, tex.get_height())))
	_save(sf, "fx/fx_frames.tres")

func _tileset() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	src.texture = load(ART + "tiles/terrain.png")
	src.texture_region_size = Vector2i(16, 16)
	var size: Vector2i = src.get_atlas_grid_size()
	# Las columnas 16+ son los cuadros de los tiles animados (tools/art/tiles.py): no son tiles sueltos.
	var anim_rows := [1, 3, 7, 15, 18, 21]
	var anim_tiles := [Vector2i(3, 5), Vector2i(7, 5), Vector2i(3, 8), Vector2i(4, 8), Vector2i(3, 13)]
	for y in size.y:
		for x in mini(size.x, 16):
			if (y == 5 and x > 9) or (y == 8 and x > 6) or (y == 13 and x > 7) or (y in [16, 19, 22] and x > 3):
				continue
			var c := Vector2i(x, y)
			src.create_tile(c)
			if y in anim_rows or c in anim_tiles:
				src.set_tile_animation_separation(c, Vector2i(15, 0))
				src.set_tile_animation_frames_count(c, 4)
				for i in 4:
					src.set_tile_animation_frame_duration(c, i, 0.3)
	ts.add_source(src, 0)
	_save(ts, "tiles/terrain_tileset.tres")

func _save(res: Resource, dst: String) -> void:
	var path := ART + dst
	var uid := ResourceLoader.get_resource_uid(path) if ResourceLoader.exists(path) else -1
	var err := ResourceSaver.save(res, path)
	if uid != -1:
		ResourceSaver.set_uid(path, uid)
	print("saved ", path, " ", err)
