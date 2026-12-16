extends Node3D
class_name TrafficCar
## Ambient traffic car that loops around the ring road and slows/stops for
## obstacles ahead (the player, the player's car, other traffic, pedestrians).

var waypoints: Array[Vector3] = []
var speed := 6.5
var obstacles: Array[Vector3] = []
var _index := 0
var _current_speed := 0.0
var _model: Node3D
var _wheels: Array[Node3D] = []


func setup(points: Array[Vector3], start_index: int, start_offset: float, color: Color) -> void:
	_build_model(color)
	waypoints = points
	_index = start_index % maxi(waypoints.size(), 1)
	if waypoints.size() > 0:
		var a := waypoints[_index]
		var b := waypoints[(_index + 1) % waypoints.size()]
		global_position = a.lerp(b, start_offset)
		_face_towards(b)


func _build_model(color: Color) -> void:
	_model = Node3D.new()
	add_child(_model)
	var paint := _mat(color)
	var dark := _mat(Color(0.10, 0.11, 0.13))
	var glass := _mat(Color(0.22, 0.36, 0.46))
	_add_box(_model, Vector3(1.75, 0.52, 3.8), Vector3(0, 0.62, 0), paint)
	_add_box(_model, Vector3(1.48, 0.48, 1.8), Vector3(0, 1.10, 0.12), paint)
	_add_box(_model, Vector3(1.52, 0.30, 1.4), Vector3(0, 1.13, 0.12), glass)
	for sx in [-0.86, 0.86]:
		for sz in [-1.2, 1.2]:
			var wheel := Node3D.new()
			wheel.position = Vector3(sx, 0.34, sz)
			_model.add_child(wheel)
			var mi := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.34
			cyl.bottom_radius = 0.34
			cyl.height = 0.22
			mi.mesh = cyl
			mi.material_override = dark
			mi.rotation.z = PI * 0.5
			wheel.add_child(mi)
			_wheels.append(wheel)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	return m


func _add_box(parent: Node3D, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)


func _face_towards(target: Vector3) -> void:
	var d := target - global_position
	d.y = 0.0
	if d.length() > 0.01:
		_model.rotation.y = atan2(-d.x, -d.z)


func _process(delta: float) -> void:
	if waypoints.is_empty():
		return
	var target := waypoints[_index]
	var to_target := target - global_position
	to_target.y = 0.0
	if to_target.length() < 2.6:
		_index = (_index + 1) % waypoints.size()
		target = waypoints[_index]
		to_target = target - global_position
		to_target.y = 0.0
	var dir := to_target.normalized()
	# Look ahead for obstacles in the lane.
	var blocked := false
	for ob in obstacles:
		var rel := ob - global_position
		rel.y = 0.0
		var dist := rel.length()
		if dist < 6.0 and dist > 0.01 and rel.normalized().dot(dir) > 0.55:
			blocked = true
			break
	var desired := 0.0 if blocked else speed
	_current_speed = move_toward(_current_speed, desired, 9.0 * delta)
	if _current_speed > 0.05:
		global_position += dir * _current_speed * delta
		_face_towards(target)
		var spin := _current_speed * delta / 0.34
		for w in _wheels:
			w.rotation.x -= spin
