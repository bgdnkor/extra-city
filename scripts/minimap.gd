extends Control
class_name Minimap
## North-up minimap drawn with CanvasItem primitives. Shows roads, buildings,
## the active mission markers, the player and the car.

var world: CityWorld
var player_pos := Vector3.ZERO
var car_pos := Vector3.ZERO
var marker_a := Vector3.ZERO
var marker_b := Vector3.ZERO
var show_a := true
var show_b := false
var in_car := false

const WORLD_HALF := 44.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _to_map(p: Vector3) -> Vector2:
	var u := (p.x + WORLD_HALF) / (WORLD_HALF * 2.0)
	var v := (p.z + WORLD_HALF) / (WORLD_HALF * 2.0)
	return Vector2(u * size.x, v * size.y)


func _draw() -> void:
	# Panel background.
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.10, 0.12, 0.82)
	sb.set_corner_radius_all(10)
	sb.set_border_width_all(2)
	sb.border_color = Color(1, 1, 1, 0.25)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))
	if world == null:
		return
	var scale_x := size.x / (WORLD_HALF * 2.0)
	var scale_y := size.y / (WORLD_HALF * 2.0)
	# Roads.
	var road_col := Color(0.36, 0.38, 0.42, 0.95)
	for x in CityWorld.ROAD_XS:
		var p0 := _to_map(Vector3(x - CityWorld.ROAD_WIDTH * 0.5, 0, -WORLD_HALF))
		var p1 := _to_map(Vector3(x + CityWorld.ROAD_WIDTH * 0.5, 0, WORLD_HALF))
		draw_rect(Rect2(p0, p1 - p0), road_col)
	for z in CityWorld.ROAD_ZS:
		var p0 := _to_map(Vector3(-WORLD_HALF, 0, z - CityWorld.ROAD_WIDTH * 0.5))
		var p1 := _to_map(Vector3(WORLD_HALF, 0, z + CityWorld.ROAD_WIDTH * 0.5))
		draw_rect(Rect2(p0, p1 - p0), road_col)
	# Buildings.
	for b in world.buildings:
		var pos: Vector3 = b["pos"]
		var sz: Vector3 = b["size"]
		var tl := _to_map(Vector3(pos.x - sz.x * 0.5, 0, pos.z - sz.z * 0.5))
		var br := _to_map(Vector3(pos.x + sz.x * 0.5, 0, pos.z + sz.z * 0.5))
		draw_rect(Rect2(tl, br - tl), Color(0.55, 0.58, 0.62, 0.55))
	# Markers.
	if show_a:
		draw_circle(_to_map(marker_a), 5.0, Color(0.20, 0.90, 1.0))
	if show_b:
		draw_circle(_to_map(marker_b), 5.0, Color(1.0, 0.80, 0.20))
	# Car (orange square) and player (white dot).
	var cp := _to_map(car_pos)
	draw_rect(Rect2(cp - Vector2(4, 4), Vector2(8, 8)), Color(1.0, 0.45, 0.20))
	if not in_car:
		draw_circle(_to_map(player_pos), 4.0, Color(1, 1, 1))
		draw_arc(_to_map(player_pos), 6.0, 0.0, TAU, 16, Color(1, 1, 1, 0.5), 1.5)
