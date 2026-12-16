extends Node3D
class_name Pedestrian
## Sidewalk pedestrian that walks a loop of waypoints and pauses when the
## player or a car is directly ahead.

var waypoints: Array[Vector3] = []
var speed := 1.35
var obstacles: Array[Vector3] = []
var _index := 0
var _phase := 0.0
var _legs: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _model: Node3D


func setup(points: Array[Vector3], start_index: int, start_offset: float, shirt: Color) -> void:
	_build_model(shirt)
	waypoints = points
	_index = start_index % maxi(waypoints.size(), 1)
	if waypoints.size() > 0:
		var a := waypoints[_index]
		var b := waypoints[(_index + 1) % waypoints.size()]
		global_position = a.lerp(b, start_offset) + Vector3(0, 0.08, 0)
		_face_towards(b)


func _build_model(shirt: Color) -> void:
	_model = Node3D.new()
	add_child(_model)
	var skin := _mat(Color(0.84, 0.64, 0.48))
	var pants := _mat(Color(0.20, 0.22, 0.28))
	var top := _mat(shirt)
	_add_part(_model, _box(Vector3(0.44, 0.56, 0.26)), Vector3(0, 1.02, 0), top)
	_add_part(_model, _sphere(0.21), Vector3(0, 1.50, 0), skin)
	for side in [-1.0, 1.0]:
		var hip := Node3D.new()
		hip.position = Vector3(side * 0.12, 0.74, 0)
		_model.add_child(hip)
		_add_part(hip, _box(Vector3(0.16, 0.66, 0.18)), Vector3(0, -0.33, 0), pants)
		_legs.append(hip)
	for side in [-1.0, 1.0]:
		var shoulder := Node3D.new()
		shoulder.position = Vector3(side * 0.29, 1.24, 0)
		_model.add_child(shoulder)
		_add_part(shoulder, _box(Vector3(0.12, 0.52, 0.14)), Vector3(0, -0.26, 0), top)
		_arms.append(shoulder)


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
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


func _add_part(parent: Node3D, mesh: Mesh, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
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
	if to_target.length() < 0.6:
		_index = (_index + 1) % waypoints.size()
		target = waypoints[_index]
		to_target = target - global_position
		to_target.y = 0.0
	var dir := to_target.normalized()
	# Pause if the player or a car is close in front.
	var blocked := false
	for ob in obstacles:
		var rel := ob - global_position
		rel.y = 0.0
		var dist := rel.length()
		if dist < 1.9 and dist > 0.01 and rel.normalized().dot(dir) > 0.25:
			blocked = true
			break
	if not blocked:
		global_position += dir * speed * delta
		_face_towards(target)
		_phase += delta * 7.0
		var swing := sin(_phase) * 0.5
		if _legs.size() == 2:
			_legs[0].rotation.x = swing
			_legs[1].rotation.x = -swing
		if _arms.size() == 2:
			_arms[0].rotation.x = -swing * 0.7
			_arms[1].rotation.x = swing * 0.7
	else:
		for limb in _legs + _arms:
			limb.rotation.x = lerp_angle(limb.rotation.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
