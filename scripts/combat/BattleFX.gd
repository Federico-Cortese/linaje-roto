extends Node2D

## Efectos visuales del combate: embestidas, proyectiles, chispazos, números de daño
## y temblor de cámara. Las animaciones son sprites de assets/art/fx (fx_frames.tres).

const FX_FRAMES: SpriteFrames = preload("res://assets/art/fx/fx_frames.tres")
const PIXEL_SCALE := 4.0

@export var camera: Camera2D

var _shake_left: float = 0.0
var _shake_strength: float = 0.0

func _process(delta: float) -> void:
	if camera == null:
		return
	if _shake_left > 0.0:
		_shake_left -= delta
		camera.offset = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake_strength
	elif camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO

func shake(strength: float = 8.0, duration: float = 0.25) -> void:
	_shake_strength = strength
	_shake_left = duration

## Un efecto que se reproduce una vez en `pos` y desaparece. Devuelve el sprite.
func play(anim: String, pos: Vector2, flip := false) -> AnimatedSprite2D:
	if not FX_FRAMES.has_animation(anim):
		return null
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = FX_FRAMES
	spr.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	spr.position = pos
	spr.flip_h = flip
	spr.z_index = 5
	add_child(spr)
	spr.play(anim)
	if FX_FRAMES.get_animation_loop(anim):
		var t := create_tween()
		t.tween_interval(0.6)
		t.tween_property(spr, "modulate:a", 0.0, 0.25)
		t.tween_callback(spr.queue_free)
	else:
		spr.animation_finished.connect(spr.queue_free)
	return spr

## Embestida: el sprite avanza hacia `direction`, espera el golpe y vuelve.
func lunge(node: Node2D, direction: Vector2, distance: float = 90.0) -> void:
	var start := node.position
	var t := create_tween()
	t.tween_property(node, "position", start + direction.normalized() * distance, 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t.finished
	_return_later(node, start)

func _return_later(node: Node2D, start: Vector2) -> void:
	await get_tree().create_timer(0.08).timeout
	var t := create_tween()
	t.tween_property(node, "position", start, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)

## Proyectil mágico de `from` a `to`. Termina cuando llega.
func projectile(anim: String, from: Vector2, to: Vector2, duration: float = 0.35) -> void:
	var spr := AnimatedSprite2D.new()
	spr.sprite_frames = FX_FRAMES
	spr.scale = Vector2(PIXEL_SCALE, PIXEL_SCALE)
	spr.position = from
	spr.z_index = 5
	add_child(spr)
	spr.play(anim)
	var t := create_tween()
	t.tween_property(spr, "position", to, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	# un arquito para que no vaya en línea recta
	var arc := create_tween()
	arc.tween_property(spr, "offset:y", -6.0, duration / 2.0).set_ease(Tween.EASE_OUT)
	arc.tween_property(spr, "offset:y", 0.0, duration / 2.0).set_ease(Tween.EASE_IN)
	await t.finished
	spr.queue_free()

## Número que sube y se desvanece (daño, curación, "Esquivó"...)
func number(pos: Vector2, text: String, color: Color, big := false) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 40 if big else 30)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.08, 0.06, 0.12))
	l.add_theme_constant_override("outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(240, 60)
	l.pivot_offset = l.size / 2.0
	l.position = pos - l.size / 2.0 + Vector2(randf_range(-18, 18), 0)
	l.z_index = 10
	add_child(l)
	var t := create_tween()
	if big:
		l.scale = Vector2(1.5, 1.5)
		t.tween_property(l, "scale", Vector2.ONE, 0.15)
	t.tween_property(l, "position:y", l.position.y - 70.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	t.tween_callback(l.queue_free)
