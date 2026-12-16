extends SceneTree
## Headless logic smoke test for Extra City.
## Run with:
##   godot --headless --path bounties/city-game --script res://tests/test_logic.gd

var _failed := false


func _check(condition: bool, message: String) -> void:
	if condition:
		print("  PASS: ", message)
	else:
		_failed = true
		print("  FAIL: ", message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	print("== Extra City logic tests ==")

	# --- Mission state machine ---
	var mission := DeliveryMission.new()
	root.add_child(mission)
	_check(mission.state == DeliveryMission.State.PICKUP, "mission starts in PICKUP")
	_check(mission.time_left == DeliveryMission.TIME_LIMIT, "timer starts at TIME_LIMIT")

	mission.update(1.0, Vector3(0, 0, 0))
	_check(mission.state == DeliveryMission.State.PICKUP, "stays PICKUP away from marker A")

	mission.update(0.1, mission.marker_a_pos)
	_check(mission.state == DeliveryMission.State.DELIVER, "reaching marker A switches to DELIVER")
	_check(mission.has_package, "package is picked up")

	mission.update(0.1, mission.marker_b_pos)
	_check(mission.state == DeliveryMission.State.SUCCESS, "reaching marker B succeeds")

	mission.reset()
	_check(mission.state == DeliveryMission.State.PICKUP, "reset returns to PICKUP")
	_check(not mission.has_package, "reset clears package")
	_check(mission.time_left == DeliveryMission.TIME_LIMIT, "reset restores timer")

	# Fail path: run out of time far from any marker.
	mission.update(DeliveryMission.TIME_LIMIT + 1.0, Vector3(100, 0, 100))
	_check(mission.state == DeliveryMission.State.FAIL, "timer expiry fails the mission")

	# --- World generation ---
	var world := CityWorld.new()
	root.add_child(world)
	_check(world.buildings.size() >= 16, "city generates at least 16 buildings")
	var positive_sizes := true
	for b in world.buildings:
		var sz: Vector3 = b["size"]
		if sz.x <= 0.0 or sz.y <= 0.0 or sz.z <= 0.0:
			positive_sizes = false
	_check(positive_sizes, "all building footprints are positive")
	var traffic_loop := world.get_traffic_loop()
	_check(traffic_loop.size() >= 4, "traffic loop has waypoints")
	var ped_loop := world.get_pedestrian_loop()
	_check(ped_loop.size() == 4, "pedestrian loop is a closed rectangle")

	# --- Player / car setup ---
	var player := PlayerCharacter.new()
	root.add_child(player)
	_check(player.get_child_count() >= 2, "player has collision + model")
	var car := VehicleCar.new()
	root.add_child(car)
	car.teleport(Vector3(0, 0, 0), 0.0)
	_check(car.global_position == Vector3.ZERO, "car teleport works")
	car.active = true
	car.throttle = 1.0
	car._physics_process(0.5)
	_check(car.speed > 0.0, "car accelerates with throttle")

	print("== RESULT: ", "FAIL" if _failed else "ALL PASS", " ==")
	quit(1 if _failed else 0)
