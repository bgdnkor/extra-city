extends CharacterBody3D
class_name VehicleCar
## Arcade-style drivable car. Uses CharacterBody3D instead of VehicleBody3D
## so handling is predictable with touch controls and stays cheap on mobile.
##
## Controls are injected by main.gd:
##   throttle: -1 (reverse) .. +1 (gas)
##   steer:    -1 (left) .. +1 (right)
##   brake:    true to brake hard
##
## HOW TO ADD A SECOND CAR:
##   1. Duplicate this script (e.g. scripts/vehicle2.gd) and change MAX_SPEED,
##      ACCEL, STEER_RATE and the paint colour in _build_model().
##   2. In main.gd, create a second VehicleCar, call teleport() to park it at a
##      free spot, and store all cars in an array.
##   3. Extend _try_toggle_car() to pick the nearest car in that array, and
##      update the camera/minimap target when the player switches cars.

const MAX_SPEED := 15.0
const REVERSE_SPEED := 5.5
const ACCEL := 8.5
const BRAKE_DECEL := 20.0
const DRAG := 1.6
const STEER_RATE := 1.9
const WHEEL_RADIUS := 0.34

var throttle := 0.0
var steer := 0.0
var brake := false
var speed := 0.0
var active := false
var driver: Node = null

var _wheels: Array[Node3D] = []
var _body: Node3D


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.3, 4.0)
	shape.shape = box
	shape.position = Vector3(0, 0.7, 0)
	add_child(shape)
	_build_model()


func _build_model() -> void:
	_body = Node3D.new()
	_body.name = "Model"
	add_child(_body)
	var paint := _mat(Color(0.86, 0.30, 0.16))
	var dark := _mat(Color(0.10, 0.11, 0.13))
	var glass := _mat(Color(0.24, 0.42, 0.52))
	glass.metallic = 0.3
	glass.roughness = 0.2
	var light := _mat(Color(1.0, 0.95, 0.75))
	light.emission_enabled = true
	light.emission = Color(1.0, 0.9, 0.6)
	light.emission_energy_multiplier = 1.2
	var tail := _mat(Color(0.85, 0.12, 0.10))
	tail.emission_enabled = true
	tail.emission = Color(0.9, 0.1, 0.1)
	tail.emission_energy_multiplier = 0.8

	# Lower body (front is -Z).
	_add_box(_body, Vector3(1.8, 0.55, 4.0), Vector3(0, 0.62, 0), paint)
	# Cabin.
	_add_box(_body, Vector3(1.52, 0.52, 1.9), Vector3(0, 1.13, 0.15), paint)
	# Windows.
	_add_box(_body, Vector3(1.56, 0.34, 1.5), Vector3(0, 1.16, 0.15), glass)
	# Bumpers.
	_add_box(_body, Vector3(1.84, 0.22, 0.18), Vector3(0, 0.48, -2.0), dark)
	_add_box(_body, Vector3(1.84, 0.22, 0.18), Vector3(0, 0.48, 2.0), dark)
	# Headlights (front = -Z) and tail lights.
	for side in [-0.58, 0.58]:
		_add_box(_body, Vector3(0.34, 0.16, 0.08), Vector3(side, 0.72, -2.02), light)
		_add_box(_body, Vector3(0.34, 0.14, 0.08), Vector3(side, 0.72, 2.02), tail)
	# Wheels.
	for sx in [-0.88, 0.88]:
		for sz in [-1.28, 1.28]:
			var wheel := Node3D.new()
			wheel.position = Vector3(sx, WHEEL_RADIUS, sz)
			_body.add_child(wheel)
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = WHEEL_RADIUS
			cyl.bottom_radius = WHEEL_RADIUS
			cyl.height = 0.24
			mi.mesh = cyl
			mi.material_override = dark
			mi.rotation.z = PI * 0.5
			wheel.add_child(mi)
			# Hub cap so wheel rotation is visible.
			var hub := MeshInstance3D.new()
			var hub_cyl := CylinderMesh.new()
			hub_cyl.top_radius = 0.14
			hub_cyl.bottom_radius = 0.14
			hub_cyl.height = 0.27
			hub.mesh = hub_cyl
			hub.material_override = _mat(Color(0.72, 0.72, 0.74))
			hub.rotation.z = PI * 0.5
			wheel.add_child(hub)
			_wheels.append(wheel)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.55
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi


func _physics_process(delta: float) -> void:
	if not active:
		# Parked: keep the car grounded and still.
		velocity = Vector3.ZERO
		return
	if brake:
		speed = move_toward(speed, 0.0, BRAKE_DECEL * delta)
	elif throttle > 0.01:
		speed = move_toward(speed, MAX_SPEED, ACCEL * throttle * delta)
	elif throttle < -0.01:
		speed = move_toward(speed, -REVERSE_SPEED, ACCEL * 0.7 * -throttle * delta)
	else:
		speed = move_toward(speed, 0.0, DRAG * delta)

	# Steering only bites when moving; direction flips in reverse.
	var speed_factor := clampf(absf(speed) / 3.0, 0.0, 1.0)
	var turn := steer * STEER_RATE * delta * speed_factor * signf(speed)
	rotation.y += turn

	var fwd := -global_transform.basis.z
	velocity = fwd * speed
	velocity.y = 0.0
	move_and_slide()

	# Spin wheels visually.
	var spin := speed * delta / WHEEL_RADIUS
	for w in _wheels:
		w.rotation.x -= spin
	# Slight body roll while steering.
	_body.rotation.z = lerp_angle(_body.rotation.z, -steer * 0.06 * speed_factor, clampf(delta * 6.0, 0.0, 1.0))


func teleport(pos: Vector3, yaw: float) -> void:
	global_position = pos
	rotation = Vector3(0, yaw, 0)
	velocity = Vector3.ZERO
	speed = 0.0
	throttle = 0.0
	steer = 0.0
	brake = false
