extends Node

## Arrastrar con el dedo en cualquier lista (ScrollContainer) la desplaza, sin tener que
## agarrar la barrita. Si el dedo se movió, al soltarlo no se aprieta el botón que había abajo.
## Funciona solo para todas las listas del juego (tiendas, inventario, bestiario, tutoriales...).

const DRAG_START := 12.0

var _index := -1
var _start := Vector2.ZERO
var _scroll: ScrollContainer
var _dragging := false
var _passing := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _input(event: InputEvent) -> void:
	if _passing:
		return
	if event is InputEventScreenTouch:
		if event.pressed and _index == -1:
			_index = event.index
			_start = event.position
			_dragging = false
			_scroll = _find_scroll(event.position)
		elif not event.pressed and event.index == _index:
			if _dragging:
				get_viewport().set_input_as_handled()
			_index = -1
			_scroll = null
			_dragging = false
	elif event is InputEventScreenDrag and event.index == _index and _scroll != null:
		if not is_instance_valid(_scroll) or not _scroll.is_visible_in_tree():
			_scroll = null
			return
		if not _dragging and (event.position - _start).length() > DRAG_START:
			_dragging = true
			_cancel_press()
		if _dragging:
			_scroll.scroll_vertical -= int(round(event.relative.y))
			_scroll.scroll_horizontal -= int(round(event.relative.x))
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and _dragging and not event.pressed:
		# el clic emulado del toque: si arrastraste, no aprieta nada
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _dragging:
		get_viewport().set_input_as_handled()

# Suelta el botón que estaba apretado lejos de él, así no se activa
func _cancel_press() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = false
	e.position = Vector2(-10000, -10000)
	e.global_position = e.position
	_passing = true
	get_viewport().push_input(e)
	_passing = false

# La lista que se puede desplazar debajo del dedo (la de más arriba si hay varias)
func _find_scroll(pos: Vector2) -> ScrollContainer:
	var found: ScrollContainer = null
	var stack: Array[Node] = [get_tree().root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is CanvasItem and not (n as CanvasItem).visible:
			continue
		if n is ScrollContainer:
			var sc := n as ScrollContainer
			if sc.get_global_rect().has_point(pos) and _can_scroll(sc):
				found = sc
		for i in range(n.get_child_count() - 1, -1, -1):
			stack.append(n.get_child(i))
	return found

func _can_scroll(sc: ScrollContainer) -> bool:
	var v := sc.get_v_scroll_bar()
	var h := sc.get_h_scroll_bar()
	return (v and v.max_value > v.page + 1) or (h and h.max_value > h.page + 1)
