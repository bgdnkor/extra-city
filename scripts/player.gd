extends CharacterBody3D
class_name PlayerCharacter
## Third-person on-foot character with a simple procedural humanoid model.
## Input is injected by main.gd (touch joystick / keyboard / demo autopilot)
## so the same movement code works for players and for the demo recording.

const WALK_SPEED := 4.2
const RUN_SPEED := 7.2
const ACCEL := 22.0
const GRAVITY := 22.0

## x = strafe, y = forward, in camera space. Length is clamped to 1.
var move_input := Vector2.ZERO
var run_pressed := false
## Yaw of the active camera; movement is relative to it.
var camera_yaw := 0.0
var active := true

var _model: Node3D
var _facing := 0.0
var _walk_phase := 0.0
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	shape.shape = capsule
	shape.position = Vector3(0, 0.85, 0)
	add_child(shape)
	_build_model()


func _build_model() -> void:
	_model = Node3D.new()
	_model.name = "Model"
	add_child(_model)

	var jacket := _mat(Color(0.10, 0.55, 0.62))
	var pants := _mat(Color(0.16, 0.18, 0.24))
	var skin := _mat(Color(0.86, 0.66, 0.50))
	var shoes := _mat(Color(0.12, 0.12, 0.14))
	var hair := _mat(Color(0.14, 0.10, 0.08))

	# Torso.
	_add_part(_model, _box(Vector3(0.52, 0.62, 0.30)), Vector3(0, 1.05, 0), jacket)
	# Head + hair cap.
	_add_part(_model, _sphere(0.23), Vector3(0, 1.58, 0), skin)
	_add_part(_model, _sphere(0.245), Vector3(0, 1.66, 0.03), hair)
	# Backpack (helps read the character's facing direction from behind).
	_add_part(_model, _box(Vector3(0.34, 0.42, 0.16)), Vector3(0, 1.08, 0.22), _mat(Color(0.78, 0.42, 0.16)))

	# Legs (pivot at the hip so they can swing while walking).
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.14, 0.78, 0)
		_model.add_child(hip)
		_add_part(hip, _box(Vector3(0.18, 0.70, 0.20)), Vector3(0, -0.35, 0), pants)
		_add_part(hip, _box(Vector3(0.20, 0.12, 0.30)), Vector3(0, -0.72, -0.05), shoes)
		_legs.append(hip)
	# Arms.
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.34, 1.30, 0)
		_model.add_child(shoulder)
		_add_part(shoulder, _box(Vector3(0.14, 0.58, 0.16)), Vector3(0, -0.28, 0), jacket)
		_add_part(shoulder, _sphere(0.09), Vector3(0, -0.60, 0), skin)
		_arms.append(shoulder)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m


func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


func _sphere(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return s


func _add_part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	if not active:
		velocity = Vector3.ZERO
		return
	var input := move_input
	if input.length() > 1.0:
		input = input.normalized()
	# Camera-relative basis: forward = -Z rotated by camera_yaw.
	var fwd := Vector3(-sin(camera_yaw), 0, -cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0, -sin(camera_yaw))
	var world_dir := fwd * input.y + right * input.x
	var speed := RUN_SPEED if run_pressed else WALK_SPEED
	var target := world_dir * speed
	velocity.x = move_toward(velocity.x, target.x, ACCEL * delta)
	velocity.z = move_toward(velocity.z, target.z, ACCEL * delta)
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0
	move_and_slide()

	# Face movement direction.
	if world_dir.length() > 0.05:
		_facing = atan2(-world_dir.x, -world_dir.z)
	_model.rotation.y = lerp_angle(_model.rotation.y, _facing, clampf(delta * 12.0, 0.0, 1.0))

	# Simple walk cycle.
	var planar_speed := Vector2(velocity.x, velocity.z).length()
	if planar_speed > 0.2:
		_walk_phase += delta * (6.0 + planar_speed * 1.4)
		var swing := sin(_walk_phase) * clampf(planar_speed / WALK_SPEED, 0.0, 1.0) * 0.55
		if _legs.size() == 2:
			_legs[0].rotation.x = swing
			_legs[1].rotation.x = -swing
		if _arms.size() == 2:
			_arms[0].rotation.x = -swing * 0.8
			_arms[1].rotation.x = swing * 0.8
	else:
		for limb in _legs + _arms:
			limb.rotation.x = lerp_angle(limb.rotation.x, 0.0, clampf(delta * 10.0, 0.0, 1.0))


func teleport(pos: Vector3) -> void:
	global_position = pos
	velocity = Vector3.ZERO
