extends Node3D
class_name CityWorld
## Procedural city block for "Extra City".
## Everything here is generated from Godot primitives at runtime, so the
## project ships with zero third-party art assets (see ASSETS.md).
##
## Layout: two vertical roads (x = -18, +18) and two horizontal roads
## (z = -18, +18) form a ring road around a central block. Sidewalks run
## along every road, and buildings fill the nine city blocks.
##
## To extend the city: add more entries to ROAD_XS / ROAD_ZS and the
## building generator below will fill the new blocks automatically.

const ROAD_WIDTH := 7.0
const SIDEWALK_WIDTH := 2.6
const ROAD_XS: Array[float] = [-18.0, 18.0]
const ROAD_ZS: Array[float] = [-18.0, 18.0]
const EXTENT := 42.0
const LANE_OFFSET := 1.8

## Building footprints, filled by _build_buildings() and read by the minimap.
var buildings: Array[Dictionary] = []

var _mat_asphalt: StandardMaterial3D
var _mat_sidewalk: StandardMaterial3D
var _mat_line: StandardMaterial3D
var _mat_ground: StandardMaterial3D
var _mat_trunk: StandardMaterial3D
var _mat_leaves: StandardMaterial3D
var _mat_lamp: StandardMaterial3D
var _mat_lamp_glow: StandardMaterial3D
var _building_mats: Array[StandardMaterial3D] = []
var _roof_mat: StandardMaterial3D


func _ready() -> void:
	_make_materials()
	_build_ground()
	_build_roads()
	_build_sidewalks()
	_build_buildings()
	_build_props()


func _make_materials() -> void:
	_mat_asphalt = _mat(Color(0.16, 0.17, 0.19), 0.95)
	_mat_sidewalk = _mat(Color(0.62, 0.62, 0.60), 0.9)
	_mat_line = _mat(Color(0.92, 0.78, 0.22), 0.7)
	_mat_ground = _mat(Color(0.24, 0.33, 0.22), 1.0)
	_mat_trunk = _mat(Color(0.34, 0.23, 0.14), 0.95)
	_mat_leaves = _mat(Color(0.20, 0.48, 0.24), 0.9)
	_mat_lamp = _mat(Color(0.25, 0.26, 0.28), 0.6)
	_mat_lamp_glow = _mat(Color(1.0, 0.92, 0.65), 0.4)
	_mat_lamp_glow.emission_enabled = true
	_mat_lamp_glow.emission = Color(1.0, 0.85, 0.5)
	_mat_lamp_glow.emission_energy_multiplier = 1.4
	_roof_mat = _mat(Color(0.20, 0.21, 0.24), 0.9)
	var palette: Array[Color] = [
		Color(0.72, 0.55, 0.42), Color(0.55, 0.63, 0.72),
		Color(0.78, 0.70, 0.55), Color(0.62, 0.48, 0.52),
		Color(0.48, 0.60, 0.56), Color(0.70, 0.62, 0.48),
	]
	for c in palette:
		_building_mats.append(_mat(c, 0.85))


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m


func _add_box(parent: Node, size: Vector3, pos: Vector3, mat: Material, collide := false, body_name := "Box") -> Node3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	# Flat decals (road lines, sidewalks, window strips) do not need to cast shadows.
	if not collide and size.y <= 0.12:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		body.name = body_name
		body.position = pos
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = size
		shape.shape = box
		body.add_child(shape)
		parent.add_child(body)
	return mi


func _build_ground() -> void:
	var size := 140.0
	var mi := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	mi.mesh = plane
	mi.material_override = _mat_ground
	mi.position = Vector3(0, 0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	# Flat collision slab under the whole map.
	var body := StaticBody3D.new()
	body.name = "GroundBody"
	body.position = Vector3(0, -0.5, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(size, 1.0, size)
	shape.shape = box
	body.add_child(shape)
	add_child(body)


func _build_roads() -> void:
	var length := EXTENT * 2.0
	for x in ROAD_XS:
		_add_box(self, Vector3(ROAD_WIDTH, 0.04, length), Vector3(x, 0.02, 0), _mat_asphalt)
		# Dashed centre line.
		var z := -EXTENT + 2.0
		while z < EXTENT:
			_add_box(self, Vector3(0.16, 0.02, 1.6), Vector3(x, 0.05, z), _mat_line)
			z += 4.0
	for z in ROAD_ZS:
		_add_box(self, Vector3(length, 0.04, ROAD_WIDTH), Vector3(0, 0.02, z), _mat_asphalt)
		var x := -EXTENT + 2.0
		while x < EXTENT:
			_add_box(self, Vector3(1.6, 0.02, 0.16), Vector3(x, 0.05, z), _mat_line)
			x += 4.0


func _build_sidewalks() -> void:
	var length := EXTENT * 2.0
	var offset := ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH * 0.5
	for x in ROAD_XS:
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(SIDEWALK_WIDTH, 0.08, length), Vector3(x + side * offset, 0.04, 0), _mat_sidewalk)
	for z in ROAD_ZS:
		for side in [-1.0, 1.0]:
			_add_box(self, Vector3(length, 0.08, SIDEWALK_WIDTH), Vector3(0, 0.04, z + side * offset), _mat_sidewalk)


func _build_buildings() -> void:
	# Block interior bounds: road centre +/- (half road + sidewalk).
	var inner := ROAD_WIDTH * 0.5 + SIDEWALK_WIDTH  # 6.1
	var road := absf(ROAD_XS[0])  # 18.0
	var central_lo := road - inner  # 11.9
	var outer_lo := EXTENT
	var outer_hi := road + inner  # 24.1
	# Cell centres and half-extents for the 3x3 grid of blocks.
	var cell_centres: Array[float] = [
		-(outer_lo + outer_hi) * 0.5, 0.0, (outer_lo + outer_hi) * 0.5
	]
	var cell_half: Array[float] = [
		(outer_lo - outer_hi) * 0.5, central_lo, (outer_lo - outer_hi) * 0.5
	]
	var heights: Array[float] = [9.0, 13.0, 11.0, 15.0, 8.0, 12.0, 10.0, 14.0, 9.5, 12.5]
	var idx := 0
	for ix in 3:
		for iz in 3:
			var cx: float = cell_centres[ix]
			var cz: float = cell_centres[iz]
			var hx: float = cell_half[ix]
			var hz: float = cell_half[iz]
			if ix == 1 and iz == 1:
				# Central block: four medium towers around a small plaza.
				for sx in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						var pos := Vector3(cx + sx * 5.6, 0, cz + sz * 5.6)
						var h: float = heights[idx % heights.size()]
						idx += 1
						_add_building(pos, Vector3(8.2, h, 8.2), _building_mats[idx % _building_mats.size()])
			else:
				# Outer blocks: two buildings each, oriented along the longer axis.
				var long_x := hx > hz
				for s in [-1.0, 1.0]:
					var pos: Vector3
					var size: Vector3
					if long_x:
						pos = Vector3(cx, 0, cz + s * (hz * 0.48))
						size = Vector3(min(hx * 1.5, 11.0), 0.0, min(hz * 0.78, 7.5))
					else:
						pos = Vector3(cx + s * (hx * 0.48), 0, cz)
						size = Vector3(min(hx * 0.78, 7.5), 0.0, min(hz * 1.5, 11.0))
					var h: float = heights[idx % heights.size()]
					idx += 1
					size.y = h
					_add_building(pos, size, _building_mats[idx % _building_mats.size()])


func _add_building(pos: Vector3, size: Vector3, mat: Material) -> void:
	var center := pos + Vector3(0, size.y * 0.5, 0)
	_add_box(self, size, center, mat, true, "Building")
	# Roof cap for a bit of silhouette variety.
	_add_box(self, Vector3(size.x + 0.4, 0.5, size.z + 0.4), Vector3(pos.x, size.y + 0.25, pos.z), _roof_mat)
	# A few simple window strips on the two street-facing sides.
	var window_mat := _mat(Color(0.20, 0.30, 0.40), 0.25)
	window_mat.emission_enabled = true
	window_mat.emission = Color(0.25, 0.35, 0.45)
	window_mat.emission_energy_multiplier = 0.35
	var floors := int(size.y / 3.0)
	for f in range(1, floors):
		var y := f * 3.0 - 0.8
		_add_box(self, Vector3(size.x * 0.7, 0.9, 0.08), Vector3(pos.x, y, pos.z - size.z * 0.5 - 0.05), window_mat)
		_add_box(self, Vector3(size.x * 0.7, 0.9, 0.08), Vector3(pos.x, y, pos.z + size.z * 0.5 + 0.05), window_mat)
	buildings.append({"pos": pos, "size": size})


func _build_props() -> void:
	# Trees along the central sidewalk loop (kept clear of the mission path).
	var tree_spots: Array[Vector2] = [
		Vector2(13.2, -6.0), Vector2(13.2, 6.0),
		Vector2(-13.2, 6.0), Vector2(-13.2, 13.2),
		Vector2(6.0, 13.2), Vector2(-6.0, 13.2),
		Vector2(6.0, -13.2), Vector2(-6.0, -13.2),
	]
	for spot in tree_spots:
		_add_tree(Vector3(spot.x, 0, spot.y))
	# Street lamps at the sidewalk corners.
	var lamp_spots: Array[Vector2] = [
		Vector2(13.2, -13.2), Vector2(13.2, 13.2),
		Vector2(-13.2, 13.2), Vector2(-13.2, -13.2),
		Vector2(24.0, -13.2), Vector2(-24.0, 13.2),
	]
	for spot in lamp_spots:
		_add_lamp(Vector3(spot.x, 0, spot.y))


func _add_tree(pos: Vector3) -> void:
	var trunk := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.18
	cyl.bottom_radius = 0.24
	cyl.height = 2.0
	trunk.mesh = cyl
	trunk.material_override = _mat_trunk
	trunk.position = pos + Vector3(0, 1.0, 0)
	add_child(trunk)
	var crown := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.15
	sphere.height = 2.2
	crown.mesh = sphere
	crown.material_override = _mat_leaves
	crown.position = pos + Vector3(0, 2.9, 0)
	add_child(crown)
	# Trunk collision so the player cannot walk through it.
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0, 1.0, 0)
	var shape := CollisionShape3D.new()
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = 0.3
	cyl_shape.height = 2.0
	shape.shape = cyl_shape
	body.add_child(shape)
	add_child(body)


func _add_lamp(pos: Vector3) -> void:
	var pole := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.12
	cyl.height = 4.5
	pole.mesh = cyl
	pole.material_override = _mat_lamp
	pole.position = pos + Vector3(0, 2.25, 0)
	add_child(pole)
	var bulb := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	bulb.mesh = sphere
	bulb.material_override = _mat_lamp_glow
	bulb.position = pos + Vector3(0, 4.6, 0)
	add_child(bulb)


## Returns a list of road-loop waypoints (lane centres) used by traffic cars.
func get_traffic_loop() -> Array[Vector3]:
	var lane := ROAD_XS[0] + LANE_OFFSET  # -16.2
	var far := EXTENT - 6.0  # 36.0
	return [
		Vector3(lane, 0, -far),
		Vector3(lane, 0, -lane),
		Vector3(-lane, 0, -lane),
		Vector3(-lane, 0, lane),
		Vector3(lane, 0, lane),
		Vector3(lane, 0, -far),
	]


## Sidewalk loop around the central block, used by pedestrians.
func get_pedestrian_loop() -> Array[Vector3]:
	var s := 13.2
	return [
		Vector3(s, 0, -s), Vector3(s, 0, s),
		Vector3(-s, 0, s), Vector3(-s, 0, -s),
	]
