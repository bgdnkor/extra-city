extends CanvasLayer
class_name GameUI
## HUD, touch controls, minimap, pause menu and end-of-mission overlay.

signal pause_pressed
signal resume_pressed
signal restart_pressed
signal use_pressed
signal camera_drag(relative: Vector2)

var mission_label: Label
var timer_label: Label
var status_label: Label
var minimap: Minimap
var joystick: VirtualJoystick
var gas_button: TouchButton
var brake_button: TouchButton
var run_button: TouchButton
var use_button: TouchButton
var pause_button: TouchButton
var pause_overlay: Control
var end_overlay: Control
var end_title: Label
var end_subtitle: Label
var resume_button: TouchButton
var restart_button: TouchButton
var end_restart_button: TouchButton

var _root: Control
var _hud_controls: Array[Control] = []
var _drag_index := -1
var _mouse_drag := false
var _paused := false
var _ended := false


func _ready() -> void:
	layer = 10
	_root = Control.new()
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_build_hud()
	_build_pause_overlay()
	_build_end_overlay()


func _make_label(text: String, font_size: int, color := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 8)
	return l


func _build_hud() -> void:
	var info := VBoxContainer.new()
	info.position = Vector2(20, 14)
	info.add_theme_constant_override("separation", 2)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(info)
	mission_label = _make_label("", 22)
	info.add_child(mission_label)
	timer_label = _make_label("", 30, Color(1.0, 0.92, 0.55))
	info.add_child(timer_label)
	status_label = _make_label("", 18, Color(0.85, 0.95, 1.0))
	info.add_child(status_label)

	minimap = Minimap.new()
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -190.0
	minimap.offset_right = -16.0
	minimap.offset_top = 16.0
	minimap.offset_bottom = 190.0
	_root.add_child(minimap)

	pause_button = TouchButton.new()
	pause_button.text = "II"
	pause_button.font_size = 20
	pause_button.color = Color(0.20, 0.22, 0.26, 0.75)
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.offset_left = -72.0
	pause_button.offset_right = -16.0
	pause_button.offset_top = 200.0
	pause_button.offset_bottom = 256.0
	pause_button.down.connect(func(): pause_pressed.emit())
	_root.add_child(pause_button)

	joystick = VirtualJoystick.new()
	joystick.anchor_top = 1.0
	joystick.anchor_bottom = 1.0
	joystick.offset_left = 24.0
	joystick.offset_right = 214.0
	joystick.offset_top = -214.0
	joystick.offset_bottom = -24.0
	_root.add_child(joystick)

	gas_button = _make_button("GAS", Color(0.16, 0.62, 0.34, 0.82), 24)
	gas_button.anchor_left = 1.0
	gas_button.anchor_top = 1.0
	gas_button.anchor_right = 1.0
	gas_button.anchor_bottom = 1.0
	gas_button.offset_left = -140.0
	gas_button.offset_right = -28.0
	gas_button.offset_top = -152.0
	gas_button.offset_bottom = -40.0
	_root.add_child(gas_button)

	brake_button = _make_button("BRAKE", Color(0.72, 0.24, 0.20, 0.82), 19)
	brake_button.anchor_left = 1.0
	brake_button.anchor_top = 1.0
	brake_button.anchor_right = 1.0
	brake_button.anchor_bottom = 1.0
	brake_button.offset_left = -252.0
	brake_button.offset_right = -160.0
	brake_button.offset_top = -144.0
	brake_button.offset_bottom = -52.0
	_root.add_child(brake_button)

	run_button = _make_button("RUN", Color(0.24, 0.44, 0.72, 0.82), 20)
	run_button.anchor_left = 1.0
	run_button.anchor_top = 1.0
	run_button.anchor_right = 1.0
	run_button.anchor_bottom = 1.0
	run_button.offset_left = -132.0
	run_button.offset_right = -44.0
	run_button.offset_top = -264.0
	run_button.offset_bottom = -176.0
	_root.add_child(run_button)

	use_button = _make_button("USE", Color(0.78, 0.55, 0.16, 0.85), 20)
	use_button.anchor_left = 1.0
	use_button.anchor_top = 1.0
	use_button.anchor_right = 1.0
	use_button.anchor_bottom = 1.0
	use_button.offset_left = -244.0
	use_button.offset_right = -156.0
	use_button.offset_top = -256.0
	use_button.offset_bottom = -168.0
	use_button.down.connect(func(): use_pressed.emit())
	_root.add_child(use_button)

	_hud_controls = [pause_button, joystick, gas_button, brake_button, run_button, use_button]


func _make_button(text: String, color: Color, font_size: int) -> TouchButton:
	var b := TouchButton.new()
	b.text = text
	b.color = color
	b.font_size = font_size
	return b


func _build_pause_overlay() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0, 0, 0, 0.58)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_overlay.visible = false
	_root.add_child(pause_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pause_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	var title := _make_label("PAUSED", 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	resume_button = _make_button("RESUME", Color(0.16, 0.62, 0.34, 0.9), 24)
	resume_button.custom_minimum_size = Vector2(260, 64)
	resume_button.down.connect(func(): resume_pressed.emit())
	box.add_child(resume_button)
	restart_button = _make_button("RESTART", Color(0.24, 0.44, 0.72, 0.9), 24)
	restart_button.custom_minimum_size = Vector2(260, 64)
	restart_button.down.connect(func(): restart_pressed.emit())
	box.add_child(restart_button)


func _build_end_overlay() -> void:
	end_overlay = ColorRect.new()
	end_overlay.color = Color(0, 0, 0, 0.55)
	end_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	end_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_overlay.visible = false
	_root.add_child(end_overlay)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_overlay.add_child(center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(box)
	end_title = _make_label("DELIVERED!", 52, Color(0.55, 1.0, 0.65))
	end_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_title)
	end_subtitle = _make_label("", 22)
	end_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(end_subtitle)
	end_restart_button = _make_button("PLAY AGAIN", Color(0.24, 0.44, 0.72, 0.9), 24)
	end_restart_button.custom_minimum_size = Vector2(280, 64)
	end_restart_button.down.connect(func(): restart_pressed.emit())
	box.add_child(end_restart_button)


func _unhandled_input(event: InputEvent) -> void:
	if _paused or _ended:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			if _drag_index == -1 and event.position.x > get_viewport().get_visible_rect().size.x * 0.30:
				_drag_index = event.index
		elif event.index == _drag_index:
			_drag_index = -1
	elif event is InputEventScreenDrag and event.index == _drag_index:
		camera_drag.emit(event.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if event.position.x > get_viewport().get_visible_rect().size.x * 0.30:
				_mouse_drag = true
		else:
			_mouse_drag = false
	elif event is InputEventMouseMotion and _mouse_drag:
		camera_drag.emit(event.relative)
		get_viewport().set_input_as_handled()


func set_hud_visible(visible_flag: bool) -> void:
	for c in _hud_controls:
		c.visible = visible_flag
		if c is TouchButton:
			c.enabled = visible_flag
		elif c is VirtualJoystick:
			c.enabled = visible_flag
	# Keep the pause button hidden while an overlay is up.
	if visible_flag:
		pause_button.visible = true
		pause_button.enabled = true


func show_pause(show: bool) -> void:
	_paused = show
	pause_overlay.visible = show
	set_hud_visible(not show)
	if show:
		joystick._release()


func show_end(success: bool, time_left: float) -> void:
	_ended = true
	end_overlay.visible = true
	set_hud_visible(false)
	if success:
		end_title.text = "DELIVERED!"
		end_title.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
		end_subtitle.text = "Package delivered with %.1f s to spare" % time_left
	else:
		end_title.text = "TIME UP"
		end_title.add_theme_color_override("font_color", Color(1.0, 0.55, 0.45))
		end_subtitle.text = "The package was not delivered in time"


func hide_end() -> void:
	_ended = false
	end_overlay.visible = false
	set_hud_visible(true)


func update_hud(mission_text: String, time_left: float, status_text: String) -> void:
	mission_label.text = mission_text
	timer_label.text = "TIME  %05.1f" % time_left
	timer_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35) if time_left < 20.0 else Color(1.0, 0.92, 0.55))
	status_label.text = status_text


func set_driving(driving: bool) -> void:
	run_button.visible = not driving
	run_button.enabled = not driving
	use_button.text = "EXIT" if driving else "USE"
	gas_button.visible = driving
	gas_button.enabled = driving
	brake_button.visible = driving
	brake_button.enabled = driving
