extends Node3D
class_name DeliveryMission
## Delivery mission: pick up a package at marker A, then bring it to marker B
## on foot or by car before the timer runs out.
##
## HOW TO ADD A SECOND MISSION:
##   1. Duplicate this script (e.g. scripts/mission2.gd) and change
##      marker_a_pos / marker_b_pos, TIME_LIMIT and the marker labels/colours
##      in _ready().
##   2. In main.gd, create the new mission instead of (or after) DeliveryMission,
##      connect its state_changed signal, and pass its status_text() to
##      ui.update_hud().
##   3. For a mission chain, keep an array of mission nodes and start the next
##      one when the current mission emits state_changed(State.SUCCESS).

signal state_changed(new_state: int)

enum State { PICKUP, DELIVER, SUCCESS, FAIL }

const TIME_LIMIT := 120.0
const PICKUP_RADIUS := 2.6
const DELIVER_RADIUS := 2.2

var state: int = State.PICKUP
var time_left := TIME_LIMIT
var has_package := false
var marker_a_pos := Vector3(-13.2, 0, -8.0)
var marker_b_pos := Vector3(12.0, 0, 12.5)

var _marker_a: Node3D
var _marker_b: Node3D
var _beam_a: MeshInstance3D
var _beam_b: MeshInstance3D
var _ring_a: MeshInstance3D
var _ring_b: MeshInstance3D
var _time := 0.0


func _ready() -> void:
	_marker_a = _make_marker(marker_a_pos, Color(0.20, 0.85, 0.95), "PICKUP")
	_marker_b = _make_marker(marker_b_pos, Color(0.95, 0.75, 0.20), "DROP")
	_beam_a = _marker_a.get_node("Beam")
	_ring_a = _marker_a.get_node("Ring")
	_beam_b = _marker_b.get_node("Beam")
	_ring_b = _marker_b.get_node("Ring")
	_marker_b.visible = false


func _make_marker(pos: Vector3, color: Color, label_text: String) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	add_child(root)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = color
	ring_mat.emission_enabled = true
	ring_mat.emission = color
	ring_mat.emission_energy_multiplier = 1.6
	var ring := MeshInstance3D.new()
	ring.name = "Ring"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.35
	cyl.bottom_radius = 1.35
	cyl.height = 0.08
	ring.mesh = cyl
	ring.material_override = ring_mat
	ring.position = Vector3(0, 0.12, 0)
	root.add_child(ring)

	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(color.r, color.g, color.b, 0.28)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var beam := MeshInstance3D.new()
	beam.name = "Beam"
	var beam_mesh := CylinderMesh.new()
	beam_mesh.top_radius = 0.35
	beam_mesh.bottom_radius = 0.35
	beam_mesh.height = 7.0
	beam.mesh = beam_mesh
	beam.material_override = beam_mat
	beam.position = Vector3(0, 3.5, 0)
	root.add_child(beam)

	var label := Label3D.new()
	label.text = label_text
	label.font_size = 64
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	label.outline_size = 12
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.position = Vector3(0, 3.4, 0)
	root.add_child(label)
	return root


func _process(delta: float) -> void:
	_time += delta
	# Gentle pulse on the active marker.
	var active_ring := _ring_a if state == State.PICKUP else _ring_b
	var active_beam := _beam_a if state == State.PICKUP else _beam_b
	if active_ring != null:
		var s := 1.0 + sin(_time * 3.0) * 0.08
		active_ring.scale = Vector3(s, 1.0, s)
		active_beam.rotation.y = _time * 0.8


## Called every frame by main.gd. `carrier_pos` is the player position when
## on foot or the car position when driving.
func update(delta: float, carrier_pos: Vector3) -> void:
	if state == State.SUCCESS or state == State.FAIL:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_set_state(State.FAIL)
		return
	if state == State.PICKUP:
		if _flat_distance(carrier_pos, marker_a_pos) <= PICKUP_RADIUS:
			has_package = true
			_marker_a.visible = false
			_marker_b.visible = true
			_set_state(State.DELIVER)
	elif state == State.DELIVER:
		if _flat_distance(carrier_pos, marker_b_pos) <= DELIVER_RADIUS:
			_set_state(State.SUCCESS)


func _flat_distance(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _set_state(new_state: int) -> void:
	state = new_state
	state_changed.emit(state)


func reset() -> void:
	state = State.PICKUP
	time_left = TIME_LIMIT
	has_package = false
	_marker_a.visible = true
	_marker_b.visible = false
	state_changed.emit(state)


func status_text() -> String:
	match state:
		State.PICKUP:
			return "Pick up the package at the cyan marker"
		State.DELIVER:
			return "Deliver the package to the yellow marker"
		State.SUCCESS:
			return "Delivered! Mission complete"
		State.FAIL:
			return "Time is up — try again"
	return ""
