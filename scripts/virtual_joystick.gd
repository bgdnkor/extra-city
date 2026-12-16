extends Control
class_name VirtualJoystick
## Multi-touch virtual joystick. `value` is a Vector2 in [-1, 1] where
## +y means "forward / gas" and +x means "right".

var value := Vector2.ZERO
var enabled := true
var radius := 72.0

var _touch_index := -1
var _mouse_down := false
var _knob := Vector2.ZERO
var _active := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)


func _center() -> Vector2:
	return size * 0.5


func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	var rect := get_global_rect()
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index == -1 and rect.has_point(event.position):
				_touch_index = event.index
				_update_from(event.position - rect.position)
				get_viewport().set_input_as_handled()
		elif event.index == _touch_index:
			_touch_index = -1
			_release()
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_from(event.position - rect.position)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if rect.has_point(event.position):
				_mouse_down = true
				_update_from(event.position - rect.position)
				get_viewport().set_input_as_handled()
		elif _mouse_down:
			_mouse_down = false
			_release()
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and _mouse_down:
		_update_from(event.position - rect.position)
		get_viewport().set_input_as_handled()


func _update_from(local_pos: Vector2) -> void:
	var offset := local_pos - _center()
	if offset.length() > radius:
		offset = offset.normalized() * radius
	_knob = offset
	value = offset / radius
	_active = true
	queue_redraw()


func _release() -> void:
	_knob = Vector2.ZERO
	value = Vector2.ZERO
	_active = false
	queue_redraw()


func _draw() -> void:
	var c := _center()
	draw_circle(c, radius + 8.0, Color(1, 1, 1, 0.10))
	draw_arc(c, radius, 0.0, TAU, 48, Color(1, 1, 1, 0.35), 2.0)
	draw_circle(c + _knob, 30.0, Color(1, 1, 1, 0.65 if _active else 0.45))
	draw_arc(c + _knob, 30.0, 0.0, TAU, 32, Color(0.1, 0.1, 0.1, 0.35), 2.0)
