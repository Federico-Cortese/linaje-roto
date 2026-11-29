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
	"ulti_archimago": {"style": "meteoro", "element": "fuego", "color": Color(1.0, 0.55, 0.2),
		"tint": Color(0.22, 0.02, 0.0), "sky": Color(1.0, 0.45, 0.35)},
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

static func has_cinematic(skill_id: String) -> bool:
	return STYLES.has(skill_id)

## Corre la cinemática y espera a que termine (o a que la salteen).
static func play(b: Node, s: Dictionary) -> void:
	var c := UltiCinematic.new()
	c.battle = b
	c.skill = s
	c.cfg = STYLES.get(str(s.get("id", "")), {})
	b.add_child(c)
	c._start()
	await c.done

# ----------------------------------------------------------------- armado
func _start() -> void:
	_cam = battle.get_node("Camera2D")
	_cam_pos = _cam.position
	_cam_zoom = _cam.zoom
	_bg_mod = battle.background.modulate
	_overlay_color = battle.cinema_overlay.color
	_player_pos = battle.player_marker.position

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
	eyes.texture = _tex("cutin_eyes_%s.png" % el)
	eyes.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	eyes.stretch_mode = TextureRect.STRETCH_SCALE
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
	t.tween_property(name_lbl, "modulate:a", 1.0, 0.12)
	t.tween_property(name_lbl, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if await _wait(1.0):
		return true
	t = _tw().set_parallel(true)
	t.tween_property(band, "scale:y", 0.0, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(name_lbl, "modulate:a", 0.0, 0.3)
	t.tween_property(name_lbl, "position:x", -60.0, 0.3)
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
	for t in _tweens:
		if t and t.is_valid():
			t.kill()
	_cam.position = _cam_pos
	_cam.zoom = _cam_zoom
	_cam.offset = Vector2.ZERO
	battle.background.modulate = _bg_mod
	battle.cinema_overlay.color = Color(_overlay_color, 0.0)
	battle.player_marker.position = _player_pos
	battle.player_sprite.modulate = Color.WHITE
	battle.player_sprite.scale = Vector2.ONE
	battle.player_sprite.flip_h = false
	_flash.color = Color(1, 1, 1, 0)
	battle.enemy_sprite.modulate = Color.WHITE
	battle._play_player("idle")
	_hide_ui(false)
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
