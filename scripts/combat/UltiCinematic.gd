class_name UltiCinematic
extends Node

## Cinemática de una ulti, estilo cut-in: se van los menús, entran las franjas negras,
## pasan los ojos del héroe con el nombre de la técnica y después la secuencia propia
## de cada estilo (unos 7 segundos). El botón "Saltar" la corta en cualquier momento.
##
## Uso desde battle.gd:   await UltiCinematic.play(self, skill)
## El arte sale de tools/art/ulti_cine.py (assets/art/ulti) y los sonidos de tools/audio/sfx.py.

signal done

const ART := "res://assets/art/ulti/"
const PX := 4.0  # escala del pixel art en combate

## Qué cinemática usa cada ulti. Las que no están acá siguen con la presentación corta.
const STYLES: Dictionary = {
	# primeras clases
	"ulti_escudero": {"style": "muralla", "element": "acero", "color": Color(0.72, 0.8, 0.95)},
	"ulti_aprendiz": {"style": "lluvia", "element": "luz", "color": Color(1.0, 0.88, 0.45)},
	"ulti_ratero": {"style": "cortes", "element": "neutro", "color": Color(0.45, 1.0, 0.75)},
	# segundo nivel
	"ulti_caballero": {"style": "salto", "element": "acero", "color": Color(0.95, 0.7, 0.4)},
	"ulti_templario": {"style": "sello", "element": "luz", "color": Color(1.0, 0.92, 0.55)},
	"ulti_mercenario": {"style": "sueldo", "element": "luz", "color": Color(1.0, 0.8, 0.3)},
	"ulti_mago_batalla": {"style": "filo", "element": "rayo", "color": Color(1.0, 0.95, 0.4)},
	"ulti_hechicero": {"style": "meteoro", "element": "hielo", "color": Color(0.55, 0.85, 1.0),
		"tint": Color(0.0, 0.08, 0.22), "sky": Color(0.5, 0.7, 1.15)},
	"ulti_ilusionista": {"style": "espejos", "element": "arcano", "color": Color(0.9, 0.55, 1.0)},
	"ulti_duelista": {"style": "danza", "element": "acero", "color": Color(0.75, 0.9, 1.0)},
	"ulti_asesino": {"style": "sentencia", "element": "sangre", "color": Color(1.0, 0.25, 0.25)},
	"ulti_brujo": {"style": "pacto", "element": "sombra", "color": Color(0.7, 0.35, 1.0)},
	# clases finales
	"ulti_paladin": {"style": "martillo", "element": "luz", "color": Color(1.0, 0.85, 0.4)},
	"ulti_esgrima": {"style": "estocada", "element": "acero", "color": Color(0.8, 0.9, 1.0)},
	"ulti_espadachin": {"style": "runa", "element": "fuego", "color": Color(1.0, 0.5, 0.2)},
	"ulti_archimago": {"style": "supernova", "element": "fuego", "color": Color(1.0, 0.55, 0.2)},
	"ulti_cruzado": {"style": "estrella", "element": "luz", "color": Color(1.0, 0.92, 0.6)},
	"ulti_nigromante": {"style": "legion", "element": "sombra", "color": Color(0.7, 0.35, 1.0)},
	"ulti_sombra": {"style": "silencio", "element": "sangre", "color": Color(1.0, 0.2, 0.2)},
	"ulti_cazarrecompensas": {"style": "cobro", "element": "luz", "color": Color(1.0, 0.75, 0.3)},
	"ulti_espejos": {"style": "infinito", "element": "arcano", "color": Color(0.85, 0.6, 1.0)},
	# el Héroe
	"ulti_excalibur": {"style": "excalibur", "element": "luz", "color": Color(1.0, 0.93, 0.6)},
}

const BAR_H := 104.0
const VIEW := Vector2(1280, 720)

var battle: Node
var skill: Dictionary
var cfg: Dictionary
var _skipped := false
var _finished := false
var _tweens: Array[Tween] = []

# lo que se toca de la escena y hay que devolver
var _cam: Camera2D
var _cam_pos: Vector2
var _cam_zoom: Vector2
var _bg_mod: Color
var _overlay_color: Color
var _player_pos: Vector2

# nodos propios
var _layer: CanvasLayer
var _world: Node2D
var _bar_top: ColorRect
var _bar_bot: ColorRect
var _flash: ColorRect
var _skip_btn: Button
var _behind: Array[Node] = []  # lo que va entre el fondo y los luchadores

## Ultis de los jefes (por id del enemigo). La franja muestra al jefe en primer plano.
const BOSS_STYLES: Dictionary = {
	"rey_gelatino": {"style": "diluvio", "color": Color(0.45, 0.95, 0.45)},
	"bruja_cenagosa": {"style": "cienaga", "color": Color(0.55, 0.8, 0.35)},
	"capataz_brunn": {"style": "derrumbe", "color": Color(0.85, 0.6, 0.35)},
	"la_archivista": {"style": "biblioteca", "color": Color(1.0, 0.5, 0.2)},
	"capitana_selene": {"style": "caceria", "color": Color(0.75, 0.8, 0.9)},
	"duque_varek": {"style": "caliz", "color": Color(0.95, 0.15, 0.2)},
	"coloso_ferrastral": {"style": "estallido", "color": Color(0.75, 0.45, 1.0)},
	"la_centinela": {"style": "leccion", "color": Color(0.85, 0.9, 1.0)},
}

var boss := false
var _climax := Callable()
var _key := ""          # para recordar que ya la viste (Settings)
var _time_scale := 1.0  # la velocidad del combate; durante la cinemática va a 1
var _enemy_pos: Vector2

static func has_cinematic(skill_id: String) -> bool:
	return STYLES.has(skill_id)

## Cinemáticas de historia (el golpe de Varek y el despertar del Héroe).
## on_climax se llama en el momento justo (también si la salteás).
static func play_story(b: Node, style: String, title: Dictionary, as_boss: bool, color: Color, element := "luz", on_climax := Callable()) -> void:
	var key := "historia:" + style
	if Settings.should_skip_cinematic(key):
		if on_climax.is_valid():
			on_climax.call()
		return
	var c := UltiCinematic.new()
	c._key = key
	c.battle = b
	c.skill = title
	c.boss = as_boss
	c.cfg = {"style": style, "color": color, "element": element}
	c._climax = on_climax
	b.add_child(c)
	c._start()
	await c.done

static func has_boss_cinematic(enemy_id: String) -> bool:
	return BOSS_STYLES.has(enemy_id)

## La ulti de un jefe contra el héroe. `move` es el movimiento (name, text...).
static func play_boss(b: Node, move: Dictionary) -> void:
	var key := "jefe:" + str(b.current_enemy.id)
	if Settings.should_skip_cinematic(key):
		return
	var c := UltiCinematic.new()
	c._key = key
	c.battle = b
	c.skill = move
	c.boss = true
	c.cfg = BOSS_STYLES.get(str(b.current_enemy.id), {})
	b.add_child(c)
	c._start()
	await c.done

## Corre la cinemática y espera a que termine (o a que la salteen).
static func play(b: Node, s: Dictionary) -> void:
	var key := "ulti:" + str(s.get("id", "")) + (":final" if bool(s.get("_full", false)) else "")
	if Settings.should_skip_cinematic(key):
		return
	var c := UltiCinematic.new()
	c._key = key
	c.battle = b
	c.skill = s
	c.cfg = STYLES.get(str(s.get("id", "")), {})
	b.add_child(c)
	c._start()
	await c.done

# ----------------------------------------------------------------- armado
func _start() -> void:
	_time_scale = Engine.time_scale
	Engine.time_scale = 1.0
	_cam = battle.get_node("Camera2D")
	_cam_pos = _cam.position
	_cam_zoom = _cam.zoom
	_bg_mod = battle.background.modulate
	_overlay_color = battle.cinema_overlay.color
	_player_pos = battle.player_marker.position
	_enemy_pos = battle.enemy_marker.position

	_world = Node2D.new()
	_world.z_index = 6
	battle.add_child(_world)

	_layer = CanvasLayer.new()
	_layer.layer = 20
	add_child(_layer)
	_flash = _rect(Color(1, 1, 1, 0), Vector2.ZERO, VIEW)
	_bar_top = _rect(Color(0, 0, 0), Vector2(0, -BAR_H), Vector2(VIEW.x, BAR_H))
	_bar_bot = _rect(Color(0, 0, 0), Vector2(0, VIEW.y), Vector2(VIEW.x, BAR_H))

	_skip_btn = Button.new()
	_skip_btn.text = "Saltar  >>"
	_skip_btn.add_theme_font_size_override("font_size", 28)
	_skip_btn.size = Vector2(200, 64)
	_skip_btn.position = Vector2(VIEW.x - 224, 20)
	_skip_btn.modulate.a = 0.0
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.pressed.connect(_skip)
	_layer.add_child(_skip_btn)

	_hide_ui(true)
	_run()

## Primer plano del jefe: la parte de arriba de su primer cuadro (la cara).
func _boss_closeup() -> Texture2D:
	var tex: Texture2D = battle.current_enemy.sprite
	var a := AtlasTexture.new()
	a.atlas = tex
	var w := tex.get_width() / 2.0
	var h := float(tex.get_height())
	a.region = Rect2(w * 0.1, h * 0.05, w * 0.8, h * 0.5)
	return a

func _rect(color: Color, pos: Vector2, size: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = pos
	r.size = size
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(r)
	return r

func _hide_ui(hide: bool) -> void:
	battle.get_node("UILayer").visible = not hide
	battle.enemy_health_bar.visible = not hide

## Mueve la cámara a `pos` con `zoom` sin mostrar el borde del fondo.
func _cam_to(t: Tween, pos: Vector2, zoom_k: float, time: float) -> void:
	var z := _cam_zoom * zoom_k
	var half := VIEW / (2.0 * z)
	var p := Vector2(clampf(pos.x, half.x, VIEW.x - half.x), clampf(pos.y, half.y, VIEW.y - half.y))
	t.tween_property(_cam, "zoom", z, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(_cam, "position", p, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _tw() -> Tween:
	var t := create_tween()
	_tweens.append(t)
	return t

## Espera t segundos (se pausa con el juego). Devuelve true si salteaste.
func _wait(t: float) -> bool:
	await get_tree().create_timer(t, false).timeout
	return _skipped

func _tex(name: String) -> Texture2D:
	return load(ART + name) as Texture2D

func _frames(tex: Texture2D, count: int, fps: float, loop: bool) -> SpriteFrames:
	var f := SpriteFrames.new()
	f.add_animation("a")
	f.set_animation_speed("a", fps)
	f.set_animation_loop("a", loop)
	var w := tex.get_width() / count
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * w, 0, w, tex.get_height())
		f.add_frame("a", at)
	return f

func _sprite(tex: Texture2D, count: int, fps: float, loop: bool, pos: Vector2, k: float) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _frames(tex, count, fps, loop)
	s.position = pos
	s.scale = Vector2(k, k)
	_world.add_child(s)
	s.play("a")
	return s

func _ramp_gradient() -> Gradient:
	var c: Color = cfg.get("color", Color.WHITE)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 0.85, 1))
	g.set_color(1, Color(c.r, c.g * 0.6, c.b * 0.5, 0))
	g.add_point(0.4, c)
	return g

func _particles(pos: Vector2, amount: int, lifetime: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _tex("ember.png")
	p.amount = amount
	p.lifetime = lifetime
	p.position = pos
	p.scale_amount_min = PX * 0.6
	p.scale_amount_max = PX * 1.2
	p.color_ramp = _ramp_gradient()
	p.gravity = Vector2.ZERO
	_world.add_child(p)
	return p

# ----------------------------------------------------------------- base común
func _run() -> void:
	if await _intro():
		return
	match str(cfg.get("style", "")):
		"meteoro":
			if await _meteoro():
				return
		"muralla":
			if await _muralla():
				return
		"lluvia":
			if await _lluvia():
				return
		"cortes":
			if await _cortes():
				return
		"salto":
			if await _salto():
				return
		"sello":
			if await _sello():
				return
		"sueldo":
			if await _sueldo():
				return
		"filo":
			if await _filo():
				return
		"espejos":
			if await _espejos():
				return
		"danza":
			if await _danza():
				return
		"sentencia":
			if await _sentencia():
				return
		"pacto":
			if await _pacto():
				return
		"supernova":
			if await _supernova():
				return
		"martillo":
			if await _martillo():
				return
		"estocada":
			if await _estocada():
				return
		"runa":
			if await _runa():
				return
		"estrella":
			if await _estrella():
				return
		"legion":
			if await _legion():
				return
		"silencio":
			if await _silencio():
				return
		"cobro":
			if await _cobro():
				return
		"infinito":
			if await _infinito():
				return
		"diluvio":
			if await _diluvio():
				return
		"cienaga":
			if await _cienaga():
				return
		"derrumbe":
			if await _derrumbe():
				return
		"biblioteca":
			if await _biblioteca():
				return
		"caceria":
			if await _caceria():
				return
		"caliz":
			if await _caliz():
				return
		"estallido":
			if await _estallido():
				return
		"leccion":
			if await _leccion():
				return
		"golpe_unico":
			if await _golpe_unico():
				return
		"despertar":
			if await _despertar():
				return
		"excalibur":
			if await _excalibur():
				return
	await _outro()

## Franjas, oscurecer y el cut-in de los ojos con el nombre. ~1.9 s
func _intro() -> bool:
	AudioManager.play_sfx("ulti")
	var t := _tw().set_parallel(true)
	t.tween_property(_bar_top, "position:y", 0.0, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_bar_bot, "position:y", VIEW.y - BAR_H, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(battle.cinema_overlay, "color:a", 0.6, 0.3)
	t.tween_property(_skip_btn, "modulate:a", 0.85, 0.3).set_delay(0.2)
	if await _wait(0.35):
		return true

	var el := str(cfg.get("element", "neutro"))
	var color: Color = cfg.get("color", Color.WHITE)
	var band_h := 224.0
	var band := Control.new()
	band.clip_contents = true
	band.position = Vector2(0, (VIEW.y - band_h) / 2.0 - 30)
	band.size = Vector2(VIEW.x, band_h)
	band.pivot_offset = band.size / 2.0
	band.scale = Vector2(1, 0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(band)
	_layer.move_child(band, _flash.get_index())
	var back := ColorRect.new()
	back.color = color.darkened(0.75)
	back.size = band.size
	band.add_child(back)
	var lines := TextureRect.new()
	lines.texture = _tex("cutin_lines.png")
	lines.stretch_mode = TextureRect.STRETCH_TILE
	lines.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	lines.size = Vector2(VIEW.x * 2 + 512, band_h)
	lines.scale = Vector2(PX, PX)
	lines.size = Vector2((VIEW.x * 2 + 512) / PX, band_h / PX)
	lines.modulate = color.lightened(0.4)
	band.add_child(lines)
	var eyes := TextureRect.new()
	eyes.texture = _tex("cutin_eyes_%s.png" % el) if not boss else _boss_closeup()
	eyes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eyes.stretch_mode = TextureRect.STRETCH_SCALE if not boss else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	eyes.size = Vector2(VIEW.x, band_h)
	eyes.position = Vector2(140, 0)
	band.add_child(eyes)
	# bordes de color arriba y abajo de la franja
	for y in [0.0, band_h - 6.0]:
		var edge := ColorRect.new()
		edge.color = color
		edge.position = Vector2(0, y)
		edge.size = Vector2(VIEW.x, 6)
		band.add_child(edge)

	var name_lbl := Label.new()
	name_lbl.text = str(skill.get("name", "")).to_upper()
	name_lbl.add_theme_font_size_override("font_size", 76)
	name_lbl.add_theme_color_override("font_color", color.lightened(0.55))
	name_lbl.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.06))
	name_lbl.add_theme_constant_override("outline_size", 16)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.size = Vector2(VIEW.x, 100)
	name_lbl.position = Vector2(0, band.position.y + band_h + 14)
	name_lbl.pivot_offset = name_lbl.size / 2.0
	name_lbl.modulate.a = 0.0
	name_lbl.scale = Vector2(2.2, 2.2)
	_layer.add_child(name_lbl)
	var quote := Label.new()
	var qtext := str(skill.get("_quote", skill.get("text", "") if boss else ""))
	if qtext != "":
		quote.text = "«%s»" % qtext
		quote.add_theme_font_size_override("font_size", 30)
		quote.add_theme_color_override("font_color", Color(1, 0.95, 0.9))
		quote.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.06))
		quote.add_theme_constant_override("outline_size", 10)
		quote.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		quote.size = Vector2(VIEW.x, 50)
		quote.position = Vector2(0, band.position.y - 64)
		quote.modulate.a = 0.0
		_layer.add_child(quote)

	AudioManager.play_sfx("cutin")
	t = _tw().set_parallel(true)
	t.tween_property(band, "scale:y", 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(eyes, "position:x", 0.0, 1.4).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(lines, "position:x", -VIEW.x - 400, 1.5)
	if await _wait(0.5):
		return true
	# el brillo en la mirada y el nombre que golpea
	var glint := _tw().set_parallel(true)
	glint.tween_property(_flash, "color:a", 0.55, 0.05)
	glint.chain().tween_property(_flash, "color:a", 0.0, 0.25)
	battle.fx.shake(10.0, 0.25)
	t = _tw().set_parallel(true)
	t.tween_property(quote, "modulate:a", 1.0, 0.3)
	t.tween_property(name_lbl, "modulate:a", 1.0, 0.12)
	t.tween_property(name_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if await _wait(1.0):
		return true
	t = _tw().set_parallel(true)
	t.tween_property(band, "scale:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(name_lbl, "modulate:a", 0.0, 0.3)
	t.tween_property(name_lbl, "position:x", -60.0, 0.3)
	t.tween_property(quote, "modulate:a", 0.0, 0.3)
	if await _wait(0.2):
		return true
	band.queue_free()
	return false

## Vuelve todo a su lugar. ~0.6 s
func _outro() -> void:
	var t := _tw().set_parallel(true)
	t.tween_property(_bar_top, "position:y", -BAR_H, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(_bar_bot, "position:y", VIEW.y, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(battle.cinema_overlay, "color", Color(_overlay_color, 0.0), 0.4)
	t.tween_property(battle.background, "modulate", _bg_mod, 0.4)
	t.tween_property(_skip_btn, "modulate:a", 0.0, 0.2)
	t.tween_property(_cam, "zoom", _cam_zoom, 0.4)
	t.tween_property(_cam, "position", _cam_pos, 0.4)
	if await _wait(0.4):
		return
	_finish()

func _skip() -> void:
	if _skipped or _finished:
		return
	_skipped = true
	AudioManager.play_sfx("ui_confirm")
	_finish()

## Deja la escena como estaba y avisa. Se puede llamar una sola vez.
func _finish() -> void:
	if _finished:
		return
	_finished = true
	Engine.time_scale = _time_scale
	if _key != "":
		Settings.mark_cinematic_seen(_key)
	for t in _tweens:
		if t and t.is_valid():
			t.kill()
	_cam.position = _cam_pos
	_cam.zoom = _cam_zoom
	_cam.offset = Vector2.ZERO
	battle.background.modulate = _bg_mod
	battle.cinema_overlay.color = Color(_overlay_color, 0.0)
	_run_climax()
	if str(cfg.get("style", "")) == "excalibur":
		battle.moco_sprite.visible = false
		battle.moco_sprite.scale = Vector2.ONE
	battle.player_marker.position = _player_pos
	battle.enemy_marker.position = _enemy_pos
	battle.player_sprite.rotation = 0.0
	battle.enemy_sprite.visible = true
	battle.player_sprite.modulate = Color.WHITE
	battle.player_sprite.scale = Vector2.ONE
	battle.player_sprite.flip_h = false
	_flash.color = Color(1, 1, 1, 0)
	battle.enemy_sprite.modulate = Color.WHITE
	battle._play_player("idle")
	_hide_ui(false)
	for n in _behind:
		if is_instance_valid(n):
			n.queue_free()
	_world.queue_free()
	_layer.queue_free()
	done.emit()
	# el resto de la secuencia se despierta, ve _skipped y sale; recién ahí se libera
	await get_tree().create_timer(3.0, false).timeout
	queue_free()

# ----------------------------------------------------------------- estilos
## Supernova: el mago junta fuego, el cielo se pone rojo y le cae una estrella. ~4.4 s
func _meteoro() -> bool:
	var color: Color = cfg.get("color", Color.WHITE)
	var player_feet: Vector2 = battle.player_marker.position
	var staff_tip: Vector2 = battle.player_marker.position + Vector2(64, -78)
	var enemy_c: Vector2 = battle._enemy_center()

	# 1) carga: círculo bajo los pies, chispas que se juntan en la punta del bastón
	battle._play_player("cast")
	AudioManager.play_sfx("ulti_charge")
	var t := _tw().set_parallel(true)
	var tint: Color = cfg.get("tint", Color(0.22, 0.02, 0.0))
	var el := str(cfg.get("element", "fuego"))
	var suf := "" if el == "fuego" else "_" + el
	t.tween_property(battle.cinema_overlay, "color", Color(tint, 0.62), 0.5)
	_cam_to(t, Vector2(420, 470), 1.3, 0.7)

	var circle_root := Node2D.new()
	circle_root.position = player_feet + Vector2(0, -4)
	circle_root.scale = Vector2(PX * 1.15, PX * 0.4)
	circle_root.modulate.a = 0.0
	_world.add_child(circle_root)
	var circle := Sprite2D.new()
	circle.texture = _tex("circle_%s.png" % str(cfg.get("element", "fuego")))
	circle_root.add_child(circle)
	t.tween_property(circle_root, "modulate:a", 1.0, 0.3)
	var spin := _tw()
	spin.tween_property(circle, "rotation", TAU, 3.0)

	var gather := _particles(staff_tip, 60, 0.55)
	gather.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	gather.emission_ring_radius = 170.0
	gather.emission_ring_inner_radius = 120.0
	gather.radial_accel_min = -900.0
	gather.radial_accel_max = -700.0
	gather.initial_velocity_min = 0.0
	gather.initial_velocity_max = 20.0

	var orb := _sprite(load("res://assets/art/fx/orb_fire.png" if el == "fuego" else "res://assets/art/fx/orb_magic.png"), 2, 8.0, true, staff_tip, PX * 0.8)
	if el == "hielo":
		orb.modulate = Color(0.55, 1.5, 1.9)
	t.tween_property(orb, "scale", Vector2(PX * 3.2, PX * 3.2), 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	battle.fx.shake(3.0, 1.4)
	if await _wait(1.0):
		return true
	battle.fx.shake(7.0, 0.5)
	if await _wait(0.45):
		return true

	# 2) lanza la bola al cielo; la cámara sube con ella y el cielo se pone rojo
	gather.emitting = false
	AudioManager.play_sfx("fire_cast" if el == "fuego" else "magic_cast")
	t = _tw().set_parallel(true)
	t.tween_property(orb, "position", staff_tip + Vector2(80, -520), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(orb, "scale", Vector2(PX, PX), 0.35)
	t.tween_property(circle_root, "modulate:a", 0.0, 0.4)
	_cam_to(t, Vector2(760, 300), 1.1, 0.6)
	t.tween_property(battle.background, "modulate", cfg.get("sky", Color(1.0, 0.45, 0.35)), 0.6)
	t.tween_property(battle.cinema_overlay, "color", Color(tint.lightened(0.1), 0.35), 0.6)
	battle._play_player("idle")
	if await _wait(0.4):
		return true
	orb.queue_free()

	# 3) la estrella cae sobre el enemigo
	AudioManager.play_sfx("meteor_fall")
	var start := enemy_c + Vector2(-500, -470)
	var meteor := _sprite(_tex("meteor%s.png" % suf), 4, 12.0, true, start, PX * 1.2)
	meteor.offset = Vector2(-8, -8)  # el núcleo está abajo a la derecha del cuadro
	var trail := _particles(Vector2.ZERO, 80, 0.5)
	_world.remove_child(trail)
	meteor.add_child(trail)
	trail.scale = Vector2.ONE / meteor.scale
	trail.direction = Vector2(-1, -1)
	trail.spread = 25.0
	trail.initial_velocity_min = 120.0
	trail.initial_velocity_max = 260.0
	t = _tw().set_parallel(true)
	t.tween_property(meteor, "position", enemy_c, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	t.tween_property(meteor, "scale", Vector2(PX * 2.6, PX * 2.6), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_cam_to(t, Vector2(840, 420), 1.2, 1.2)
	battle.fx.shake(4.0, 1.2)
	if await _wait(1.2):
		return true

	# 4) impacto
	meteor.queue_free()
	AudioManager.play_sfx("explosion_big")
	var f := _tw()
	f.tween_property(_flash, "color:a", 1.0, 0.04)
	f.tween_interval(0.08)
	f.tween_property(_flash, "color:a", 0.0, 0.55)
	battle.fx.shake(34.0, 0.8)
	var boom := _sprite(_tex("explosion%s.png" % suf), 6, 9.0, false, enemy_c, PX * 2.4)
	boom.animation_finished.connect(boom.queue_free)
	var ring := Sprite2D.new()
	ring.texture = _tex("ring.png")
	ring.position = enemy_c
	ring.scale = Vector2(PX * 0.5, PX * 0.5)
	ring.modulate = color.lightened(0.4)
	_world.add_child(ring)
	t = _tw().set_parallel(true)
	t.tween_property(ring, "scale", Vector2(PX * 7, PX * 7), 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "modulate:a", 0.0, 0.6)
	t.tween_property(_cam, "zoom", _cam_zoom, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_cam, "position", _cam_pos, 0.8).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var burst := _particles(enemy_c, 70, 0.8)
	burst.one_shot = true
	burst.explosiveness = 1.0
	burst.direction = Vector2(0, -1)
	burst.spread = 180.0
	burst.initial_velocity_min = 300.0
	burst.initial_velocity_max = 700.0
	burst.gravity = Vector2(0, 600)
	battle._flash_sprite(battle.enemy_sprite, Color(1, 0.6, 0.3))
	for i in 5:
		battle.fx.play("burst_fire", enemy_c + Vector2(randf_range(-90, 90), randf_range(-90, 60)))
		if await _wait(0.1):
			return true
	if await _wait(0.35):
		return true
	return false

# ----------------------------------------------------------------- piezas comunes de los estilos
## Círculo mágico girando bajo los pies (aplastado para que quede en el piso).
func _circle(pos: Vector2, element: String, wide := 1.15) -> Node2D:
	var root := Node2D.new()
	root.position = pos
	root.scale = Vector2(PX * wide, PX * wide * 0.35)
	root.modulate.a = 0.0
	_world.add_child(root)
	var c := Sprite2D.new()
	c.texture = _tex("circle_%s.png" % element)
	root.add_child(c)
	var t := _tw().set_parallel(true)
	t.tween_property(root, "modulate:a", 1.0, 0.3)
	t.tween_property(c, "rotation", TAU, 3.0)
	return root

## Chispas que vienen de un anillo y se juntan en `pos`.
func _gather(pos: Vector2, radius := 170.0) -> CPUParticles2D:
	var g := _particles(pos, 60, 0.55)
	g.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	g.emission_ring_radius = radius
	g.emission_ring_inner_radius = radius * 0.7
	g.radial_accel_min = -900.0
	g.radial_accel_max = -700.0
	g.initial_velocity_max = 20.0
	return g

## Onda expansiva (aplastada si flat < 1, para que vaya por el piso).
func _shockwave(pos: Vector2, size: float, flat := 1.0, time := 0.6) -> void:
	var ring := Sprite2D.new()
	ring.texture = _tex("ring.png")
	ring.position = pos
	ring.scale = Vector2(PX * 0.5, PX * 0.5 * flat)
	ring.modulate = (cfg.get("color", Color.WHITE) as Color).lightened(0.4)
	_world.add_child(ring)
	var t := _tw().set_parallel(true)
	t.tween_property(ring, "scale", Vector2(PX * size, PX * size * flat), time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "modulate:a", 0.0, time)
	t.chain().tween_callback(ring.queue_free)

func _flash_screen(peak := 1.0, fade := 0.5) -> void:
	var f := _tw()
	f.tween_property(_flash, "color:a", peak, 0.04)
	f.tween_interval(0.06)
	f.tween_property(_flash, "color:a", 0.0, fade)

## Copia quieta y transparente del héroe que se desvanece (estela de velocidad).
func _afterimage() -> void:
	var spr: AnimatedSprite2D = battle.player_sprite
	var ghost := Sprite2D.new()
	ghost.texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	ghost.offset = spr.offset
	ghost.global_position = spr.global_position
	ghost.scale = spr.global_scale
	ghost.modulate = Color((cfg.get("color", Color.WHITE) as Color).lightened(0.6), 0.45)
	_world.add_child(ghost)
	var t := _tw()
	t.tween_property(ghost, "modulate:a", 0.0, 0.35)
	t.tween_callback(ghost.queue_free)

# ----------------------------------------------------------------- Muralla del Yunque (Escudero)
## Un escudo torre gigante cae del cielo y se clava delante del héroe. ~4 s
func _muralla() -> bool:
	var feet: Vector2 = battle.player_marker.position
	battle._play_player("attack")
	AudioManager.play_sfx("ulti_charge")
	var t := _tw().set_parallel(true)
	t.tween_property(battle.cinema_overlay, "color", Color(0.05, 0.07, 0.12, 0.55), 0.4)
	_cam_to(t, feet + Vector2(110, -90), 1.35, 0.7)
	var circle := _circle(feet + Vector2(0, -4), "acero")
	var runes := _particles(feet + Vector2(0, -20), 40, 1.0)
	runes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	runes.emission_rect_extents = Vector2(70, 8)
	runes.direction = Vector2(0, -1)
	runes.spread = 10.0
	runes.initial_velocity_min = 80.0
	runes.initial_velocity_max = 160.0
	battle.fx.shake(3.0, 1.2)
	if await _wait(1.2):
		return true

	# el escudo baja del cielo
	var land := feet + Vector2(120, -112)
	var shield := Sprite2D.new()
	shield.texture = _tex("tower_shield.png")
	shield.position = land + Vector2(0, -620)
	shield.scale = Vector2(PX, PX)
	shield.modulate = Color(2.2, 2.2, 2.4, 1)
	_world.add_child(shield)
	AudioManager.play_sfx("swing")
	t = _tw()
	t.tween_property(shield, "position", land, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.28):
		return true

	# se clava
	AudioManager.play_sfx("anvil_slam")
	battle.fx.shake(24.0, 0.5)
	_flash_screen(0.7, 0.4)
	_shockwave(feet + Vector2(120, 0), 9.0, 0.28, 0.7)
	var d := _sprite(_tex("dust.png"), 4, 10.0, false, feet + Vector2(120, -40), PX * 1.8)
	d.animation_finished.connect(d.queue_free)
	runes.emitting = false
	battle._play_player("idle")
	t = _tw().set_parallel(true)
	t.tween_property(shield, "modulate", Color.WHITE, 0.4)
	t.tween_property(circle, "modulate:a", 0.0, 0.5)
	if await _wait(0.6):
		return true

	# brilla dos veces: la muralla queda en pie
	AudioManager.play_sfx("shield")
	t = _tw()
	for i in 2:
		t.tween_property(shield, "modulate", Color(1.6, 1.5, 1.1), 0.18)
		t.tween_property(shield, "modulate", Color.WHITE, 0.25)
	var sparks := _particles(land, 30, 0.8)
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(70, 110)
	sparks.direction = Vector2(0, -1)
	sparks.initial_velocity_min = 30.0
	sparks.initial_velocity_max = 70.0
	t = _tw().set_parallel(true)
	_cam_to(t, _cam_pos, 1.0, 0.9)
	if await _wait(1.0):
		return true
	sparks.emitting = false
	t = _tw()
	t.tween_property(shield, "modulate:a", 0.0, 0.4)
	if await _wait(0.3):
		return true
	return false

# ----------------------------------------------------------------- Lluvia de Astros (Aprendiz)
## Se hace de noche y caen tres estrellas sobre el enemigo. ~4.5 s
func _lluvia() -> bool:
	var staff_tip: Vector2 = battle.player_marker.position + Vector2(64, -78)
	var enemy_c: Vector2 = battle._enemy_center()
	battle._play_player("cast")
	AudioManager.play_sfx("ulti_charge")
	var t := _tw().set_parallel(true)
	t.tween_property(battle.cinema_overlay, "color", Color(0.02, 0.03, 0.15, 0.55), 0.5)
	_cam_to(t, Vector2(420, 470), 1.3, 0.7)
	var circle := _circle(battle.player_marker.position + Vector2(0, -4), "luz")
	var gather := _gather(staff_tip)
	var orb := _sprite(load("res://assets/art/fx/orb_magic.png"), 2, 8.0, true, staff_tip, PX * 0.8)
	orb.modulate = Color(1.6, 1.4, 0.6)
	t.tween_property(orb, "scale", Vector2(PX * 2.4, PX * 2.4), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	battle.fx.shake(3.0, 1.2)
	if await _wait(1.25):
		return true

	# la luz sube y se hace de noche
	gather.emitting = false
	AudioManager.play_sfx("magic_cast")
	t = _tw().set_parallel(true)
	t.tween_property(orb, "position", staff_tip + Vector2(60, -520), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(circle, "modulate:a", 0.0, 0.4)
	_cam_to(t, Vector2(780, 330), 1.1, 0.6)
	t.tween_property(battle.background, "modulate", Color(0.35, 0.4, 0.8), 0.6)
	t.tween_property(battle.cinema_overlay, "color", Color(0.02, 0.03, 0.18, 0.3), 0.6)
	battle._play_player("idle")
	var twinkle := _particles(Vector2(800, 120), 40, 1.2)
	twinkle.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	twinkle.emission_rect_extents = Vector2(520, 120)
	twinkle.scale_amount_min = PX * 0.4
	twinkle.scale_amount_max = PX * 0.9
	if await _wait(0.45):
		return true
	orb.queue_free()

	# tres estrellas, una atrás de la otra (la última más grande)
	var spots := [Vector2(-70, -30), Vector2(60, 20), Vector2(0, -10)]
	for i in 3:
		_falling_star(enemy_c + spots[i], 0.7, 1.0 if i < 2 else 1.5, i == 2)
		if await _wait(0.42):
			return true
	if await _wait(0.5):
		return true
	twinkle.emitting = false
	t = _tw().set_parallel(true)
	_cam_to(t, _cam_pos, 1.0, 0.7)
	if await _wait(0.6):
		return true
	return false

func _falling_star(target: Vector2, time: float, size: float, last: bool) -> void:
	AudioManager.play_sfx("meteor_fall", -6.0)
	var star := _sprite(_tex("meteor_luz.png"), 4, 12.0, true, target + Vector2(-380, -460), PX * 0.9 * size)
	star.offset = Vector2(-8, -8)
	var t := _tw()
	t.tween_property(star, "position", target, time).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	if _skipped:
		return
	star.queue_free()
	AudioManager.play_sfx("star_hit")
	var b := _sprite(_tex("starburst_luz.png"), 5, 14.0, false, target, PX * 2.2 * size)
	b.animation_finished.connect(b.queue_free)
	_shockwave(target, 2.4 * size, 1.0, 0.45)
	battle.fx.shake(10.0 * size, 0.3)
	_flash_screen(0.9 if last else 0.4, 0.35)
	battle._flash_sprite(battle.enemy_sprite, Color(1.5, 1.4, 1.0))

# ----------------------------------------------------------------- Mil Cortes (Ratero)
## El héroe desaparece, cinco tajos en la oscuridad y un último corte en cruz. ~3.8 s
func _cortes() -> bool:
	var enemy_c: Vector2 = battle._enemy_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, battle.player_marker.position + Vector2(40, -60), 1.4, 0.5)
	battle._play_player("idle")
	if await _wait(0.55):
		return true
	# se agacha... y desaparece
	AudioManager.play_sfx("dodge")
	battle._play_player("attack")
	for i in 4:
		_afterimage()
		battle.player_marker.position += Vector2(60, 0)
		if await _wait(0.04):
			return true
	battle.player_sprite.modulate.a = 0.0
	t = _tw().set_parallel(true)
	t.tween_property(battle.cinema_overlay, "color", Color(0.0, 0.04, 0.03, 0.85), 0.25)
	t.tween_property(battle.background, "modulate", Color(0.25, 0.3, 0.3), 0.25)
	_cam_to(t, enemy_c + Vector2(0, 20), 1.35, 0.3)
	if await _wait(0.45):
		return true

	# cinco tajos que no se ven venir
	var angles := [-0.35, 0.5, -1.1, 0.15, 1.2]
	for i in 5:
		var s := _sprite(_tex("slash_line.png"), 4, 18.0, false, enemy_c + Vector2(randf_range(-25, 25), randf_range(-35, 25)), PX * 1.6)
		s.rotation = angles[i]
		s.animation_finished.connect(s.queue_free)
		AudioManager.play_sfx("blade_cut", 0.0, 0.15)
		battle.fx.shake(7.0, 0.1)
		battle._flash_sprite(battle.enemy_sprite, Color(2, 2, 2))
		if await _wait(0.13):
			return true
	if await _wait(0.35):
		return true

	# el último: en cruz, crítico
	for a in [0.6, -0.6]:
		var x := _sprite(_tex("slash_line.png"), 4, 12.0, false, enemy_c, PX * 2.6)
		x.rotation = a
		x.animation_finished.connect(x.queue_free)
	AudioManager.play_sfx("excalibur_slash", -4.0)
	AudioManager.play_sfx("hit_crit")
	_flash_screen(1.0, 0.5)
	battle.fx.shake(26.0, 0.45)
	_shockwave(enemy_c, 6.0, 1.0, 0.5)
	if await _wait(0.6):
		return true

	# vuelve a su lugar
	battle.player_marker.position = _player_pos
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_sprite, "modulate:a", 1.0, 0.2)
	t.tween_property(battle.cinema_overlay, "color", Color(0, 0, 0, 0.4), 0.4)
	t.tween_property(battle.background, "modulate", _bg_mod, 0.4)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- más piezas comunes
## Lleva al héroe a `to` dejando estelas.
func _dash(to: Vector2, steps := 4) -> void:
	var from: Vector2 = battle.player_marker.position
	for i in steps:
		_afterimage()
		battle.player_marker.position = from.lerp(to, float(i + 1) / steps)
		await get_tree().create_timer(0.03, false).timeout

func _overlay(color: Color, alpha: float, bg: Color, time := 0.35) -> void:
	var t := _tw().set_parallel(true)
	t.tween_property(battle.cinema_overlay, "color", Color(color, alpha), time)
	t.tween_property(battle.background, "modulate", bg, time)

func _burst(pos: Vector2, amount: int, speed: float, gravity := 600.0, tex: Texture2D = null) -> CPUParticles2D:
	var b := _particles(pos, amount, 0.9)
	if tex:
		b.texture = tex
		b.color_ramp = null
		b.scale_amount_min = PX
		b.scale_amount_max = PX
	b.one_shot = true
	b.explosiveness = 1.0
	b.direction = Vector2(0, -1)
	b.spread = 180.0
	b.initial_velocity_min = speed * 0.4
	b.initial_velocity_max = speed
	b.gravity = Vector2(0, gravity)
	return b

func _frame(tex: Texture2D, count: int, i: int) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = tex
	var w := tex.get_width() / count
	a.region = Rect2(i * w, 0, w, tex.get_height())
	return a

func _impact(pos: Vector2, shake := 26.0, flash := 0.8) -> void:
	battle.fx.shake(shake, 0.45)
	_flash_screen(flash, 0.4)
	battle._flash_sprite(battle.enemy_sprite, Color(2, 2, 2))
	_shockwave(pos, 5.0, 1.0, 0.5)

# ----------------------------------------------------------------- Juicio del Baluarte (Caballero)
## Salta fuera de la pantalla y cae con la espada sobre el enemigo: el piso se parte. ~3.8 s
func _salto() -> bool:
	var feet_e: Vector2 = battle.enemy_marker.position
	var t := _tw().set_parallel(true)
	_cam_to(t, battle.player_marker.position + Vector2(40, -70), 1.3, 0.5)
	_overlay(Color(0.12, 0.06, 0.02), 0.5, Color(0.85, 0.75, 0.65))
	# se agacha
	t.tween_property(battle.player_sprite, "scale", Vector2(1.15, 0.8), 0.35)
	if await _wait(0.5):
		return true
	AudioManager.play_sfx("swing")
	battle.player_sprite.scale = Vector2(0.85, 1.2)
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", Vector2(620, -260), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_cam_to(t, Vector2(820, 330), 1.15, 0.5)
	for i in 3:
		_afterimage()
		if await _wait(0.08):
			return true
	battle.player_sprite.scale = Vector2.ONE
	# brillo arriba antes de caer
	var glint := _sprite(_tex("starburst_luz.png"), 5, 14.0, false, Vector2(820, 30), PX * 1.2)
	glint.animation_finished.connect(glint.queue_free)
	AudioManager.play_sfx("cutin", -6.0)
	if await _wait(0.45):
		return true
	# cae
	battle._play_player("attack")
	battle.player_marker.position = feet_e + Vector2(-140, -700)
	t = _tw()
	t.tween_property(battle.player_marker, "position", feet_e + Vector2(-110, 0), 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_afterimage()
	if await _wait(0.16):
		return true
	AudioManager.play_sfx("anvil_slam")
	AudioManager.play_sfx("hit_crit")
	_impact(battle._enemy_center(), 32.0, 0.9)
	var cr := _sprite(_tex("crack.png"), 3, 12.0, false, feet_e + Vector2(-40, 6), PX * 2.2)
	var d := _sprite(_tex("dust.png"), 4, 10.0, false, feet_e + Vector2(-40, -30), PX * 2.4)
	d.animation_finished.connect(d.queue_free)
	_shockwave(feet_e + Vector2(-40, 0), 10.0, 0.25, 0.7)
	_burst(feet_e + Vector2(-40, -10), 40, 650.0, 1400.0)
	if await _wait(0.9):
		return true
	# vuelve de un salto
	AudioManager.play_sfx("dodge")
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", _player_pos, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(cr, "modulate:a", 0.0, 0.6)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Sello Sagrado (Templario)
## Una columna de luz baja sobre el héroe y un sello lo envuelve. ~3.8 s
func _sello() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var center: Vector2 = battle._player_center()
	battle._play_player("cast")
	AudioManager.play_sfx("ulti_charge")
	var t := _tw().set_parallel(true)
	_cam_to(t, feet + Vector2(60, -110), 1.25, 0.6)
	_overlay(Color(0.15, 0.1, 0.0), 0.55, Color(0.8, 0.75, 0.6))
	var circle := _circle(feet + Vector2(0, -4), "luz", 1.8)
	var motes := _particles(feet + Vector2(0, -10), 50, 1.2)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(110, 10)
	motes.direction = Vector2(0, -1)
	motes.spread = 8.0
	motes.initial_velocity_min = 90.0
	motes.initial_velocity_max = 200.0
	if await _wait(1.0):
		return true
	# baja la columna
	AudioManager.play_sfx("excalibur_charge", -4.0)
	var pillar := Sprite2D.new()
	pillar.texture = _tex("pillar_luz.png")
	pillar.position = Vector2(feet.x, feet.y - 128 * PX * 0.75)
	pillar.scale = Vector2(0, PX * 1.5)
	_world.add_child(pillar)
	t = _tw()
	t.tween_property(pillar, "scale:x", PX * 2.2, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_flash_screen(0.6, 0.4)
	battle.fx.shake(10.0, 0.4)
	_shockwave(feet, 8.0, 0.3, 0.7)
	if await _wait(0.4):
		return true
	# el héroe se llena de luz y aparecen las estrellitas del sello
	AudioManager.play_sfx("heal")
	t = _tw()
	t.tween_property(battle.player_sprite, "modulate", Color(1.8, 1.7, 1.2), 0.3)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 0.5)
	for off in [Vector2(-70, -40), Vector2(70, -10), Vector2(0, -110)]:
		var b := _sprite(_tex("starburst_luz.png"), 5, 12.0, false, center + off, PX * 1.4)
		b.animation_finished.connect(b.queue_free)
		AudioManager.play_sfx("star_hit", -8.0)
		if await _wait(0.25):
			return true
	if await _wait(0.4):
		return true
	motes.emitting = false
	t = _tw().set_parallel(true)
	t.tween_property(pillar, "scale:x", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(circle, "modulate:a", 0.0, 0.5)
	_cam_to(t, _cam_pos, 1.0, 0.6)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Golpe a Sueldo (Mercenario)
## Tira una moneda, llueve oro y cobra con un golpe que hace saltar monedas. ~4 s
func _sueldo() -> bool:
	var center: Vector2 = battle._player_center()
	var enemy_c: Vector2 = battle._enemy_center()
	var coin_tex := _tex("coin.png")
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(60, -40), 1.35, 0.5)
	_overlay(Color(0.15, 0.1, 0.0), 0.45, Color(1.05, 0.9, 0.6))
	# la moneda al aire
	var c := _sprite(coin_tex, 4, 14.0, true, center + Vector2(30, -20), PX * 1.5)
	AudioManager.play_sfx("coin")
	t = _tw()
	t.tween_property(c, "position:y", center.y - 260, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "position:y", center.y - 30, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.85):
		return true
	c.queue_free()
	AudioManager.play_sfx("buy")
	battle._flash_sprite(battle.player_sprite, Color(1.6, 1.4, 0.6))
	# llueve oro
	var rain := _particles(Vector2(640, -40), 50, 1.4)
	rain.texture = _frame(coin_tex, 4, 0)
	rain.color_ramp = null
	rain.scale_amount_min = PX * 0.8
	rain.scale_amount_max = PX * 1.3
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(700, 10)
	rain.direction = Vector2(0, 1)
	rain.spread = 10.0
	rain.initial_velocity_min = 200.0
	rain.initial_velocity_max = 400.0
	rain.gravity = Vector2(0, 500)
	t = _tw().set_parallel(true)
	_cam_to(t, Vector2(640, 380), 1.1, 0.5)
	for i in 3:
		AudioManager.play_sfx("coin", -6.0, 0.2)
		if await _wait(0.2):
			return true
	# cobra
	battle._play_player("attack")
	AudioManager.play_sfx("swing")
	await _dash(enemy_c + Vector2(-150, 56), 5)
	if _skipped:
		return true
	AudioManager.play_sfx("hit_crit")
	AudioManager.play_sfx("anvil_slam", -4.0)
	_impact(enemy_c, 28.0, 0.8)
	var sb := _sprite(_tex("starburst_luz.png"), 5, 14.0, false, enemy_c, PX * 2.5)
	sb.animation_finished.connect(sb.queue_free)
	_burst(enemy_c, 30, 700.0, 1200.0, _frame(coin_tex, 4, 0))
	rain.emitting = false
	for i in 4:
		AudioManager.play_sfx("coin", -4.0, 0.3)
		if await _wait(0.12):
			return true
	if await _wait(0.4):
		return true
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", _player_pos, 0.3)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.45):
		return true
	return false

# ----------------------------------------------------------------- Filo Astral (Mago de batalla)
## Un rayo cae sobre la espada, el héroe se carga y corta con otro rayo. ~4 s
func _filo() -> bool:
	var tip: Vector2 = battle.player_marker.position + Vector2(52, -84)
	var enemy_c: Vector2 = battle._enemy_center()
	var bolt_tex := _tex("bolt.png")
	battle._play_player("cast")
	var t := _tw().set_parallel(true)
	_cam_to(t, battle.player_marker.position + Vector2(50, -90), 1.35, 0.5)
	_overlay(Color(0.02, 0.02, 0.12), 0.65, Color(0.45, 0.45, 0.7))
	var g := _gather(tip, 150.0)
	AudioManager.play_sfx("ulti_charge")
	if await _wait(1.0):
		return true
	# rayo sobre la espada
	g.emitting = false
	AudioManager.play_sfx("thunder")
	var b := _sprite(bolt_tex, 3, 14.0, false, tip + Vector2(0, -80 * PX * 1.2), PX * 1.2)
	b.animation_finished.connect(b.queue_free)
	_flash_screen(0.8, 0.35)
	battle.fx.shake(14.0, 0.35)
	var sparks := _particles(tip, 30, 0.4)
	sparks.direction = Vector2(0, -1)
	sparks.spread = 180.0
	sparks.initial_velocity_min = 100.0
	sparks.initial_velocity_max = 260.0
	t = _tw()
	t.tween_property(battle.player_sprite, "modulate", Color(1.6, 1.6, 2.2), 0.15)
	if await _wait(0.6):
		return true
	# corte
	battle._play_player("attack")
	AudioManager.play_sfx("swing")
	sparks.emitting = false
	t = _tw().set_parallel(true)
	_cam_to(t, Vector2(700, 420), 1.15, 0.25)
	await _dash(enemy_c + Vector2(-150, 56), 5)
	if _skipped:
		return true
	var sl := _sprite(_tex("slash_line.png"), 4, 14.0, false, enemy_c, PX * 2.4)
	sl.rotation = -0.5
	sl.modulate = Color(1.2, 1.2, 0.6)
	sl.animation_finished.connect(sl.queue_free)
	var b2 := _sprite(bolt_tex, 3, 14.0, false, enemy_c + Vector2(0, -80 * PX * 1.5), PX * 1.5)
	b2.animation_finished.connect(b2.queue_free)
	AudioManager.play_sfx("thunder")
	AudioManager.play_sfx("excalibur_slash", -4.0)
	_impact(enemy_c, 30.0, 1.0)
	_burst(enemy_c, 40, 600.0, 300.0)
	battle.player_sprite.modulate = Color.WHITE
	if await _wait(0.8):
		return true
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", _player_pos, 0.3)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.45):
		return true
	return false

# ----------------------------------------------------------------- Mil Espejos (Ilusionista)
## Espejos que giran alrededor del héroe con sus reflejos, y se funden con él. ~3.8 s
func _espejos() -> bool:
	var center: Vector2 = battle._player_center()
	var color: Color = cfg.get("color", Color.WHITE)
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(40, -10), 1.4, 0.5)
	_overlay(Color(0.12, 0.02, 0.15), 0.65, Color(0.6, 0.45, 0.75))
	battle._play_player("cast")
	AudioManager.play_sfx("magic_cast")
	var spr: AnimatedSprite2D = battle.player_sprite
	var frame_tex := spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	var shards: Array[Sprite2D] = []
	var clones: Array[Sprite2D] = []
	for i in 8:
		var s := Sprite2D.new()
		s.texture = _tex("shard.png")
		s.scale = Vector2(PX, PX)
		s.modulate.a = 0.0
		_world.add_child(s)
		shards.append(s)
		if i % 2 == 0:
			var c := Sprite2D.new()
			c.texture = frame_tex
			c.offset = spr.offset
			c.scale = spr.global_scale
			c.modulate = Color(color.lightened(0.4), 0.0)
			_world.add_child(c)
			clones.append(c)
	var place := func(ang: float, r: float) -> void:
		for i in shards.size():
			var a := ang + TAU * i / shards.size()
			shards[i].position = center + Vector2(cos(a), sin(a) * 0.55) * r
			shards[i].rotation = a + PI / 2
		for j in clones.size():
			var a := -ang * 0.7 + TAU * j / clones.size() + 0.4
			clones[j].position = center + Vector2(cos(a), sin(a) * 0.4) * r * 0.75 + Vector2(0, 56)
	place.call(0.0, 200.0)
	t = _tw().set_parallel(true)
	for s in shards:
		t.tween_property(s, "modulate:a", 1.0, 0.3)
	for c in clones:
		t.tween_property(c, "modulate:a", 0.6, 0.4)
	var spin := _tw()
	spin.tween_method(func(v: float) -> void: place.call(v, 200.0 - v * 22.0), 0.0, 6.0, 2.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	AudioManager.play_sfx("shield")
	for i in 4:
		AudioManager.play_sfx("dodge", -6.0, 0.2)
		if await _wait(0.45):
			return true
	if await _wait(0.4):
		return true
	# se juntan en el héroe
	t = _tw().set_parallel(true)
	for s in shards:
		t.tween_property(s, "position", center, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(s, "modulate:a", 0.0, 0.2)
	for c in clones:
		t.tween_property(c, "position", center + Vector2(0, 56), 0.2)
		t.tween_property(c, "modulate:a", 0.0, 0.2)
	if await _wait(0.2):
		return true
	AudioManager.play_sfx("awakening", -4.0)
	_flash_screen(0.8, 0.4)
	_shockwave(center, 6.0, 1.0, 0.5)
	battle.fx.shake(10.0, 0.3)
	t = _tw()
	for i in 3:
		t.tween_property(spr, "modulate", Color(color, 0.5), 0.1)
		t.tween_property(spr, "modulate", Color.WHITE, 0.1)
	if await _wait(0.6):
		return true
	t = _tw().set_parallel(true)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.4):
		return true
	return false

# ----------------------------------------------------------------- Danza de Acero (Duelista)
## Cuatro estocadas de un lado y del otro, la última atraviesa. ~3.8 s
func _danza() -> bool:
	var enemy_c: Vector2 = battle._enemy_center()
	var feet_e: Vector2 = battle.enemy_marker.position
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(700, 420), 1.2, 0.4)
	_overlay(Color(0.03, 0.05, 0.08), 0.6, Color(0.55, 0.6, 0.7))
	if await _wait(0.4):
		return true
	AudioManager.play_sfx("swing")
	await _dash(feet_e + Vector2(-140, 0), 5)
	if _skipped:
		return true
	t = _tw().set_parallel(true)
	_cam_to(t, enemy_c + Vector2(0, 30), 1.4, 0.3)
	var sides := [-1, 1, -1, 1]
	var ys := [-30.0, 10.0, -10.0, 0.0]
	for i in 4:
		var side: int = sides[i]
		battle.player_marker.position = feet_e + Vector2(140 * side, 0)
		battle.player_sprite.flip_h = side > 0
		_afterimage()
		battle._play_player("attack")
		var th := _sprite(_tex("thrust.png"), 3, 16.0, false, enemy_c + Vector2(-side * 20, ys[i]), PX * (1.0 if i < 3 else 1.7))
		th.flip_h = side > 0
		th.modulate = Color(0.85, 0.95, 1.2)
		th.animation_finished.connect(th.queue_free)
		AudioManager.play_sfx("blade_cut")
		AudioManager.play_sfx("hit", -4.0)
		battle._flash_sprite(battle.enemy_sprite, Color(2, 2, 2))
		battle.fx.shake(9.0 if i < 3 else 26.0, 0.15)
		if i == 3:
			_impact(enemy_c, 26.0, 0.9)
		if await _wait(0.3 if i < 3 else 0.7):
			return true
	battle.player_sprite.flip_h = false
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", _player_pos, 0.35).set_trans(Tween.TRANS_SINE)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Sentencia (Asesino)
## La mira se clava en el enemigo, silencio, y una sola puñalada por la espalda. ~3.8 s
func _sentencia() -> bool:
	var enemy_c: Vector2 = battle._enemy_center()
	var feet_e: Vector2 = battle.enemy_marker.position
	var t := _tw().set_parallel(true)
	_overlay(Color(0.08, 0.0, 0.0), 0.85, Color(0.35, 0.2, 0.2), 0.4)
	_cam_to(t, enemy_c + Vector2(0, 20), 1.35, 0.6)
	var r := Sprite2D.new()
	r.texture = _tex("reticle.png")
	r.position = enemy_c
	r.scale = Vector2(PX * 3, PX * 3)
	r.modulate.a = 0.0
	_world.add_child(r)
	t.tween_property(r, "modulate:a", 1.0, 0.3)
	t.tween_property(r, "scale", Vector2(PX * 1.3, PX * 1.3), 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(r, "rotation", PI / 2, 0.9).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	for i in 3:
		AudioManager.play_sfx("ui_move")
		if await _wait(0.25):
			return true
	AudioManager.play_sfx("stun", -4.0)
	battle.player_sprite.modulate.a = 0.0
	# latidos
	for i in 2:
		battle.fx.shake(4.0, 0.1)
		AudioManager.play_sfx("hit", -12.0)
		if await _wait(0.35):
			return true
	# por la espalda
	battle.player_marker.position = feet_e + Vector2(130, 0)
	battle.player_sprite.flip_h = true
	battle.player_sprite.modulate.a = 1.0
	battle._play_player("attack")
	_afterimage()
	var th := _sprite(_tex("thrust.png"), 3, 14.0, false, enemy_c + Vector2(10, 0), PX * 1.8)
	th.flip_h = true
	th.modulate = Color(1.0, 0.5, 0.5)
	th.animation_finished.connect(th.queue_free)
	_flash.color = Color(1.0, 0.15, 0.1, 0.0)
	AudioManager.play_sfx("blade_cut")
	AudioManager.play_sfx("hit_crit")
	_flash_screen(0.75, 0.6)
	battle.fx.shake(22.0, 0.4)
	battle._flash_sprite(battle.enemy_sprite, Color(2.0, 0.5, 0.5))
	t = _tw().set_parallel(true)
	t.tween_property(r, "scale", Vector2(PX * 2.4, PX * 2.4), 0.4)
	t.tween_property(r, "modulate:a", 0.0, 0.4)
	_burst(enemy_c, 25, 400.0, 900.0)
	if await _wait(1.0):
		return true
	_flash.color = Color(1, 1, 1, 0)
	battle.player_sprite.flip_h = false
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", _player_pos, 0.3)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.4):
		return true
	return false

# ----------------------------------------------------------------- Pacto Sombrío (Brujo)
## Tentáculos de sombra atrapan al enemigo y su vida viaja hasta el héroe. ~4 s
func _pacto() -> bool:
	var enemy_c: Vector2 = battle._enemy_center()
	var feet_e: Vector2 = battle.enemy_marker.position
	var center: Vector2 = battle._player_center()
	battle._play_player("cast")
	var t := _tw().set_parallel(true)
	_overlay(Color(0.08, 0.0, 0.12), 0.7, Color(0.55, 0.35, 0.7), 0.5)
	_cam_to(t, Vector2(760, 430), 1.2, 0.6)
	var circle := _circle(feet_e + Vector2(0, -4), "sombra", 1.7)
	AudioManager.play_sfx("curse")
	if await _wait(0.6):
		return true
	var tent: Array[AnimatedSprite2D] = []
	for i in 5:
		var off := Vector2(-150 + i * 75, randf_range(-6, 10))
		var s := _sprite(_tex("tendril.png"), 4, 10.0, false, feet_e + off + Vector2(0, -28 * PX * 1.3), PX * 1.3)
		s.flip_h = i % 2 == 1
		tent.append(s)
		AudioManager.play_sfx("poison", -6.0, 0.2)
		if await _wait(0.12):
			return true
	battle.fx.shake(8.0, 0.4)
	battle._flash_sprite(battle.enemy_sprite, Color(1.2, 0.5, 1.6))
	if await _wait(0.3):
		return true
	# la vida viaja del enemigo al héroe
	AudioManager.play_sfx("drain")
	var dir := (center - enemy_c)
	var flow := _particles(enemy_c, 70, dir.length() / 600.0)
	flow.direction = dir.normalized()
	flow.spread = 6.0
	flow.initial_velocity_min = 560.0
	flow.initial_velocity_max = 640.0
	flow.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	flow.emission_sphere_radius = 40.0
	var g := Gradient.new()
	g.set_color(0, Color(0.7, 0.2, 1.0))
	g.set_color(1, Color(1.0, 0.3, 0.3, 0.0))
	flow.color_ramp = g
	t = _tw().set_parallel(true)
	_cam_to(t, Vector2(640, 420), 1.0, 0.8)
	t = _tw()
	for i in 3:
		t.tween_property(battle.enemy_sprite, "modulate", Color(0.7, 0.4, 0.9), 0.2)
		t.tween_property(battle.enemy_sprite, "modulate", Color.WHITE, 0.2)
	if await _wait(0.9):
		return true
	AudioManager.play_sfx("heal")
	t = _tw()
	t.tween_property(battle.player_sprite, "modulate", Color(1.6, 1.0, 1.8), 0.2)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 0.4)
	_shockwave(center, 3.0, 1.0, 0.4)
	if await _wait(0.4):
		return true
	flow.emitting = false
	t = _tw().set_parallel(true)
	for s in tent:
		t.tween_property(s, "scale:y", 0.0, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(circle, "modulate:a", 0.0, 0.5)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- piezas de las ultis finales
## Pone un nodo detrás de los luchadores (encima del fondo; si over_dim, también encima del velo).
func _put_behind(n: Node2D, over_dim := false) -> void:
	battle.add_child(n)
	var ref: Node = battle.cinema_overlay if over_dim else battle.background
	battle.move_child(n, ref.get_index() + 1)
	_behind.append(n)

## "Dominio": el campo se vuelve un cielo de nebulosa (las ultis finales pasan en otro lado).
func _domain(element: String, alpha := 1.0, time := 0.6, drift_on := true) -> Sprite2D:
	var d := Sprite2D.new()
	d.texture = _tex("nebula_%s.png" % element)
	d.position = VIEW / 2.0
	d.scale = Vector2(PX * 1.25, PX * 1.25)
	d.modulate = Color(1, 1, 1, 0)
	_put_behind(d)
	var t := _tw()
	t.tween_property(d, "modulate:a", alpha, time)
	if drift_on:
		var drift := _tw()
		drift.tween_property(d, "position", VIEW / 2.0 + Vector2(-40, 10), 8.0)
	return d

func _domain_out(d: Sprite2D, time := 0.5) -> void:
	var t := _tw()
	t.tween_property(d, "modulate:a", 0.0, time)

func _plain(tex: Texture2D, pos: Vector2, k: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	s.scale = Vector2(k, k)
	_world.add_child(s)
	return s

## Proyectil simple (sprite quieto) de a hasta b.
func _throw(tex: Texture2D, a: Vector2, b: Vector2, time: float, k: float) -> Sprite2D:
	var s := _plain(tex, a, k)
	s.rotation = (b - a).angle()
	var t := _tw()
	t.tween_property(s, "position", b, time)
	t.tween_callback(s.queue_free)
	return s

# ----------------------------------------------------------------- Supernova (Archimago)
## Viaje al espacio: tres círculos en el cielo, nace un sol, colapsa y explota. ~6.8 s
func _supernova() -> bool:
	var tip: Vector2 = battle.player_marker.position + Vector2(64, -78)
	var enemy_c: Vector2 = battle._enemy_center()
	var sky := Vector2(820, 200)
	battle._play_player("cast")
	AudioManager.play_sfx("ulti_charge")
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(420, 460), 1.3, 0.6)
	_overlay(Color(0.15, 0.02, 0.0), 0.35, Color(0.6, 0.4, 0.35), 0.6)
	var circle := _circle(battle.player_marker.position + Vector2(0, -4), "fuego", 1.5)
	var g := _gather(tip)
	var dom := _domain("fuego", 1.0, 0.9)
	if await _wait(1.0):
		return true
	# tres círculos gigantes en el cielo
	g.emitting = false
	AudioManager.play_sfx("divine")
	t = _tw().set_parallel(true)
	_cam_to(t, Vector2(760, 300), 1.05, 0.7)
	var rings: Array[Node2D] = []
	for i in 3:
		var root := Node2D.new()
		root.position = sky + Vector2(0, 40 - i * 40)
		root.scale = Vector2.ZERO
		_world.add_child(root)
		var c := Sprite2D.new()
		c.texture = _tex("circle_fuego.png")
		root.add_child(c)
		var k := PX * (1.4 + i * 0.9)
		var tt := _tw().set_parallel(true)
		tt.tween_property(root, "scale", Vector2(k, k * 0.42), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(i * 0.18)
		tt.tween_property(c, "rotation", TAU * (1 if i % 2 == 0 else -1), 4.0)
		rings.append(root)
	for i in 3:
		AudioManager.play_sfx("magic_cast", -6.0)
		if await _wait(0.2):
			return true
	if await _wait(0.4):
		return true
	# nace el sol
	AudioManager.play_sfx("fire_cast")
	AudioManager.play_sfx("excalibur_charge", -4.0)
	var ray := _plain(_tex("rays_fuego.png"), sky, 0.0)
	var sun := _sprite(_tex("sun.png"), 4, 10.0, true, sky, 0.0)
	t = _tw().set_parallel(true)
	t.tween_property(sun, "scale", Vector2(PX * 2.6, PX * 2.6), 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(ray, "scale", Vector2(PX * 3.4, PX * 3.4), 1.3)
	t.tween_property(ray, "rotation", 2.0, 2.0)
	battle.fx.shake(5.0, 1.3)
	var feed := _gather(sky, 360.0)
	feed.amount = 90
	if await _wait(1.3):
		return true
	# colapsa
	feed.emitting = false
	t = _tw().set_parallel(true)
	t.tween_property(sun, "scale", Vector2(PX * 0.25, PX * 0.25), 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	t.tween_property(sun, "modulate", Color(3, 3, 3), 0.3)
	t.tween_property(ray, "scale", Vector2(PX * 0.5, PX * 0.5), 0.3)
	for r in rings:
		t.tween_property(r, "scale", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	if await _wait(0.45):
		return true
	# ¡SUPERNOVA!
	sun.queue_free()
	ray.queue_free()
	AudioManager.play_sfx("explosion_big")
	AudioManager.play_sfx("excalibur_slash", -2.0)
	var f := _tw()
	f.tween_property(_flash, "color:a", 1.0, 0.03)
	f.tween_interval(0.18)
	f.tween_property(_flash, "color:a", 0.0, 0.9)
	battle.fx.shake(42.0, 1.1)
	var boom := _sprite(_tex("explosion.png"), 6, 8.0, false, sky, PX * 5.0)
	boom.animation_finished.connect(boom.queue_free)
	for i in 3:
		_shockwave(sky, 8.0 + i * 5.0, 1.0, 0.6 + i * 0.25)
	_burst(sky, 90, 1100.0, 200.0)
	if await _wait(0.5):
		return true
	# la lluvia de fuego cae sobre el enemigo
	t = _tw().set_parallel(true)
	_cam_to(t, enemy_c + Vector2(-40, -20), 1.15, 0.5)
	for i in 6:
		var target := enemy_c + Vector2(randf_range(-110, 110), randf_range(-70, 50))
		var m := _sprite(_tex("meteor.png"), 4, 12.0, true, sky + Vector2(randf_range(-80, 80), 0), PX * 0.9)
		m.offset = Vector2(-8, -8)
		m.rotation = (target - m.position).angle() - PI / 4
		var tt := _tw()
		tt.tween_property(m, "position", target, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tt.tween_callback(m.queue_free)
		tt.tween_callback(func() -> void:
			if _skipped:
				return
			var b := _sprite(_tex("starburst_fuego.png"), 5, 14.0, false, target, PX * 2.4)
			b.animation_finished.connect(b.queue_free)
			battle.fx.shake(14.0, 0.15)
			AudioManager.play_sfx("fire_hit", -2.0, 0.15)
			battle._flash_sprite(battle.enemy_sprite, Color(2, 1.4, 1)))
		if await _wait(0.13):
			return true
	if await _wait(0.6):
		return true
	var big := _sprite(_tex("explosion.png"), 6, 9.0, false, enemy_c, PX * 2.8)
	big.animation_finished.connect(big.queue_free)
	AudioManager.play_sfx("explosion_big", -3.0)
	_impact(enemy_c, 30.0, 0.7)
	_domain_out(dom, 0.8)
	t = _tw().set_parallel(true)
	t.tween_property(circle, "modulate:a", 0.0, 0.4)
	_cam_to(t, _cam_pos, 1.0, 0.8)
	battle._play_player("idle")
	if await _wait(0.7):
		return true
	return false

# ----------------------------------------------------------------- Martillo del Yunque Eterno (Paladín)
## Se abre el cielo, baja un martillo de luz colosal y aplasta al enemigo. ~6.5 s
func _martillo() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var feet_e: Vector2 = battle.enemy_marker.position
	var enemy_c: Vector2 = battle._enemy_center()
	battle._play_player("attack")
	AudioManager.play_sfx("ulti_charge")
	var t := _tw().set_parallel(true)
	_cam_to(t, feet + Vector2(60, -110), 1.3, 0.6)
	var dom := _domain("luz", 0.8, 0.8)
	var circle := _circle(feet + Vector2(0, -4), "luz", 1.7)
	var motes := _particles(feet + Vector2(0, -10), 60, 1.2)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(120, 10)
	motes.direction = Vector2(0, -1)
	motes.spread = 6.0
	motes.initial_velocity_min = 120.0
	motes.initial_velocity_max = 260.0
	t = _tw()
	t.tween_property(battle.player_sprite, "modulate", Color(1.6, 1.4, 0.8), 0.6)
	if await _wait(1.1):
		return true
	# el cielo se abre sobre el enemigo
	AudioManager.play_sfx("divine")
	t = _tw().set_parallel(true)
	_cam_to(t, Vector2(800, 320), 1.05, 0.7)
	var pillars: Array[Sprite2D] = []
	for i in 3:
		var p := Sprite2D.new()
		p.texture = _tex("pillar_luz.png")
		p.position = Vector2(feet_e.x - 160 + i * 160, feet_e.y - 128 * PX * 0.75)
		p.scale = Vector2(0, PX * 1.5)
		_world.add_child(p)
		var tt := _tw()
		tt.tween_property(p, "scale:x", PX * 1.0, 0.25).set_delay(0.15 * i)
		pillars.append(p)
	if await _wait(0.7):
		return true
	# aparece el martillo, alzado
	AudioManager.play_sfx("excalibur_charge")
	var hammer := Sprite2D.new()
	hammer.texture = _tex("giant_hammer.png")
	hammer.offset = Vector2(0, -30)         # gira desde la punta del mango
	hammer.position = feet_e + Vector2(-400, -40)
	hammer.scale = Vector2(PX * 1.7, PX * 1.7)
	hammer.rotation = -0.2
	hammer.modulate = Color(3, 3, 3, 0)
	_world.add_child(hammer)
	t = _tw().set_parallel(true)
	t.tween_property(hammer, "modulate", Color(1.3, 1.2, 1.0, 1), 0.6)
	t.tween_property(hammer, "rotation", -0.65, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	battle.fx.shake(6.0, 1.0)
	if await _wait(1.0):
		return true
	# ¡golpe!
	AudioManager.play_sfx("swing")
	t = _tw()
	t.tween_property(hammer, "rotation", 1.45, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.2):
		return true
	AudioManager.play_sfx("anvil_slam")
	AudioManager.play_sfx("explosion_big")
	var f := _tw()
	f.tween_property(_flash, "color:a", 1.0, 0.03)
	f.tween_interval(0.12)
	f.tween_property(_flash, "color:a", 0.0, 0.7)
	battle.fx.shake(44.0, 0.9)
	battle._flash_sprite(battle.enemy_sprite, Color(2, 2, 2))
	var cr := _sprite(_tex("crack.png"), 3, 12.0, false, feet_e + Vector2(0, 8), PX * 3.4)
	var d := _sprite(_tex("dust.png"), 4, 9.0, false, feet_e + Vector2(0, -50), PX * 3.6)
	d.animation_finished.connect(d.queue_free)
	for i in 3:
		_shockwave(feet_e, 10.0 + i * 5.0, 0.25, 0.6 + i * 0.2)
	var sb := _sprite(_tex("starburst_luz.png"), 5, 12.0, false, enemy_c, PX * 3.5)
	sb.animation_finished.connect(sb.queue_free)
	_burst(feet_e + Vector2(0, -20), 60, 900.0, 1500.0)
	motes.emitting = false
	battle.fx.play("stun", battle._enemy_top())
	if await _wait(0.9):
		return true
	t = _tw().set_parallel(true)
	t.tween_property(hammer, "modulate:a", 0.0, 0.5)
	t.tween_property(hammer, "position:y", hammer.position.y - 120, 0.5)
	t.tween_property(cr, "modulate:a", 0.0, 0.7)
	t.tween_property(circle, "modulate:a", 0.0, 0.4)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 0.4)
	for p in pillars:
		t.tween_property(p, "scale:x", 0.0, 0.4)
	_domain_out(dom, 0.6)
	_cam_to(t, _cam_pos, 1.0, 0.7)
	battle._play_player("idle")
	if await _wait(0.6):
		return true
	return false

# ----------------------------------------------------------------- Estocada Perfecta (Maestro de esgrima)
## Se detiene el tiempo: diez estocadas quedan congeladas alrededor del enemigo, el tiempo
## vuelve y entran todas juntas; después una sola que lo atraviesa. ~6 s
func _estocada() -> bool:
	var enemy_c: Vector2 = battle._enemy_center()
	var feet_e: Vector2 = battle.enemy_marker.position
	var t := _tw().set_parallel(true)
	_cam_to(t, battle._player_center() + Vector2(30, -20), 1.45, 0.5)
	if await _wait(0.5):
		return true
	# el tiempo se detiene
	AudioManager.play_sfx("time_stop")
	_overlay(Color(0.08, 0.08, 0.12), 0.55, Color(0.45, 0.45, 0.5), 0.3)
	var gl := _sprite(_tex("starburst_luz.png"), 5, 12.0, false, battle._player_center() + Vector2(4, -26), PX * 0.9)
	gl.animation_finished.connect(gl.queue_free)
	_shockwave(battle._player_center(), 14.0, 1.0, 0.8)
	if await _wait(0.6):
		return true
	_afterimage()
	battle.player_sprite.modulate.a = 0.0
	t = _tw().set_parallel(true)
	_cam_to(t, enemy_c + Vector2(0, 20), 1.3, 0.4)
	# diez estocadas congeladas
	var th_tex := _tex("thrust.png")
	var frozen: Array[Sprite2D] = []
	for i in 10:
		var a := TAU * i / 10.0 + 0.2
		var s := _plain(_frame(th_tex, 3, 1), enemy_c + Vector2(cos(a), sin(a)) * 260.0, PX * 0.9)
		s.rotation = a + PI          # apuntan al enemigo
		s.offset = Vector2(48, 0)
		s.modulate = Color(0.85, 0.95, 1.2, 0.0)
		var tt := _tw()
		tt.tween_property(s, "modulate:a", 0.9, 0.08)
		frozen.append(s)
		AudioManager.play_sfx("blade_cut", -10.0, 0.3)
		if await _wait(0.09):
			return true
	if await _wait(0.4):
		return true
	# el tiempo vuelve: entran todas
	_overlay(Color(0, 0, 0), 0.4, Color(0.7, 0.7, 0.75), 0.1)
	t = _tw().set_parallel(true)
	for s in frozen:
		t.tween_property(s, "position", enemy_c - Vector2(48, 0).rotated(s.rotation) * PX * 0.9, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.12):
		return true
	for s in frozen:
		s.queue_free()
	AudioManager.play_sfx("hit_crit")
	AudioManager.play_sfx("blade_cut")
	_impact(enemy_c, 24.0, 0.6)
	if await _wait(0.5):
		return true
	# la perfecta
	battle.player_marker.position = feet_e + Vector2(-420, 0)
	battle.player_sprite.modulate.a = 1.0
	battle._play_player("attack")
	await _dash(feet_e + Vector2(260, 0), 6)
	if _skipped:
		return true
	battle.player_sprite.flip_h = true
	var big := _sprite(th_tex, 3, 12.0, false, enemy_c + Vector2(-80, 0), PX * 3.4)
	big.animation_finished.connect(big.queue_free)
	AudioManager.play_sfx("excalibur_slash")
	AudioManager.play_sfx("hit_crit")
	var f := _tw()
	f.tween_property(_flash, "color:a", 1.0, 0.03)
	f.tween_interval(0.1)
	f.tween_property(_flash, "color:a", 0.0, 0.6)
	battle.fx.shake(36.0, 0.6)
	_shockwave(enemy_c, 9.0, 1.0, 0.6)
	_burst(enemy_c, 26, 800.0, 900.0, _tex("shard.png"))
	if await _wait(1.0):
		return true
	battle.player_sprite.flip_h = false
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", _player_pos, 0.35)
	_overlay(Color(0, 0, 0), 0.3, _bg_mod, 0.4)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Runa Final (Espadachín arcano)
## Cinco runas cargan la espada; detrás del héroe se alza una espada de fuego gigante que cae
## sobre el enemigo y hace estallar una columna de fuego. ~6.5 s
func _runa() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var tip: Vector2 = feet + Vector2(52, -84)
	var feet_e: Vector2 = battle.enemy_marker.position
	var enemy_c: Vector2 = battle._enemy_center()
	battle._play_player("cast")
	var t := _tw().set_parallel(true)
	_cam_to(t, feet + Vector2(40, -100), 1.35, 0.5)
	_overlay(Color(0.15, 0.02, 0.0), 0.65, Color(0.6, 0.35, 0.3), 0.4)
	var runes: Array[Sprite2D] = []
	for i in 5:
		var a := -PI * 0.9 + i * PI * 0.2
		var r := _plain(_tex("circle_fuego.png"), tip + Vector2(cos(a), sin(a)) * 170.0, 0.0)
		var tt := _tw().set_parallel(true)
		tt.tween_property(r, "scale", Vector2(PX * 0.55, PX * 0.55), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tt.tween_property(r, "rotation", TAU, 3.0)
		runes.append(r)
		AudioManager.play_sfx("magic_cast", -6.0)
		_throw(_tex("ember.png"), r.position, tip, 0.25, PX * 2)
		if await _wait(0.22):
			return true
	# la espada se enciende
	AudioManager.play_sfx("fire_cast")
	var fire := _particles(tip, 40, 0.5)
	fire.direction = Vector2(0, -1)
	fire.spread = 30.0
	fire.initial_velocity_min = 60.0
	fire.initial_velocity_max = 160.0
	t = _tw().set_parallel(true)
	for r in runes:
		t.tween_property(r, "position", tip, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(r, "scale", Vector2.ZERO, 0.25)
	if await _wait(0.25):
		return true
	_flash_screen(0.6, 0.3)
	# se alza la espada gigante
	AudioManager.play_sfx("excalibur_charge")
	var sw := Sprite2D.new()
	sw.texture = _tex("giant_sword.png")
	sw.offset = Vector2(0, -36)          # gira desde la empuñadura
	sw.position = feet + Vector2(-30, 40)
	sw.scale = Vector2(PX * 2.2, 0)
	sw.rotation = -0.25
	sw.modulate = Color(1.8, 0.9, 0.45)
	_put_behind(sw, true)
	t = _tw().set_parallel(true)
	t.tween_property(sw, "scale:y", PX * 2.2, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_cam_to(t, Vector2(640, 340), 1.0, 0.6)
	var blade_fire := _particles(feet + Vector2(-30, -350), 70, 0.6)
	blade_fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	blade_fire.emission_rect_extents = Vector2(30, 300)
	blade_fire.direction = Vector2(0, -1)
	blade_fire.initial_velocity_min = 40.0
	blade_fire.initial_velocity_max = 120.0
	battle.fx.shake(6.0, 1.0)
	if await _wait(1.0):
		return true
	# cae sobre el enemigo
	blade_fire.emitting = false
	AudioManager.play_sfx("swing")
	battle._play_player("attack")
	t = _tw()
	t.tween_property(sw, "rotation", 1.25, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.22):
		return true
	AudioManager.play_sfx("explosion_big")
	AudioManager.play_sfx("excalibur_slash", -3.0)
	_impact(enemy_c, 36.0, 0.9)
	var col := Sprite2D.new()
	col.texture = _tex("pillar_fuego.png")
	col.position = Vector2(feet_e.x, feet_e.y - 128 * PX * 0.75)
	col.scale = Vector2(0, PX * 1.5)
	_world.add_child(col)
	var boom := _sprite(_tex("explosion.png"), 6, 9.0, false, enemy_c, PX * 2.8)
	boom.animation_finished.connect(boom.queue_free)
	t = _tw()
	t.tween_property(col, "scale:x", PX * 2.6, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.5)
	t.tween_property(col, "scale:x", 0.0, 0.35)
	_burst(feet_e + Vector2(0, -40), 70, 900.0, 300.0)
	if await _wait(0.9):
		return true
	fire.emitting = false
	t = _tw().set_parallel(true)
	t.tween_property(sw, "modulate:a", 0.0, 0.4)
	_cam_to(t, _cam_pos, 1.0, 0.6)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Estrella Guardiana (Cruzado)
## De noche baja una estrella enorme y entra en el héroe; después lo cuida dando vueltas. ~6 s
func _estrella() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var center: Vector2 = battle._player_center()
	battle._play_player("cast")
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(40, -120), 1.15, 0.7)
	var dom := _domain("luz", 0.85, 0.8)
	var circle := _circle(feet + Vector2(0, -4), "luz", 1.6)
	AudioManager.play_sfx("divine")
	if await _wait(0.6):
		return true
	# baja la estrella
	var star_pos := center + Vector2(0, -470)
	var ray := _plain(_tex("rays_luz.png"), star_pos, PX * 1.0)
	var star := _sprite(_tex("sun.png"), 4, 8.0, true, star_pos, PX * 0.7)
	star.modulate = Color(1.3, 1.25, 0.9)
	var fall := _particles(Vector2(center.x, 0), 50, 1.6)
	fall.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fall.emission_rect_extents = Vector2(400, 10)
	fall.direction = Vector2(0, 1)
	fall.spread = 15.0
	fall.initial_velocity_min = 80.0
	fall.initial_velocity_max = 200.0
	t = _tw().set_parallel(true)
	t.tween_property(star, "position", center + Vector2(0, -170), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(ray, "position", center + Vector2(0, -170), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(star, "scale", Vector2(PX * 1.6, PX * 1.6), 1.6)
	t.tween_property(ray, "scale", Vector2(PX * 3.2, PX * 3.2), 1.6)
	t.tween_property(ray, "rotation", 1.6, 2.4)
	AudioManager.play_sfx("excalibur_charge", -2.0)
	if await _wait(1.6):
		return true
	# entra en el héroe
	t = _tw().set_parallel(true)
	t.tween_property(star, "position", center, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(star, "scale", Vector2(PX * 0.3, PX * 0.3), 0.25)
	t.tween_property(ray, "scale", Vector2.ZERO, 0.25)
	if await _wait(0.25):
		return true
	star.queue_free()
	AudioManager.play_sfx("awakening")
	AudioManager.play_sfx("heal")
	_flash_screen(1.0, 0.7)
	_shockwave(center, 10.0, 1.0, 0.7)
	_shockwave(feet, 12.0, 0.3, 0.8)
	t = _tw()
	t.tween_property(battle.player_sprite, "modulate", Color(2, 1.9, 1.4), 0.15)
	t.tween_property(battle.player_sprite, "modulate", Color(1.3, 1.25, 1.0), 0.6)
	for off in [Vector2(-90, -30), Vector2(90, -50), Vector2(-40, -140), Vector2(60, 30)]:
		var b := _sprite(_tex("starburst_luz.png"), 5, 12.0, false, center + off, PX * 1.6)
		b.animation_finished.connect(b.queue_free)
	if await _wait(0.5):
		return true
	# la estrellita guardiana da vueltas
	var guard := _plain(_frame(_tex("starburst_luz.png"), 5, 2), center, PX * 0.6)
	var orbit := _tw()
	orbit.tween_method(func(a: float) -> void:
		guard.position = center + Vector2(cos(a) * 110, sin(a) * 40 - 20)
		guard.z_index = 1 if sin(a) > 0 else -1, 0.0, TAU * 1.5, 1.4)
	AudioManager.play_sfx("mana")
	if await _wait(1.3):
		return true
	fall.emitting = false
	t = _tw().set_parallel(true)
	t.tween_property(guard, "modulate:a", 0.0, 0.3)
	t.tween_property(circle, "modulate:a", 0.0, 0.4)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 0.4)
	_domain_out(dom, 0.5)
	_cam_to(t, _cam_pos, 1.0, 0.6)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Legión de la Quiebra (Nigromante)
## El piso se abre, salen tres soldados de sombra y cada uno le roba vida al enemigo. ~6.5 s
func _legion() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var feet_e: Vector2 = battle.enemy_marker.position
	var enemy_c: Vector2 = battle._enemy_center()
	var center: Vector2 = battle._player_center()
	battle._play_player("cast")
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(560, 420), 1.15, 0.6)
	var dom := _domain("sombra", 0.85, 0.7)
	_overlay(Color(0.06, 0.0, 0.1), 0.4, Color(0.5, 0.35, 0.65), 0.6)
	AudioManager.play_sfx("curse")
	var rift := _sprite(_tex("crack.png"), 3, 8.0, false, Vector2(560, feet.y + 6), PX * 1.8)
	rift.modulate = Color(0.6, 0.2, 0.9)
	var circle := _circle(Vector2(560, feet.y - 4), "sombra", 2.2)
	if await _wait(0.8):
		return true
	# se levanta la legión
	var shades: Array[AnimatedSprite2D] = []
	for i in 3:
		var pos := Vector2(470 + i * 95, feet.y - 16 * PX * 1.3 + 10)
		var sh := _sprite(_tex("shade.png"), 2, 4.0, true, pos + Vector2(0, 90), PX * 1.3)
		sh.modulate = Color(1.9, 1.3, 2.4, 0.0)
		var tt := _tw().set_parallel(true)
		tt.tween_property(sh, "position", pos, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tt.tween_property(sh, "modulate:a", 1.0, 0.3)
		var smoke := _sprite(_tex("starburst_sombra.png"), 5, 10.0, false, pos + Vector2(0, 50), PX * 1.6)
		smoke.animation_finished.connect(smoke.queue_free)
		shades.append(sh)
		AudioManager.play_sfx("poison", -4.0)
		battle.fx.shake(6.0, 0.2)
		if await _wait(0.3):
			return true
	if await _wait(0.4):
		return true
	# cada sombra ataca y le devuelve la vida al héroe
	t = _tw().set_parallel(true)
	_cam_to(t, Vector2(700, 420), 1.1, 0.4)
	for i in 3:
		var sh := shades[i]
		AudioManager.play_sfx("swing")
		var tt := _tw()
		tt.tween_property(sh, "position", feet_e + Vector2(-120, -16 * PX * 1.3 + 10), 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		if await _wait(0.18):
			return true
		var sl := _sprite(_tex("slash_line.png"), 4, 16.0, false, enemy_c + Vector2(0, -20 + i * 20), PX * 1.6)
		sl.rotation = [-0.6, 0.5, -0.1][i]
		sl.modulate = Color(1.0, 0.5, 1.4)
		sl.animation_finished.connect(sl.queue_free)
		AudioManager.play_sfx("hit")
		battle.fx.shake(12.0, 0.15)
		battle._flash_sprite(battle.enemy_sprite, Color(1.4, 0.6, 1.8))
		var sb := _sprite(_tex("starburst_sombra.png"), 5, 12.0, false, sh.position, PX * 2.0)
		sb.animation_finished.connect(sb.queue_free)
		sh.queue_free()
		# la vida vuelve
		for k in 4:
			_throw(_tex("ember.png"), enemy_c + Vector2(randf_range(-30, 30), randf_range(-30, 30)), center, 0.45, PX * 2.0)
		if await _wait(0.4):
			return true
	AudioManager.play_sfx("drain")
	AudioManager.play_sfx("heal", -3.0)
	t = _tw()
	t.tween_property(battle.player_sprite, "modulate", Color(1.6, 1.0, 1.9), 0.2)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 0.5)
	_shockwave(center, 4.0, 1.0, 0.5)
	if await _wait(0.6):
		return true
	_domain_out(dom, 0.5)
	t = _tw().set_parallel(true)
	t.tween_property(rift, "modulate:a", 0.0, 0.5)
	t.tween_property(circle, "modulate:a", 0.0, 0.5)
	_overlay(Color(0, 0, 0), 0.3, _bg_mod, 0.5)
	_cam_to(t, _cam_pos, 1.0, 0.6)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Muerte Silenciosa (Sombra silente)
## El mundo se vuelve blanco y los dos quedan como manchas de tinta bajo una luna roja.
## Un trazo negro cruza la pantalla... silencio... y recién ahí el golpe. ~6 s
func _silencio() -> bool:
	var enemy_c: Vector2 = battle._enemy_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(700, 380), 1.1, 0.5)
	t.tween_property(battle.cinema_overlay, "color", Color(0.93, 0.9, 0.86, 1.0), 0.35)
	t.tween_property(battle.player_sprite, "modulate", Color(0.06, 0.04, 0.06), 0.35)
	t.tween_property(battle.enemy_sprite, "modulate", Color(0.06, 0.04, 0.06), 0.35)
	AudioManager.play_sfx("time_stop", -6.0)
	var moon := Sprite2D.new()
	moon.texture = _tex("moon.png")
	moon.position = enemy_c + Vector2(30, -170)
	moon.scale = Vector2(PX * 2.6, PX * 2.6)
	moon.modulate = Color(0.85, 0.12, 0.12, 0.0)
	_put_behind(moon, true)
	t.tween_property(moon, "modulate:a", 1.0, 0.6)
	var feathers := _particles(Vector2(640, -20), 24, 3.0)
	feathers.texture = _tex("feather.png")
	feathers.color_ramp = null
	feathers.scale_amount_min = PX * 0.8
	feathers.scale_amount_max = PX * 1.2
	feathers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	feathers.emission_rect_extents = Vector2(700, 10)
	feathers.direction = Vector2(0, 1)
	feathers.spread = 20.0
	feathers.initial_velocity_min = 60.0
	feathers.initial_velocity_max = 120.0
	feathers.angular_velocity_min = -90.0
	feathers.angular_velocity_max = 90.0
	if await _wait(1.0):
		return true
	# el héroe ya no está
	battle.player_sprite.modulate.a = 0.0
	if await _wait(0.6):
		return true
	# un solo trazo
	var line := _sprite(_tex("slash_line.png"), 4, 10.0, false, enemy_c, PX * 3.6)
	line.rotation = -0.35
	line.modulate = Color(0.05, 0.02, 0.04)
	line.animation_finished.connect(line.queue_free)
	AudioManager.play_sfx("blade_cut", -4.0)
	battle.player_marker.position = battle.enemy_marker.position + Vector2(170, 0)
	battle.player_sprite.flip_h = true
	battle.player_sprite.modulate = Color(0.06, 0.04, 0.06, 1.0)
	if await _wait(1.0):
		return true
	# ... y recién ahora
	_flash.color = Color(0.85, 0.05, 0.05, 0.0)
	AudioManager.play_sfx("hit_crit")
	AudioManager.play_sfx("excalibur_slash", -3.0)
	var f := _tw()
	f.tween_property(_flash, "color:a", 0.85, 0.03)
	f.tween_property(_flash, "color:a", 0.0, 0.7)
	battle.fx.shake(34.0, 0.6)
	_shockwave(enemy_c, 8.0, 1.0, 0.6)
	var burst := _burst(enemy_c, 40, 700.0, 300.0, _tex("feather.png"))
	burst.angular_velocity_min = -200.0
	burst.angular_velocity_max = 200.0
	t = _tw().set_parallel(true)
	t.tween_property(battle.enemy_sprite, "modulate", Color(2.0, 0.4, 0.4), 0.15)
	if await _wait(0.9):
		return true
	feathers.emitting = false
	_flash.color = Color(1, 1, 1, 0)
	battle.player_sprite.flip_h = false
	battle.player_marker.position = _player_pos
	t = _tw().set_parallel(true)
	t.tween_property(battle.cinema_overlay, "color", Color(0, 0, 0, 0.3), 0.4)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 0.4)
	t.tween_property(battle.enemy_sprite, "modulate", Color.WHITE, 0.4)
	t.tween_property(moon, "modulate:a", 0.0, 0.4)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Cobro Final (Cazarrecompensas)
## Se clava el cartel de "se busca", la mira se cierra, una ráfaga de dagas y el cobro. ~6 s
func _cobro() -> bool:
	var enemy_c: Vector2 = battle._enemy_center()
	var feet_e: Vector2 = battle.enemy_marker.position
	var center: Vector2 = battle._player_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(760, 400), 1.15, 0.5)
	_overlay(Color(0.2, 0.12, 0.04), 0.55, Color(0.95, 0.78, 0.55), 0.4)
	if await _wait(0.4):
		return true
	# el cartel
	var poster := _plain(_tex("poster.png"), enemy_c + Vector2(-330, -150), PX * 4.0)
	poster.rotation = -0.5
	poster.modulate.a = 0.0
	t = _tw().set_parallel(true)
	t.tween_property(poster, "scale", Vector2(PX * 1.8, PX * 1.8), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(poster, "rotation", -0.12, 0.2)
	t.tween_property(poster, "modulate:a", 1.0, 0.1)
	if await _wait(0.2):
		return true
	AudioManager.play_sfx("anvil_slam", -8.0)
	battle.fx.shake(10.0, 0.2)
	if await _wait(0.5):
		return true
	# la mira
	var r := _plain(_tex("reticle.png"), enemy_c, PX * 3.0)
	r.modulate.a = 0.0
	t = _tw().set_parallel(true)
	t.tween_property(r, "modulate:a", 1.0, 0.2)
	t.tween_property(r, "scale", Vector2(PX * 1.2, PX * 1.2), 0.6).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(r, "rotation", PI / 2, 0.6)
	for i in 3:
		AudioManager.play_sfx("ui_move")
		if await _wait(0.2):
			return true
	AudioManager.play_sfx("coin")
	# ráfaga de dagas
	battle._play_player("attack")
	t = _tw().set_parallel(true)
	_cam_to(t, Vector2(620, 420), 1.0, 0.3)
	var dag := _tex("dagger.png")
	for i in 6:
		var hit := enemy_c + Vector2(randf_range(-40, 20), randf_range(-60, 40))
		_throw(dag, center + Vector2(30, -10), hit, 0.14, PX * 1.4)
		AudioManager.play_sfx("swing", -6.0, 0.2)
		if await _wait(0.07):
			return true
		AudioManager.play_sfx("hit", -4.0, 0.1)
		battle._flash_sprite(battle.enemy_sprite, Color(2, 2, 2))
		battle.fx.shake(6.0, 0.08)
		battle.fx.play("hit", hit)
		if await _wait(0.05):
			return true
	if await _wait(0.3):
		return true
	# el cobro
	AudioManager.play_sfx("swing")
	await _dash(feet_e + Vector2(-140, 0), 5)
	if _skipped:
		return true
	var th := _sprite(_tex("thrust.png"), 3, 12.0, false, enemy_c, PX * 2.4)
	th.modulate = Color(1.3, 1.1, 0.6)
	th.animation_finished.connect(th.queue_free)
	AudioManager.play_sfx("hit_crit")
	AudioManager.play_sfx("buy")
	_impact(enemy_c, 32.0, 0.9)
	var sb := _sprite(_tex("starburst_luz.png"), 5, 12.0, false, enemy_c, PX * 3.0)
	sb.animation_finished.connect(sb.queue_free)
	_burst(enemy_c, 40, 800.0, 1300.0, _frame(_tex("coin.png"), 4, 0))
	t = _tw().set_parallel(true)
	t.tween_property(poster, "rotation", 0.8, 0.5)
	t.tween_property(poster, "position:y", poster.position.y + 300, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(poster, "modulate:a", 0.0, 0.5)
	t.tween_property(r, "modulate:a", 0.0, 0.3)
	t.tween_property(r, "scale", Vector2(PX * 2.4, PX * 2.4), 0.3)
	for i in 4:
		AudioManager.play_sfx("coin", -4.0, 0.3)
		if await _wait(0.12):
			return true
	if await _wait(0.3):
		return true
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_marker, "position", _player_pos, 0.3)
	_overlay(Color(0, 0, 0), 0.3, _bg_mod, 0.4)
	_cam_to(t, _cam_pos, 1.0, 0.5)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ----------------------------------------------------------------- Reflejo Infinito (Maestro de espejos)
## Un calidoscopio: dos anillos de espejos giran en sentidos contrarios, el héroe se multiplica
## y todo estalla en un destello de colores que le deja un escudo de cristal. ~6 s
func _infinito() -> bool:
	var center: Vector2 = battle._player_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(60, -20), 1.25, 0.5)
	var dom := _domain("acero", 0.85, 0.6)
	_overlay(Color(0.06, 0.02, 0.1), 0.4, Color(0.6, 0.5, 0.7), 0.5)
	battle._play_player("cast")
	AudioManager.play_sfx("time_stop", -4.0)
	var spr: AnimatedSprite2D = battle.player_sprite
	var frame_tex := spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	var inner: Array[Sprite2D] = []
	var outer: Array[Sprite2D] = []
	var clones: Array[Sprite2D] = []
	for i in 8:
		inner.append(_plain(_tex("shard.png"), center, PX * 1.1))
	for i in 12:
		outer.append(_plain(_tex("shard.png"), center, PX * 1.7))
	for i in 6:
		var c := _plain(frame_tex, center, spr.global_scale.x)
		c.offset = spr.offset
		clones.append(c)
	var state := {"a": 0.0, "r": 0.0, "hue": 0.0}
	var layout := func() -> void:
		var a: float = state["a"]
		var r: float = state["r"]
		var hue: float = state["hue"]
		for i in inner.size():
			var ang := a + TAU * i / inner.size()
			inner[i].position = center + Vector2(cos(ang), sin(ang) * 0.6) * r * 0.6
			inner[i].rotation = ang + PI / 2
			inner[i].modulate = Color.from_hsv(fmod(hue + i * 0.12, 1.0), 0.35, 1.2)
		for i in outer.size():
			var ang := -a * 0.7 + TAU * i / outer.size()
			outer[i].position = center + Vector2(cos(ang), sin(ang) * 0.6) * r
			outer[i].rotation = ang - PI / 2
			outer[i].modulate = Color.from_hsv(fmod(hue + 0.5 + i * 0.08, 1.0), 0.35, 1.2)
		for i in clones.size():
			var ang := a * 0.5 + TAU * i / clones.size() + 0.3
			clones[i].position = center + Vector2(cos(ang), sin(ang) * 0.45) * r * 0.8 + Vector2(0, 56)
			clones[i].modulate = Color(Color.from_hsv(fmod(hue + i * 0.16, 1.0), 0.4, 1.3), 0.55)
	var spin := _tw()
	spin.tween_method(func(v: float) -> void:
		state["a"] = v
		state["hue"] = v * 0.15
		state["r"] = minf(300.0, v * 260.0) + sin(v * 3.0) * 30.0
		layout.call(), 0.0, 9.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	AudioManager.play_sfx("shield")
	for i in 6:
		AudioManager.play_sfx("dodge", -6.0, 0.25)
		if i == 3:
			AudioManager.play_sfx("divine", -6.0)
		if await _wait(0.5):
			return true
	if await _wait(0.25):
		return true
	# estallan
	spin.kill()
	AudioManager.play_sfx("explosion_big", -4.0)
	AudioManager.play_sfx("awakening")
	var f := _tw()
	f.tween_property(_flash, "color:a", 1.0, 0.03)
	f.tween_interval(0.1)
	f.tween_property(_flash, "color:a", 0.0, 0.6)
	battle.fx.shake(22.0, 0.5)
	t = _tw().set_parallel(true)
	for s in inner + outer:
		var out_dir: Vector2 = (s.position - center).normalized()
		t.tween_property(s, "position", s.position + out_dir * 700.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(s, "rotation", s.rotation + 6.0, 0.6)
		t.tween_property(s, "modulate:a", 0.0, 0.6)
	for c in clones:
		t.tween_property(c, "position", center + Vector2(0, 56), 0.2)
		t.tween_property(c, "modulate:a", 0.0, 0.25)
	_shockwave(center, 10.0, 1.0, 0.7)
	var sb := _sprite(_tex("starburst_luz.png"), 5, 12.0, false, center, PX * 3.0)
	sb.modulate = Color(1.2, 0.9, 1.4)
	sb.animation_finished.connect(sb.queue_free)
	# el escudo de cristal
	var barrier := _plain(_tex("ring.png"), center, PX * 3.0)
	barrier.modulate = Color(0.85, 0.75, 1.3, 0.0)
	var bt := _tw()
	bt.tween_property(barrier, "modulate:a", 0.8, 0.3)
	for i in 2:
		bt.tween_property(barrier, "scale", Vector2(PX * 3.3, PX * 3.3), 0.25)
		bt.tween_property(barrier, "scale", Vector2(PX * 3.0, PX * 3.0), 0.25)
	bt.tween_property(barrier, "modulate:a", 0.0, 0.4)
	if await _wait(1.3):
		return true
	_domain_out(dom, 0.5)
	t = _tw().set_parallel(true)
	_overlay(Color(0, 0, 0), 0.3, _bg_mod, 0.5)
	_cam_to(t, _cam_pos, 1.0, 0.6)
	battle._play_player("idle")
	if await _wait(0.5):
		return true
	return false

# ================================================================= ULTIS DE LOS JEFES
## Golpe final sobre el héroe (común a todas las de los jefes).
func _hit_hero(shake := 26.0, flash := 0.7, color := Color(1, 1, 1)) -> void:
	_flash.color = Color(color, 0.0)
	_flash_screen(flash, 0.45)
	battle.fx.shake(shake, 0.5)
	battle._flash_sprite(battle.player_sprite, Color(2.0, 0.6, 0.6))
	battle._play_player("hurt")
	_shockwave(battle._player_center(), 5.0, 1.0, 0.5)

func _end_boss(time := 0.5) -> bool:
	var t := _tw().set_parallel(true)
	_overlay(Color(0, 0, 0), 0.3, _bg_mod, time)
	_cam_to(t, _cam_pos, 1.0, time)
	if await _wait(time):
		return true
	_flash.color = Color(1, 1, 1, 0)
	battle._play_player("idle")
	return false

# ----------------------------------------------------------------- Rey Gelatino: Diluvio real de gelatina
func _diluvio() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var tex := _tex("slime_drop.png")
	var t := _tw().set_parallel(true)
	_cam_to(t, feet + Vector2(80, -140), 1.15, 0.5)
	_overlay(Color(0.02, 0.12, 0.04), 0.5, Color(0.6, 0.85, 0.6), 0.5)
	AudioManager.play_sfx("moco_blip")
	if await _wait(0.4):
		return true
	for i in 9:
		var target := feet + Vector2(randf_range(-160, 220), randf_range(-20, 10))
		_drop(tex, target, PX * 1.4, 0.35)
		if await _wait(0.14):
			return true
	if await _wait(0.35):
		return true
	# la gota real
	AudioManager.play_sfx("ulti_charge", -4.0)
	var big := _plain(_frame(tex, 3, 0), feet + Vector2(0, -700), PX * 4.5)
	t = _tw()
	t.tween_property(big, "position", feet + Vector2(0, -90), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.5):
		return true
	big.texture = _frame(tex, 3, 1)
	AudioManager.play_sfx("explosion_big", -4.0)
	AudioManager.play_sfx("poison")
	_hit_hero(28.0, 0.6, Color(0.6, 1.0, 0.6))
	_shockwave(feet, 10.0, 0.3, 0.7)
	var sp := _burst(feet + Vector2(0, -40), 40, 700.0, 1400.0)
	sp.color_ramp = null
	sp.color = Color(0.5, 1.0, 0.5)
	t = _tw()
	t.tween_interval(0.2)
	t.tween_property(big, "modulate:a", 0.0, 0.4)
	if await _wait(0.8):
		return true
	return await _end_boss()

func _drop(tex: Texture2D, target: Vector2, k: float, time: float) -> void:
	var d := _plain(_frame(tex, 3, 0), target + Vector2(0, -620), k)
	var t := _tw()
	t.tween_property(d, "position", target, time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		d.texture = _frame(tex, 3, 2)
		AudioManager.play_sfx("hit", -8.0, 0.2)
		battle.fx.shake(5.0, 0.08))
	t.tween_property(d, "modulate:a", 0.0, 0.3)
	t.tween_callback(d.queue_free)

# ----------------------------------------------------------------- Bruja Cenagosa: Ciénaga devoradora
func _cienaga() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var center: Vector2 = battle._player_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, feet + Vector2(60, -120), 1.2, 0.5)
	_overlay(Color(0.04, 0.1, 0.02), 0.65, Color(0.45, 0.6, 0.35), 0.5)
	var circle := _circle(feet + Vector2(0, -4), "neutro", 2.0)
	AudioManager.play_sfx("curse")
	var bubbles := _particles(feet + Vector2(0, -6), 50, 1.0)
	bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bubbles.emission_rect_extents = Vector2(170, 6)
	bubbles.direction = Vector2(0, -1)
	bubbles.spread = 10.0
	bubbles.initial_velocity_min = 60.0
	bubbles.initial_velocity_max = 160.0
	var g := Gradient.new()
	g.set_color(0, Color(0.7, 1.0, 0.4))
	g.set_color(1, Color(0.2, 0.5, 0.1, 0))
	bubbles.color_ramp = g
	if await _wait(0.7):
		return true
	var tent: Array[AnimatedSprite2D] = []
	for i in 6:
		var off := Vector2(-170 + i * 68, randf_range(-4, 8))
		var s := _sprite(_tex("tendril.png"), 4, 10.0, false, feet + off + Vector2(0, -28 * PX * 1.4), PX * 1.4)
		s.modulate = Color(0.55, 1.4, 0.5)
		s.flip_h = i % 2 == 0
		tent.append(s)
		AudioManager.play_sfx("poison", -4.0, 0.2)
		battle.fx.shake(5.0, 0.1)
		if await _wait(0.12):
			return true
	if await _wait(0.4):
		return true
	# se cierra sobre el héroe
	t = _tw().set_parallel(true)
	for s in tent:
		t.tween_property(s, "position:x", feet.x + (s.position.x - feet.x) * 0.25, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.25):
		return true
	AudioManager.play_sfx("hit_crit")
	_hit_hero(24.0, 0.6, Color(0.6, 1.0, 0.4))
	for i in 3:
		var c := _sprite(_tex("starburst_sombra.png"), 5, 10.0, false, center + Vector2(randf_range(-60, 60), randf_range(-60, 30)), PX * 2.0)
		c.modulate = Color(0.6, 1.4, 0.5)
		c.animation_finished.connect(c.queue_free)
	if await _wait(0.8):
		return true
	bubbles.emitting = false
	t = _tw().set_parallel(true)
	for s in tent:
		t.tween_property(s, "scale:y", 0.0, 0.3)
	t.tween_property(circle, "modulate:a", 0.0, 0.4)
	return await _end_boss()

# ----------------------------------------------------------------- Capataz Brunn: Derrumbe
func _derrumbe() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var rock := _tex("rock.png")
	var t := _tw().set_parallel(true)
	_cam_to(t, feet + Vector2(100, -150), 1.15, 0.5)
	_overlay(Color(0.08, 0.05, 0.02), 0.5, Color(0.7, 0.6, 0.5), 0.5)
	battle.fx.shake(6.0, 1.2)
	AudioManager.play_sfx("meteor_fall", -6.0)
	var dust := _particles(Vector2(feet.x + 100, -10), 60, 1.2)
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(400, 6)
	dust.direction = Vector2(0, 1)
	dust.initial_velocity_min = 100.0
	dust.initial_velocity_max = 260.0
	dust.color_ramp = null
	dust.color = Color(0.75, 0.65, 0.5, 0.8)
	if await _wait(0.6):
		return true
	for i in 10:
		var target := feet + Vector2(randf_range(-170, 240), randf_range(-10, 10))
		var r := _plain(rock, target + Vector2(randf_range(-40, 40), -640), PX * randf_range(1.2, 2.2))
		var tt := _tw().set_parallel(true)
		tt.tween_property(r, "position", target + Vector2(0, -20), 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tt.tween_property(r, "rotation", randf_range(-3, 3), 0.32)
		tt.chain().tween_callback(func() -> void:
			AudioManager.play_sfx("hit", -6.0, 0.2)
			battle.fx.shake(8.0, 0.1)
			var d := _sprite(_tex("dust.png"), 4, 12.0, false, target + Vector2(0, -20), PX * 0.9)
			d.animation_finished.connect(d.queue_free))
		if await _wait(0.12):
			return true
	if await _wait(0.3):
		return true
	# el bloque grande
	var big := _plain(rock, feet + Vector2(0, -760), PX * 5.0)
	t = _tw().set_parallel(true)
	t.tween_property(big, "position", feet + Vector2(0, -60), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(big, "rotation", 1.2, 0.45)
	if await _wait(0.45):
		return true
	AudioManager.play_sfx("anvil_slam")
	AudioManager.play_sfx("explosion_big", -4.0)
	_hit_hero(34.0, 0.5, Color(0.9, 0.8, 0.6))
	_sprite(_tex("crack.png"), 3, 12.0, false, feet + Vector2(0, 8), PX * 2.4)
	var d2 := _sprite(_tex("dust.png"), 4, 9.0, false, feet + Vector2(0, -40), PX * 3.0)
	d2.animation_finished.connect(d2.queue_free)
	_burst(feet + Vector2(0, -30), 40, 800.0, 1500.0)
	if await _wait(0.9):
		return true
	dust.emitting = false
	return await _end_boss()

# ----------------------------------------------------------------- La Archivista: Biblioteca en llamas
func _biblioteca() -> bool:
	var center: Vector2 = battle._player_center()
	var feet: Vector2 = battle.player_marker.position
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(560, 380), 1.1, 0.5)
	_overlay(Color(0.15, 0.04, 0.0), 0.6, Color(0.75, 0.45, 0.3), 0.5)
	AudioManager.play_sfx("fire_cast")
	var books: Array[AnimatedSprite2D] = []
	var hub := center + Vector2(60, -190)
	for i in 8:
		var b := _sprite(_tex("book.png"), 2, 8.0, true, hub, PX * 1.5)
		books.append(b)
	var orbit := _tw()
	orbit.tween_method(func(a: float) -> void:
		for i in books.size():
			if is_instance_valid(books[i]) and books[i].get_meta("free", true):
				var ang := a + TAU * i / books.size()
				books[i].position = hub + Vector2(cos(ang) * 230, sin(ang) * 80), 0.0, TAU * 1.5, 2.6)
	for i in 3:
		AudioManager.play_sfx("swing", -8.0, 0.2)
		if await _wait(0.35):
			return true
	# se tiran encima, uno por uno
	for i in books.size():
		var b := books[i]
		b.set_meta("free", false)
		var target := center + Vector2(randf_range(-50, 50), randf_range(-60, 30))
		var tt := _tw()
		tt.tween_property(b, "position", target, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tt.tween_callback(func() -> void:
			var f := _sprite(_tex("starburst_fuego.png"), 5, 14.0, false, target, PX * 1.6)
			f.animation_finished.connect(f.queue_free)
			AudioManager.play_sfx("fire_hit", -4.0, 0.2)
			battle.fx.shake(8.0, 0.1)
			battle._flash_sprite(battle.player_sprite, Color(2, 0.9, 0.5))
			b.queue_free())
		if await _wait(0.12):
			return true
	if await _wait(0.3):
		return true
	# todo arde
	orbit.kill()
	var col := Sprite2D.new()
	col.texture = _tex("pillar_fuego.png")
	col.position = Vector2(feet.x, feet.y - 128 * PX * 0.75)
	col.scale = Vector2(0, PX * 1.5)
	_world.add_child(col)
	t = _tw()
	t.tween_property(col, "scale:x", PX * 2.4, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.5)
	t.tween_property(col, "scale:x", 0.0, 0.3)
	AudioManager.play_sfx("explosion_big")
	_hit_hero(30.0, 0.6, Color(1.0, 0.7, 0.4))
	var boom := _sprite(_tex("explosion.png"), 6, 9.0, false, center, PX * 2.4)
	boom.animation_finished.connect(boom.queue_free)
	if await _wait(1.0):
		return true
	return await _end_boss()

# ----------------------------------------------------------------- Capitana Selene: Cacería en la niebla
func _caceria() -> bool:
	var center: Vector2 = battle._player_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(120, -40), 1.2, 0.5)
	t.tween_property(battle.cinema_overlay, "color", Color(0.72, 0.75, 0.8, 0.82), 0.6)
	t.tween_property(battle.enemy_sprite, "modulate:a", 0.0, 0.5)
	AudioManager.play_sfx("map_enter")
	var fog := _particles(Vector2(640, 520), 40, 2.5)
	fog.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	fog.emission_rect_extents = Vector2(700, 120)
	fog.direction = Vector2(-1, 0)
	fog.initial_velocity_min = 30.0
	fog.initial_velocity_max = 70.0
	fog.scale_amount_min = PX * 6
	fog.scale_amount_max = PX * 10
	fog.color_ramp = null
	fog.color = Color(0.9, 0.92, 0.95, 0.35)
	if await _wait(0.7):
		return true
	# ojos rojos en la niebla
	for spot in [Vector2(-260, -60), Vector2(300, -20), Vector2(60, -260)]:
		for k in [-12, 12]:
			var e := _plain(_tex("ember.png"), center + spot + Vector2(k, 0), PX * 1.2)
			e.modulate = Color(2.0, 0.2, 0.2)
			var tt := _tw()
			tt.tween_interval(0.4)
			tt.tween_property(e, "modulate:a", 0.0, 0.15)
			tt.tween_callback(e.queue_free)
		AudioManager.play_sfx("ui_move", -6.0)
		if await _wait(0.3):
			return true
	# tres cortes desde la niebla
	for i in 3:
		var sl := _sprite(_tex("slash_line.png"), 4, 16.0, false, center + Vector2(0, -10 + i * 10), PX * 2.0)
		sl.rotation = [-0.5, 0.6, -0.05][i]
		sl.modulate = Color(1.4, 0.7, 0.7)
		sl.animation_finished.connect(sl.queue_free)
		AudioManager.play_sfx("blade_cut")
		AudioManager.play_sfx("hit", -4.0)
		battle._flash_sprite(battle.player_sprite, Color(2, 0.6, 0.6))
		battle.fx.shake(12.0, 0.12)
		if await _wait(0.25):
			return true
	AudioManager.play_sfx("hit_crit")
	_hit_hero(26.0, 0.6, Color(1.0, 0.4, 0.4))
	if await _wait(0.7):
		return true
	fog.emitting = false
	t = _tw()
	t.tween_property(battle.enemy_sprite, "modulate:a", 1.0, 0.4)
	return await _end_boss()

# ----------------------------------------------------------------- Coloso Ferrastral: Estallido de Ferrastral
func _estallido() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var feet_e: Vector2 = battle.enemy_marker.position
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(620, 400), 1.05, 0.5)
	_overlay(Color(0.08, 0.02, 0.14), 0.6, Color(0.6, 0.45, 0.75), 0.5)
	AudioManager.play_sfx("ulti_charge")
	battle.fx.shake(4.0, 1.4)
	var crystals: Array[Sprite2D] = []
	for i in 9:
		var x := lerpf(feet_e.x - 120, feet.x - 40, i / 8.0)
		var c := Sprite2D.new()
		c.texture = _tex("crystal.png")
		c.offset = Vector2(0, -16)
		c.position = Vector2(x, feet.y + randf_range(-6, 10))
		c.scale = Vector2(PX * 1.4, 0)
		c.rotation = randf_range(-0.3, 0.3)
		_world.add_child(c)
		var tt := _tw()
		tt.tween_property(c, "scale:y", PX * randf_range(1.4, 2.4), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		crystals.append(c)
		AudioManager.play_sfx("shield", -8.0, 0.2)
		if await _wait(0.12):
			return true
	# los que rodean al héroe
	for k in 5:
		var c := Sprite2D.new()
		c.texture = _tex("crystal.png")
		c.offset = Vector2(0, -16)
		c.position = feet + Vector2(-140 + k * 70, 0)
		c.scale = Vector2(PX * 1.6, 0)
		c.rotation = (k - 2) * -0.25
		_world.add_child(c)
		var tt := _tw()
		tt.tween_property(c, "scale:y", PX * 2.6, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		crystals.append(c)
	if await _wait(0.6):
		return true
	# estallan en cadena
	for c in crystals:
		var b := _sprite(_tex("starburst_sombra.png"), 5, 14.0, false, c.position + Vector2(0, -50), PX * 2.0)
		b.modulate = Color(1.4, 1.1, 1.8)
		b.animation_finished.connect(b.queue_free)
		c.queue_free()
		AudioManager.play_sfx("fire_hit", -6.0, 0.2)
		battle.fx.shake(10.0, 0.08)
		if await _wait(0.05):
			return true
	AudioManager.play_sfx("explosion_big")
	_hit_hero(34.0, 0.8, Color(0.85, 0.7, 1.0))
	_burst(feet + Vector2(0, -40), 40, 800.0, 900.0, _tex("shard.png"))
	if await _wait(0.9):
		return true
	return await _end_boss()

# ----------------------------------------------------------------- La Centinela: Última lección
func _leccion() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var feet_e: Vector2 = battle.enemy_marker.position
	var center: Vector2 = battle._player_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, Vector2(700, 380), 1.1, 0.5)
	_overlay(Color(0.08, 0.1, 0.16), 0.5, Color(0.75, 0.82, 0.95), 0.5)
	# clava el escudo en la nieve
	var sh := _plain(_tex("tower_shield.png"), feet_e + Vector2(-110, -700), PX * 1.6)
	sh.modulate = Color(1.2, 1.0, 0.75)
	t = _tw()
	t.tween_property(sh, "position", feet_e + Vector2(-110, -90), 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(0.3):
		return true
	AudioManager.play_sfx("anvil_slam")
	battle.fx.shake(22.0, 0.4)
	_flash_screen(0.5, 0.3)
	var d := _sprite(_tex("dust.png"), 4, 10.0, false, feet_e + Vector2(-110, -30), PX * 2.4)
	d.modulate = Color(2.2, 2.3, 2.5)
	d.animation_finished.connect(d.queue_free)
	_shockwave(feet_e + Vector2(-110, 0), 9.0, 0.28, 0.7)
	if await _wait(0.5):
		return true
	# la montaña responde: avalancha
	AudioManager.play_sfx("meteor_fall")
	t = _tw().set_parallel(true)
	_cam_to(t, center + Vector2(80, -60), 1.15, 0.6)
	var snow := _particles(Vector2(1300, 380), 160, 1.4)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(20, 320)
	snow.direction = Vector2(-1, 0.15)
	snow.spread = 12.0
	snow.initial_velocity_min = 700.0
	snow.initial_velocity_max = 1100.0
	snow.scale_amount_min = PX * 1.0
	snow.scale_amount_max = PX * 2.5
	snow.color_ramp = null
	snow.color = Color(0.95, 0.97, 1.0)
	t.tween_property(battle.cinema_overlay, "color", Color(0.85, 0.9, 0.97, 0.45), 0.8)
	if await _wait(0.5):
		return true
	for i in 4:
		var target := center + Vector2(randf_range(-80, 80), randf_range(-60, 40))
		var m := _sprite(_tex("meteor_hielo.png"), 4, 12.0, true, target + Vector2(-320, -420), PX * 1.0)
		m.offset = Vector2(-8, -8)
		var tt := _tw()
		tt.tween_property(m, "position", target, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tt.tween_callback(func() -> void:
			m.queue_free()
			AudioManager.play_sfx("hit", -4.0, 0.2)
			battle.fx.shake(10.0, 0.1)
			battle._flash_sprite(battle.player_sprite, Color(1.4, 1.6, 2.2)))
		if await _wait(0.2):
			return true
	if await _wait(0.2):
		return true
	AudioManager.play_sfx("explosion_big", -3.0)
	_hit_hero(30.0, 0.9, Color(0.9, 0.95, 1.0))
	if await _wait(0.6):
		return true
	snow.emitting = false
	t = _tw()
	t.tween_property(sh, "modulate:a", 0.0, 0.4)
	if await _wait(0.4):
		return true
	return await _end_boss()

# ----------------------------------------------------------------- Duque Varek: Cáliz Roto
## La ulti del jefe final: el cielo se vuelve sangre, aparece el Cáliz roto gigante detrás del
## Duque, se parte, columnas rojas atrapan al héroe y un tajo enorme baja sobre él. ~6.5 s
func _caliz() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var center: Vector2 = battle._player_center()
	var enemy_c: Vector2 = battle._enemy_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, enemy_c + Vector2(-40, -120), 1.15, 0.6)
	var dom := _domain("fuego", 1.0, 0.8)
	dom.self_modulate = Color(0.75, 0.25, 0.3)
	_overlay(Color(0.1, 0.0, 0.0), 0.35, Color(0.5, 0.2, 0.2), 0.6)
	AudioManager.play_sfx("curse")
	AudioManager.play_sfx("excalibur_charge", -4.0)
	var ch := Sprite2D.new()
	ch.texture = _tex("chalice.png")
	ch.position = enemy_c + Vector2(0, -170)
	ch.scale = Vector2(PX * 1.2, PX * 1.2)
	ch.modulate = Color(1, 1, 1, 0)
	_put_behind(ch, true)
	t = _tw().set_parallel(true)
	t.tween_property(ch, "modulate", Color(1.3, 1.0, 1.0, 1), 0.6)
	t.tween_property(ch, "scale", Vector2(PX * 3.2, PX * 3.2), 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var ray := _plain(_tex("rays_fuego.png"), ch.position, PX * 2.0)
	ray.modulate = Color(1.2, 0.3, 0.3, 0.0)
	_world.move_child(ray, 0)
	t.tween_property(ray, "modulate:a", 0.8, 0.6)
	t.tween_property(ray, "rotation", 1.2, 3.0)
	battle.fx.shake(5.0, 1.4)
	if await _wait(1.4):
		return true
	# el Cáliz se parte
	AudioManager.play_sfx("hit_crit")
	AudioManager.play_sfx("time_stop", -4.0)
	_flash.color = Color(1.0, 0.1, 0.1, 0.0)
	_flash_screen(0.6, 0.4)
	battle.fx.shake(18.0, 0.4)
	var shards := _burst(ch.position, 40, 900.0, 600.0, _tex("shard.png"))
	shards.color = Color(1.3, 0.9, 0.5)
	t = _tw().set_parallel(true)
	t.tween_property(ch, "modulate", Color(2.0, 0.4, 0.4, 0.0), 0.5)
	t.tween_property(ray, "modulate:a", 0.0, 0.5)
	if await _wait(0.5):
		return true
	# columnas de sangre atrapan al héroe
	t = _tw().set_parallel(true)
	_cam_to(t, center + Vector2(60, -90), 1.2, 0.5)
	AudioManager.play_sfx("drain")
	var cols: Array[Sprite2D] = []
	for i in 3:
		var p := Sprite2D.new()
		p.texture = _tex("pillar_fuego.png")
		p.position = Vector2(feet.x - 130 + i * 130, feet.y - 128 * PX * 0.75)
		p.scale = Vector2(0, PX * 1.5)
		p.modulate = Color(1.4, 0.3, 0.35)
		_world.add_child(p)
		var tt := _tw()
		tt.tween_property(p, "scale:x", PX * 1.3, 0.2).set_delay(0.12 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		cols.append(p)
	for i in 3:
		AudioManager.play_sfx("fire_hit", -6.0, 0.2)
		battle.fx.shake(8.0, 0.1)
		if await _wait(0.15):
			return true
	if await _wait(0.4):
		return true
	# el tajo
	var sl := _sprite(_tex("slash_line.png"), 4, 12.0, false, center, PX * 3.6)
	sl.rotation = 1.15
	sl.modulate = Color(1.6, 0.25, 0.3)
	sl.animation_finished.connect(sl.queue_free)
	AudioManager.play_sfx("excalibur_slash")
	AudioManager.play_sfx("explosion_big", -4.0)
	var f := _tw()
	f.tween_property(_flash, "color:a", 0.9, 0.03)
	f.tween_interval(0.1)
	f.tween_property(_flash, "color:a", 0.0, 0.6)
	battle.fx.shake(40.0, 0.7)
	battle._flash_sprite(battle.player_sprite, Color(2.0, 0.4, 0.4))
	battle._play_player("hurt")
	_shockwave(center, 9.0, 1.0, 0.6)
	if await _wait(0.9):
		return true
	t = _tw().set_parallel(true)
	for p in cols:
		t.tween_property(p, "scale:x", 0.0, 0.3)
	_domain_out(dom, 0.5)
	return await _end_boss(0.6)

# ================================================================= HISTORIA
func _run_climax() -> void:
	if _climax.is_valid():
		var c := _climax
		_climax = Callable()
		c.call()

# ----------------------------------------------------------------- Varek: el golpe que derriba al Marginado
## El Duque se carga de rojo, el tiempo se frena, desaparece, aparece frente al héroe y lo
## corta con un solo tajo. Recién después de un silencio llega el golpe. ~6 s
func _golpe_unico() -> bool:
	var center: Vector2 = battle._player_center()
	var enemy_c: Vector2 = battle._enemy_center()
	var t := _tw().set_parallel(true)
	_cam_to(t, enemy_c + Vector2(-20, -40), 1.35, 0.6)
	var dom := _domain("fuego", 0.9, 0.7)
	dom.self_modulate = Color(0.6, 0.15, 0.2)
	_overlay(Color(0.1, 0.0, 0.0), 0.4, Color(0.45, 0.2, 0.2), 0.6)
	AudioManager.play_sfx("ulti_charge")
	var g := _gather(enemy_c, 200.0)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 0.6, 0.6))
	gr.set_color(1, Color(0.6, 0.0, 0.05, 0))
	g.color_ramp = gr
	t = _tw()
	t.tween_property(battle.enemy_sprite, "modulate", Color(1.8, 0.6, 0.6), 1.0)
	battle.fx.shake(4.0, 1.0)
	if await _wait(1.1):
		return true
	# el tiempo se frena
	g.emitting = false
	AudioManager.play_sfx("time_stop")
	_overlay(Color(0.05, 0.05, 0.06), 0.6, Color(0.35, 0.35, 0.38), 0.25)
	_shockwave(enemy_c, 14.0, 1.0, 0.8)
	t = _tw().set_parallel(true)
	_cam_to(t, center + Vector2(60, -30), 1.4, 0.5)
	if await _wait(0.6):
		return true
	# desaparece... y está enfrente
	AudioManager.play_sfx("dodge")
	battle.enemy_sprite.visible = false
	if await _wait(0.45):
		return true
	battle.enemy_marker.position = battle.player_marker.position + Vector2(170, 0)
	battle.enemy_sprite.visible = true
	battle.enemy_sprite.modulate = Color(0.25, 0.05, 0.08)
	battle.fx.shake(8.0, 0.15)
	AudioManager.play_sfx("swing")
	if await _wait(0.35):
		return true
	# el tajo
	var sl := _sprite(_tex("slash_line.png"), 4, 10.0, false, center, PX * 3.8)
	sl.rotation = -0.9
	sl.modulate = Color(1.6, 0.2, 0.25)
	sl.animation_finished.connect(sl.queue_free)
	AudioManager.play_sfx("blade_cut")
	if await _wait(0.7):
		return true
	# ... y llega
	AudioManager.play_sfx("hit_crit")
	AudioManager.play_sfx("excalibur_slash")
	_flash.color = Color(0.95, 0.1, 0.1, 0.0)
	var f := _tw()
	f.tween_property(_flash, "color:a", 0.9, 0.03)
	f.tween_interval(0.12)
	f.tween_property(_flash, "color:a", 0.0, 0.7)
	battle.fx.shake(44.0, 0.8)
	battle._play_player("hurt")
	battle._flash_sprite(battle.player_sprite, Color(2.0, 0.4, 0.4))
	_shockwave(center, 10.0, 1.0, 0.6)
	_sprite(_tex("crack.png"), 3, 12.0, false, battle.player_marker.position + Vector2(0, 8), PX * 2.4)
	var sh := _burst(center, 30, 700.0, 900.0, _tex("shard.png"))
	sh.color = Color(1.0, 0.5, 0.5)
	if await _wait(1.0):
		return true
	# vuelve a su lugar
	t = _tw().set_parallel(true)
	t.tween_property(battle.enemy_marker, "position", _enemy_pos, 0.35)
	t.tween_property(battle.enemy_sprite, "modulate", Color.WHITE, 0.35)
	_domain_out(dom, 0.5)
	_cam_to(t, _cam_pos, 1.0, 0.6)
	if await _wait(0.6):
		return true
	return false

# ----------------------------------------------------------------- El despertar del Héroe
## Moco se vuelve una estrella, sube al cielo y vuelve como columna de luz sobre el héroe caído,
## que se levanta con armadura blanca. ~7 s
func _despertar() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var center: Vector2 = battle._player_center()
	var moco: AnimatedSprite2D = battle.moco_sprite
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(20, -120), 1.25, 0.6)
	var dom := _domain("luz", 0.9, 0.8)
	AudioManager.play_sfx("awakening")
	# Moco brilla y sube
	t = _tw().set_parallel(true)
	t.tween_property(moco, "modulate", Color(2.5, 2.4, 1.6, 1), 0.8)
	t.tween_property(moco, "scale", Vector2(3, 3), 0.8)
	var g := _gather(moco.position, 150.0)
	if await _wait(0.9):
		return true
	g.emitting = false
	var star := _sprite(_tex("starburst_luz.png"), 5, 10.0, false, moco.position, PX * 2.0)
	star.animation_finished.connect(star.queue_free)
	moco.visible = false
	var orb := _plain(_frame(_tex("starburst_luz.png"), 5, 2), center + Vector2(-40, -130), PX * 1.4)
	AudioManager.play_sfx("magic_cast")
	t = _tw().set_parallel(true)
	t.tween_property(orb, "position", Vector2(center.x, -80), 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_cam_to(t, center + Vector2(20, -200), 1.15, 0.6)
	if await _wait(0.8):
		return true
	orb.queue_free()
	# vuelve como columna de luz
	AudioManager.play_sfx("divine")
	var circle := _circle(feet + Vector2(0, -4), "luz", 2.0)
	var pillar := Sprite2D.new()
	pillar.texture = _tex("pillar_luz.png")
	pillar.position = Vector2(feet.x, feet.y - 128 * PX * 0.75)
	pillar.scale = Vector2(0, PX * 1.5)
	_world.add_child(pillar)
	t = _tw()
	t.tween_property(pillar, "scale:x", PX * 2.6, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_flash_screen(0.7, 0.4)
	battle.fx.shake(14.0, 0.5)
	var motes := _particles(feet + Vector2(0, -10), 70, 1.3)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(130, 10)
	motes.direction = Vector2(0, -1)
	motes.spread = 6.0
	motes.initial_velocity_min = 140.0
	motes.initial_velocity_max = 300.0
	t = _tw().set_parallel(true)
	_cam_to(t, center + Vector2(0, -60), 1.35, 1.2)
	if await _wait(0.6):
		return true
	# se levanta
	AudioManager.play_sfx("excalibur_charge")
	t = _tw().set_parallel(true)
	t.tween_property(battle.player_sprite, "rotation", 0.0, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(battle.player_sprite, "modulate", Color(2.2, 2.1, 1.6), 1.0)
	if await _wait(1.1):
		return true
	# ¡el linaje despierta!
	var f := _tw()
	f.tween_property(_flash, "color:a", 1.0, 0.04)
	f.tween_interval(0.3)
	f.tween_property(_flash, "color:a", 0.0, 1.0)
	if await _wait(0.1):
		return true
	_run_climax()
	AudioManager.play_sfx("explosion_big", -6.0)
	battle.fx.shake(24.0, 0.6)
	var ray := _plain(_tex("rays_luz.png"), center, PX * 3.6)
	ray.modulate.a = 0.0
	_world.move_child(ray, 0)
	t = _tw().set_parallel(true)
	t.tween_property(ray, "modulate:a", 0.9, 0.4)
	t.tween_property(ray, "rotation", 1.5, 2.5)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 1.2)
	t.tween_property(pillar, "scale:x", 0.0, 0.8).set_delay(0.3)
	for i in 3:
		_shockwave(center, 8.0 + i * 4.0, 1.0, 0.6 + i * 0.2)
	for off in [Vector2(-100, -40), Vector2(100, -60), Vector2(0, -150), Vector2(-60, 40), Vector2(70, 30)]:
		var b := _sprite(_tex("starburst_luz.png"), 5, 12.0, false, center + off, PX * 1.6)
		b.animation_finished.connect(b.queue_free)
	if await _wait(1.6):
		return true
	motes.emitting = false
	t = _tw().set_parallel(true)
	t.tween_property(ray, "modulate:a", 0.0, 0.5)
	t.tween_property(circle, "modulate:a", 0.0, 0.5)
	_domain_out(dom, 0.6)
	_cam_to(t, _cam_pos, 1.0, 0.7)
	if await _wait(0.7):
		return true
	return false

# ================================================================= EXCALIBUR
## La ulti del Héroe: la espada del linaje roto se vuelve de luz y crece hasta el cielo. ~8 s
## Contra Varek con 200 PT (_full) es otra cinemática, única: el final del juego. ~16 s
func _excalibur() -> bool:
	if bool(skill.get("_full", false)):
		return await _excalibur_final()
	var feet: Vector2 = battle.player_marker.position
	var center: Vector2 = battle._player_center()
	var enemy_c: Vector2 = battle._enemy_center()
	var feet_e: Vector2 = battle.enemy_marker.position
	battle._play_player("cast")
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(30, -60), 1.4, 0.6)
	var dom := _domain("luz", 0.9, 0.8)
	var circle := _circle(feet + Vector2(0, -4), "luz", 2.0)
	AudioManager.play_sfx("excalibur_charge")
	var motes := _rising_motes(feet, 150.0)
	t = _tw()
	t.tween_property(battle.player_sprite, "modulate", Color(1.8, 1.7, 1.3), 0.8)
	var g := _gather(center + Vector2(40, -60), 200.0)
	if await _wait(1.0):
		return true
	g.emitting = false
	_shockwave(center, 8.0, 1.0, 0.6)
	var parts := _rise_sword(feet, PX * 2.4, 1.2)
	if await _wait(1.3):
		return true
	var sw: Sprite2D = parts[0]
	var tip_ray: Sprite2D = parts[1]
	# cae
	motes.emitting = false
	battle._play_player("attack")
	AudioManager.play_sfx("swing")
	t = _tw().set_parallel(true)
	t.tween_property(sw, "rotation", 1.32, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(tip_ray, "modulate:a", 0.0, 0.2)
	_cam_to(t, enemy_c + Vector2(-60, -10), 1.15, 0.28)
	if await _wait(0.28):
		return true
	AudioManager.play_sfx("excalibur_slash")
	AudioManager.play_sfx("explosion_big", -3.0)
	_flash_hold(0.2, 0.7)
	battle.fx.shake(36.0, 0.7)
	battle._flash_sprite(battle.enemy_sprite, Color(3, 3, 3))
	_light_column(feet_e, PX * 2.6, 0.7)
	var sb := _sprite(_tex("starburst_luz.png"), 5, 9.0, false, enemy_c, PX * 3.5)
	sb.animation_finished.connect(sb.queue_free)
	for i in 3:
		_shockwave(enemy_c, 9.0 + i * 5.0, 1.0, 0.6 + i * 0.25)
	_sprite(_tex("crack.png"), 3, 12.0, false, feet_e + Vector2(0, 8), PX * 2.8)
	_burst(enemy_c, 50, 1000.0, 600.0)
	if await _wait(0.5):
		return true
	# tres tajos de luz que quedan
	for a in [0.6, -0.5, 0.05]:
		var x := _sprite(_tex("slash_line.png"), 4, 14.0, false, enemy_c, PX * 2.8)
		x.rotation = a
		x.modulate = Color(1.6, 1.5, 1.0)
		x.animation_finished.connect(x.queue_free)
		AudioManager.play_sfx("blade_cut", -2.0)
		battle.fx.shake(12.0, 0.1)
		if await _wait(0.12):
			return true
	if await _wait(0.7):
		return true
	t = _tw().set_parallel(true)
	t.tween_property(sw, "modulate:a", 0.0, 0.5)
	t.tween_property(circle, "modulate:a", 0.0, 0.5)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 0.5)
	_domain_out(dom, 0.6)
	_cam_to(t, _cam_pos, 1.0, 0.7)
	battle._play_player("idle")
	if await _wait(0.6):
		return true
	return false

func _rising_motes(feet: Vector2, width: float) -> CPUParticles2D:
	var m := _particles(feet + Vector2(0, -10), 80, 1.4)
	m.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	m.emission_rect_extents = Vector2(width, 10)
	m.direction = Vector2(0, -1)
	m.spread = 6.0
	m.initial_velocity_min = 140.0
	m.initial_velocity_max = 320.0
	return m

## La espada de luz se alza detrás del héroe y crece hasta el cielo. Devuelve [espada, rayos].
func _rise_sword(feet: Vector2, k: float, time: float) -> Array:
	AudioManager.play_sfx("divine")
	var sw := Sprite2D.new()
	sw.texture = _tex("giant_sword.png")
	sw.offset = Vector2(0, -36)              # gira desde la empuñadura
	sw.position = feet + Vector2(-20, 30)
	sw.scale = Vector2(k * 0.5, 0)
	sw.modulate = Color(2.2, 2.0, 1.4)
	_put_behind(sw, true)
	var tip_ray := _plain(_tex("rays_luz.png"), feet + Vector2(-20, -200), 0.0)
	var t := _tw().set_parallel(true)
	t.tween_property(sw, "scale", Vector2(k, k * 1.08), time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(tip_ray, "position", feet + Vector2(-20, -560), time).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
	t.tween_property(tip_ray, "scale", Vector2(PX * 3.0, PX * 3.0), time)
	t.tween_property(tip_ray, "rotation", 2.5, time * 2.5)
	_cam_to(t, Vector2(560, 300), 1.05, time)
	battle.fx.shake(8.0, time)
	return [sw, tip_ray]

func _flash_hold(hold: float, fade: float, peak := 1.0) -> void:
	var f := _tw()
	f.tween_property(_flash, "color:a", peak, 0.03)
	f.tween_interval(hold)
	f.tween_property(_flash, "color:a", 0.0, fade)

func _light_column(feet: Vector2, width: float, hold: float, tex := "pillar_luz.png", tint := Color.WHITE) -> Sprite2D:
	var col := Sprite2D.new()
	col.texture = _tex(tex)
	col.position = Vector2(feet.x, feet.y - 128 * PX * 0.75)
	col.scale = Vector2(0, PX * 1.5)
	col.modulate = tint
	_world.add_child(col)
	var t := _tw()
	t.tween_property(col, "scale:x", width, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(hold)
	t.tween_property(col, "scale:x", 0.0, 0.5)
	return col

## Un cartel corto en el medio de la pantalla (lo que dice Moco desde adentro).
func _shout(text: String, color: Color, time := 1.0) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 64)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.04, 0.06))
	l.add_theme_constant_override("outline_size", 14)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(VIEW.x, 90)
	l.position = Vector2(0, BAR_H + 20)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(1.8, 1.8)
	l.modulate.a = 0.0
	_layer.add_child(l)
	_layer.move_child(l, _flash.get_index())
	var t := _tw()
	t.set_parallel(true)
	t.tween_property(l, "modulate:a", 1.0, 0.12)
	t.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(time)
	t.chain().tween_property(l, "modulate:a", 0.0, 0.3)
	t.chain().tween_callback(l.queue_free)

## Los ojos del héroe a pantalla completa por un instante (el segundo cut-in del final).
func _eyes_flash(element: String, time := 0.7) -> void:
	var band := TextureRect.new()
	band.texture = _tex("cutin_eyes_%s.png" % element)
	band.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	band.stretch_mode = TextureRect.STRETCH_SCALE
	band.size = Vector2(VIEW.x, 224)
	band.position = Vector2(0, (VIEW.y - 224) / 2.0)
	band.pivot_offset = band.size / 2.0
	band.scale = Vector2(1.15, 0)
	_layer.add_child(band)
	_layer.move_child(band, _flash.get_index())
	var t := _tw()
	t.tween_property(band, "scale:y", 1.0, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(band, "scale:x", 1.0, time)
	t.tween_interval(time * 0.6)
	t.tween_property(band, "scale:y", 0.0, 0.1)
	t.tween_callback(band.queue_free)

# ----------------------------------------------------------------- Excalibur contra Varek: el final
## 1. "Por todos los linajes rotos": Moco brilla al lado del héroe y se mete en la espada.
## 2. La espada de luz crece hasta el cielo.
## 3. Los cinco fragmentos de los jefes llegan uno por uno y se funden en la hoja.
## 4. Varek levanta el Cáliz: el cielo de su lado se vuelve rojo y lo protege.
## 5. La espada cae y choca contra el Cáliz; el tiempo se frena, los ojos del héroe, "¡AHORA!".
## 6. La espada atraviesa: el Cáliz estalla y el mundo entero se vuelve blanco.
## 7. Del piso suben luces por todos lados: los linajes liberados.
func _excalibur_final() -> bool:
	var feet: Vector2 = battle.player_marker.position
	var center: Vector2 = battle._player_center()
	var enemy_c: Vector2 = battle._enemy_center()
	var feet_e: Vector2 = battle.enemy_marker.position
	var moco: AnimatedSprite2D = battle.moco_sprite

	# 1) Moco al lado del héroe
	battle._play_player("cast")
	var t := _tw().set_parallel(true)
	_cam_to(t, center + Vector2(10, -50), 1.45, 0.7)
	var dom := _domain("luz", 0.95, 0.9)
	var circle := _circle(feet + Vector2(0, -4), "luz", 2.4)
	var motes := _rising_motes(feet, 170.0)
	AudioManager.play_sfx("excalibur_charge")
	moco.visible = true
	moco.play("idle")
	moco.position = center + Vector2(-70, -60)
	moco.scale = Vector2(PX, PX)
	moco.modulate = Color(2.4, 2.3, 1.6, 0.0)
	t.tween_property(moco, "modulate:a", 1.0, 0.5)
	t.tween_property(battle.player_sprite, "modulate", Color(1.7, 1.6, 1.25), 0.9)
	if await _wait(0.9):
		return true
	_shout("¡Juntos, compañero!", Color(0.75, 1.0, 0.7), 0.9)
	AudioManager.play_sfx("moco_blip")
	if await _wait(1.1):
		return true
	AudioManager.play_sfx("awakening")
	t = _tw().set_parallel(true)
	t.tween_property(moco, "position", center + Vector2(40, -70), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(moco, "scale", Vector2(PX * 0.3, PX * 0.3), 0.4)
	if await _wait(0.4):
		return true
	moco.visible = false
	_flash_screen(0.7, 0.4)
	_shockwave(center, 10.0, 1.0, 0.7)
	battle.fx.shake(14.0, 0.4)

	# 2) la espada crece hasta el cielo
	var parts := _rise_sword(feet, PX * 2.6, 1.3)
	var sw: Sprite2D = parts[0]
	var tip_ray: Sprite2D = parts[1]
	if await _wait(1.4):
		return true

	# 3) los cinco fragmentos de los jefes
	var hub := feet + Vector2(-20, -330)
	var tints := [Color(0.5, 1.0, 0.5), Color(0.65, 0.9, 0.35), Color(1.0, 0.7, 0.4), Color(1.0, 0.55, 0.3), Color(0.8, 0.85, 1.0)]
	var frags: Array[Sprite2D] = []
	for i in 5:
		var a := TAU * i / 5.0 - PI / 2
		var fr := _plain(_frame(_tex("starburst_luz.png"), 5, 2), hub + Vector2(cos(a), sin(a) * 0.6) * 300.0, 0.0)
		fr.modulate = tints[i] * 1.5
		var tt := _tw()
		tt.tween_property(fr, "scale", Vector2(PX * 1.5, PX * 1.5), 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		frags.append(fr)
		var burst := _sprite(_tex("starburst_luz.png"), 5, 14.0, false, fr.position, PX * 1.4)
		burst.modulate = tints[i]
		burst.animation_finished.connect(burst.queue_free)
		AudioManager.play_sfx("fragment", -2.0)
		if await _wait(0.3):
			return true
	var spin := _tw()
	spin.tween_method(func(v: float) -> void:
		for i in frags.size():
			var a := TAU * i / 5.0 - PI / 2 + v * 5.0
			var r := 300.0 * (1.0 - v)
			frags[i].position = hub + Vector2(cos(a), sin(a) * 0.6) * r, 0.0, 1.0, 1.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	if await _wait(1.1):
		return true
	for fr in frags:
		fr.queue_free()
	AudioManager.play_sfx("explosion_big", -6.0)
	AudioManager.play_sfx("divine")
	_flash_screen(0.9, 0.5)
	for i in 2:
		_shockwave(hub, 12.0 + i * 6.0, 1.0, 0.7 + i * 0.2)
	battle.fx.shake(18.0, 0.5)
	t = _tw()
	t.tween_property(sw, "modulate", Color(3.2, 3.0, 2.2), 0.3)
	if await _wait(0.6):
		return true

	# 4) Varek levanta el Cáliz
	t = _tw().set_parallel(true)
	_cam_to(t, enemy_c + Vector2(-30, -110), 1.15, 0.6)
	AudioManager.play_sfx("curse")
	var red := _domain("fuego", 0.0, 0.1, false)
	red.self_modulate = Color(0.7, 0.15, 0.2)
	red.region_enabled = true
	red.region_rect = Rect2(160, 0, 160, 180)       # solo la mitad del lado de Varek
	red.position = Vector2(VIEW.x * 0.75 + 40, VIEW.y / 2.0)
	t.tween_property(red, "modulate:a", 1.0, 0.6)
	var ch := Sprite2D.new()
	ch.texture = _tex("chalice.png")
	ch.position = enemy_c + Vector2(0, -190)
	ch.scale = Vector2(PX * 0.8, PX * 0.8)
	ch.modulate = Color(1.6, 0.6, 0.6, 0.0)
	_put_behind(ch, true)
	t.tween_property(ch, "modulate:a", 1.0, 0.5)
	t.tween_property(ch, "scale", Vector2(PX * 2.6, PX * 2.6), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var redray := _plain(_tex("rays_fuego.png"), ch.position, PX * 2.6)
	redray.modulate = Color(1.3, 0.3, 0.3, 0.0)
	t.tween_property(redray, "modulate:a", 0.8, 0.5)
	t.tween_property(redray, "rotation", -1.5, 3.0)
	t.tween_property(battle.enemy_sprite, "modulate", Color(1.7, 0.6, 0.6), 0.6)
	var barrier := _plain(_tex("ring.png"), enemy_c, PX * 3.4)
	barrier.modulate = Color(1.4, 0.25, 0.3, 0.0)
	t.tween_property(barrier, "modulate:a", 0.85, 0.5)
	battle.fx.shake(6.0, 1.2)
	if await _wait(1.3):
		return true

	# 5) cae la espada y choca contra el Cáliz
	motes.emitting = false
	battle._play_player("attack")
	AudioManager.play_sfx("swing")
	t = _tw().set_parallel(true)
	t.tween_property(sw, "rotation", 1.05, 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(tip_ray, "modulate:a", 0.0, 0.2)
	_cam_to(t, Vector2(720, 330), 1.05, 0.3)
	if await _wait(0.3):
		return true
	AudioManager.play_sfx("anvil_slam")
	AudioManager.play_sfx("hit_crit")
	_flash_screen(0.8, 0.3)
	battle.fx.shake(30.0, 0.4)
	var clash := _particles(enemy_c + Vector2(-90, -60), 60, 0.4)
	clash.direction = Vector2(-1, -0.3)
	clash.spread = 70.0
	clash.initial_velocity_min = 300.0
	clash.initial_velocity_max = 700.0
	clash.gravity = Vector2(0, 900)
	t = _tw()
	for i in 3:
		t.tween_property(sw, "rotation", 1.0, 0.05)
		t.tween_property(sw, "rotation", 1.07, 0.05)
	if await _wait(0.5):
		return true
	# el tiempo se frena
	AudioManager.play_sfx("time_stop")
	_overlay(Color(0.05, 0.05, 0.06), 0.55, Color(0.4, 0.4, 0.42), 0.15)
	clash.emitting = false
	if await _wait(0.4):
		return true
	_eyes_flash("luz", 0.9)
	AudioManager.play_sfx("cutin")
	if await _wait(0.6):
		return true
	_shout("¡AHORA!", Color(1.0, 0.95, 0.6), 0.6)
	AudioManager.play_sfx("moco_blip")
	if await _wait(0.6):
		return true

	# 6) la espada atraviesa: el Cáliz estalla y todo se vuelve blanco
	_overlay(Color(0, 0, 0), 0.2, _bg_mod, 0.1)
	t = _tw().set_parallel(true)
	t.tween_property(sw, "rotation", 1.34, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(barrier, "scale", Vector2(PX * 6, PX * 6), 0.2)
	t.tween_property(barrier, "modulate:a", 0.0, 0.2)
	if await _wait(0.12):
		return true
	AudioManager.play_sfx("excalibur_slash")
	AudioManager.play_sfx("explosion_big")
	_flash_hold(1.6, 1.6)
	battle.fx.shake(56.0, 1.6)
	battle._flash_sprite(battle.enemy_sprite, Color(3, 3, 3))
	var shards := _burst(ch.position, 60, 1100.0, 600.0, _tex("shard.png"))
	shards.color = Color(1.4, 0.8, 0.5)
	ch.visible = false
	redray.visible = false
	_light_column(feet_e, PX * 4.5, 1.4)
	var sb := _sprite(_tex("starburst_luz.png"), 5, 8.0, false, enemy_c, PX * 6.0)
	sb.animation_finished.connect(sb.queue_free)
	for i in 6:
		_shockwave(enemy_c, 10.0 + i * 5.0, 1.0, 0.7 + i * 0.3)
	_sprite(_tex("crack.png"), 3, 12.0, false, feet_e + Vector2(0, 8), PX * 4.0)
	_burst(enemy_c, 100, 1300.0, 500.0)
	if await _wait(1.0):
		return true
	red.visible = false
	for a in [0.75, -0.75, 0.0]:
		var x := _sprite(_tex("slash_line.png"), 4, 9.0, false, enemy_c, PX * 4.4)
		x.rotation = a
		x.modulate = Color(1.7, 1.6, 1.1)
		x.animation_finished.connect(x.queue_free)
	AudioManager.play_sfx("hit_crit")
	if await _wait(1.4):
		return true

	# 7) los linajes liberados: luces que suben desde todo el piso
	AudioManager.play_sfx("heal")
	AudioManager.play_sfx("divine", -4.0)
	var souls := _particles(Vector2(640, 600), 90, 2.4)
	souls.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	souls.emission_rect_extents = Vector2(680, 30)
	souls.direction = Vector2(0, -1)
	souls.spread = 8.0
	souls.initial_velocity_min = 90.0
	souls.initial_velocity_max = 220.0
	souls.scale_amount_min = PX * 0.8
	souls.scale_amount_max = PX * 1.6
	t = _tw().set_parallel(true)
	_cam_to(t, _cam_pos, 1.0, 1.4)
	t.tween_property(sw, "modulate:a", 0.0, 1.0)
	t.tween_property(circle, "modulate:a", 0.0, 0.8)
	t.tween_property(battle.player_sprite, "modulate", Color.WHITE, 1.0)
	t.tween_property(battle.enemy_sprite, "modulate", Color.WHITE, 1.0)
	if await _wait(2.0):
		return true
	souls.emitting = false
	_domain_out(dom, 0.8)
	battle._play_player("idle")
	if await _wait(0.8):
		return true
	return false
