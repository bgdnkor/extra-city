extends Node3D
class_name CameraRig
## Smooth third-person camera. The rig owns the yaw used by the player for
## camera-relative movement and by the chase mode for the car.

var target: Node3D
var yaw := 0.0
var pitch := 0.34
var distance := 6.5
var focus_height := 1.5
var follow_speed := 9.0
var chase_mode := false
var camera: Camera3D

var _focus := Vector3.ZERO
var _initialised := false


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 68.0
	camera.near = 0.1
	camera.far = 220.0
	add_child(camera)
	camera.current = true


func _process(delta: float) -> void:
	if target == null:
		return
	if chase_mode:
		# Follow the car's heading from behind.
		yaw = lerp_angle(yaw, target.rotation.y, clampf(delta * 4.5, 0.0, 1.0))
	var focus := target.global_position + Vector3(0, focus_height, 0)
	if not _initialised:
		_focus = focus
		_initialised = true
	_focus = _focus.lerp(focus, clampf(delta * follow_speed, 0.0, 1.0))
	var dir := Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
	var desired := _focus + dir * distance
	camera.global_position = camera.global_position.lerp(desired, clampf(delta * 10.0, 0.0, 1.0))
	camera.look_at(_focus, Vector3.UP)


func snap() -> void:
	_initialised = false


func rotate_by(delta_yaw: float, delta_pitch: float) -> void:
	yaw -= delta_yaw
	pitch = clampf(pitch + delta_pitch, 0.08, 0.95)
