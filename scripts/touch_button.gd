extends Control
class_name TouchButton
## Multi-touch friendly on-screen button. Handles raw touch and mouse events
## itself so several buttons (plus the joystick) can be held at once.

signal down
signal up

var text := ""
var color := Color(0.12, 0.52, 0.62, 0.78)
var text_color := Color(1, 1, 1, 1)
var font_size := 22
var enabled := true

var _touch_index := -1
var _mouse_down := false
var _is_down := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if not enabled or not is_visible_in_tree():
		return
	var rect := get_global_rect()
	if event is InputEventScreenTouch:
		if event.pressed:
			if _touch_index == -1 and rect.has_point(event.position):
				_touch_index = event.index
				_set_down(true)
				get_viewport().set_input_as_handled()
		elif event.index == _touch_index:
			_touch_index = -1
			_set_down(false)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if rect.has_point(event.position):
				_mouse_down = true
				_set_down(true)
				get_viewport().set_input_as_handled()
		elif _mouse_down:
			_mouse_down = false
			_set_down(false)
			get_viewport().set_input_as_handled()


func _set_down(value: bool) -> void:
	if _is_down == value:
		return
	_is_down = value
	queue_redraw()
	if value:
		down.emit()
	else:
		up.emit()


func is_down() -> bool:
	return _is_down


func _draw() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = color.lightened(0.22) if _is_down else color
	sb.set_corner_radius_all(int(minf(size.x, size.y) * 0.5))
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.4)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	var font := ThemeDB.fallback_font
	var ts := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	var pos := Vector2((size.x - ts.x) * 0.5, (size.y + ts.y * 0.5) * 0.5 - 2.0)
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, text_color)
