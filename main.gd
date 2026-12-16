extends Node3D
## Entry point for "Extra City" — a small original open-world driving/walking
## prototype. Builds the city, spawns the player, car, pedestrians, traffic,
## mission and HUD, and wires touch / keyboard / demo-autopilot input.

const SPAWN_POS := Vector3(-13.2, 0.05, -14.0)
const CAR_START_POS := Vector3(-16.2, 0.0, -8.0)
const CAR_START_YAW := PI  # facing +Z along the road

var world: CityWorld
var player: PlayerCharacter
var car: VehicleCar
var cam: CameraRig
var mission: DeliveryMission
var ui: GameUI
var pedestrians: Array[Pedestrian] = []
var traffic: Array[TrafficCar] = []

var in_car := false
var paused := false
var ended := false

var _use_requested := false
var _e_prev := false
var _esc_prev := false
var _restart_lock := 0.0

# Demo autopilot (used for the gameplay recording).
var _demo := false
var _demo_time := 0.0
var _demo_phase := 0
var _demo_wp := 0
var _demo_end_timer := 0.0
var _demo_route: Array[Vector3] = []

# Benchmark mode (used to measure FPS / draw calls).
var _bench := false
var _bench_time := 0.0
var _bench_frames := 0


func _ready() -> void:
	var args := OS.get_cmdline_args() + OS.get_cmdline_user_args()
	_demo = "--demo" in args
	_bench = "--bench" in args
	_build_environment()

	world = CityWorld.new()
	world.name = "City"
	add_child(world)

	mission = DeliveryMission.new()
	mission.name = "Mission"
	add_child(mission)
	mission.state_changed.connect(_on_mission_state)

	player = PlayerCharacter.new()
	player.name = "Player"
	player.position = SPAWN_POS
	add_child(player)

	car = VehicleCar.new()
	car.name = "PlayerCar"
	add_child(car)
	car.teleport(CAR_START_POS, CAR_START_YAW)

	cam = CameraRig.new()
	cam.name = "CameraRig"
	add_child(cam)
	cam.target = player
	cam.yaw = PI  # look toward marker A (+Z)
	cam.snap()

	ui = GameUI.new()
	ui.name = "UI"
	add_child(ui)
	ui.minimap.world = world
	ui.pause_pressed.connect(_on_pause_pressed)
	ui.resume_pressed.connect(_on_resume_pressed)
	ui.restart_pressed.connect(_restart)
	ui.use_pressed.connect(func(): _use_requested = true)
	ui.camera_drag.connect(_on_camera_drag)
	ui.set_driving(false)

	_spawn_pedestrians()
	_spawn_traffic()
	if _demo:
		_setup_demo()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.22, 0.42, 0.72)
	sky_mat.sky_horizon_color = Color(0.74, 0.83, 0.92)
	sky_mat.ground_bottom_color = Color(0.20, 0.25, 0.22)
	sky_mat.ground_horizon_color = Color(0.74, 0.83, 0.92)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.74, 0.82, 0.90)
	env.fog_density = 0.003
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -35, 0)
	sun.light_energy = 1.15
	sun.light_color = Color(1.0, 0.96, 0.88)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 55.0
	add_child(sun)


func _spawn_pedestrians() -> void:
	var loop := world.get_pedestrian_loop()
	var shirts: Array[Color] = [
		Color(0.75, 0.28, 0.28), Color(0.28, 0.45, 0.75),
		Color(0.78, 0.62, 0.22), Color(0.35, 0.62, 0.40),
		Color(0.62, 0.36, 0.68),
	]
	for i in 5:
		var ped := Pedestrian.new()
		add_child(ped)
		ped.setup(loop, i % loop.size(), fmod(0.15 + i * 0.19, 1.0), shirts[i % shirts.size()])
		pedestrians.append(ped)


func _spawn_traffic() -> void:
	var loop := world.get_traffic_loop()
	var colors: Array[Color] = [
		Color(0.22, 0.42, 0.72), Color(0.82, 0.72, 0.22),
		Color(0.80, 0.80, 0.82), Color(0.28, 0.58, 0.36),
	]
	for i in 4:
		var t := TrafficCar.new()
		add_child(t)
		t.setup(loop, i % 5, 0.25 + i * 0.12, colors[i % colors.size()])
		traffic.append(t)


func _setup_demo() -> void:
	_demo_time = 0.0
	_demo_phase = 0
	_demo_wp = 0
	_demo_end_timer = 0.0
	# Four laps around the ring road, then pull up near marker B and walk in.
	_demo_route = [
		Vector3(-16.2, 0, 16.2), Vector3(16.2, 0, 16.2),
		Vector3(16.2, 0, -16.2), Vector3(-16.2, 0, -16.2),
		Vector3(-16.2, 0, 16.2), Vector3(16.2, 0, 16.2),
		Vector3(16.2, 0, -16.2), Vector3(-16.2, 0, -16.2),
		Vector3(-16.2, 0, 16.2), Vector3(16.2, 0, 16.2),
		Vector3(16.2, 0, -16.2), Vector3(-16.2, 0, -16.2),
		Vector3(-16.2, 0, 16.2), Vector3(16.2, 0, 16.2),
		Vector3(16.2, 0, -16.2), Vector3(-16.2, 0, -16.2),
		Vector3(-16.2, 0, 16.2), Vector3(6.0, 0, 16.2),
	]


func _process(delta: float) -> void:
	if _restart_lock > 0.0:
		_restart_lock -= delta
	if _bench:
		_bench_time += delta
		_bench_frames += 1
		if _bench_time >= 10.0:
			print("BENCH fps=%.1f draw_calls=%d primitives=%d" % [
				_bench_frames / _bench_time,
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
			])
			get_tree().quit()
			return

	if ended:
		if _demo:
			_demo_end_timer += delta
			if _demo_end_timer >= 6.0:
				get_tree().quit()
		return
	if paused:
		return

	if _demo:
		_demo_update(delta)
	else:
		_update_input(delta)

	# Mission progress uses the player when on foot, the car when driving.
	var carrier_pos := car.global_position if in_car else player.global_position
	mission.update(delta, carrier_pos)
	if ended:
		return

	# Update obstacle lists for pedestrians and ambient traffic.
	var base_obstacles: Array[Vector3] = [player.global_position, car.global_position]
	for p in pedestrians:
		p.obstacles = base_obstacles
	var traffic_obstacles: Array[Vector3] = base_obstacles.duplicate()
	for t in traffic:
		traffic_obstacles.append(t.global_position)
	for t in traffic:
		t.obstacles = traffic_obstacles

	player.camera_yaw = cam.yaw

	# HUD + minimap.
	var status := "ON FOOT"
	if in_car:
		status = "DRIVING  %d km/h" % int(absf(car.speed) * 3.6)
	ui.update_hud(mission.status_text(), mission.time_left, status)
	ui.minimap.player_pos = player.global_position
	ui.minimap.car_pos = car.global_position
	ui.minimap.marker_a = mission.marker_a_pos
	ui.minimap.marker_b = mission.marker_b_pos
	ui.minimap.show_a = mission.state == DeliveryMission.State.PICKUP
	ui.minimap.show_b = mission.state == DeliveryMission.State.DELIVER
	ui.minimap.in_car = in_car
	ui.minimap.queue_redraw()


func _update_input(_delta: float) -> void:
	var joy := ui.joystick.value
	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y += 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y -= 1.0
	if kb.length() > 0.01:
		kb = kb.normalized()
	var move := kb if kb.length() > 0.01 else joy
	var gas := ui.gas_button.is_down() or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
	var brake := ui.brake_button.is_down() or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_SPACE)
	var run := ui.run_button.is_down() or Input.is_key_pressed(KEY_SHIFT)

	if not in_car:
		player.move_input = move
		player.run_pressed = run
	else:
		# Joystick up/down also drives, so the game is playable one-handed.
		if joy.y > 0.35:
			gas = true
		elif joy.y < -0.35:
			brake = true
		car.steer = move.x
		if gas:
			car.throttle = 1.0
			car.brake = false
		elif brake:
			if car.speed > 0.5:
				car.throttle = 0.0
				car.brake = true
			else:
				car.throttle = -1.0
				car.brake = false
		else:
			car.throttle = 0.0
			car.brake = false

	# Interact (E key or USE button).
	var e_now := Input.is_key_pressed(KEY_E)
	if _use_requested or (e_now and not _e_prev):
		_use_requested = false
		_try_toggle_car()
	_e_prev = e_now

	# Pause (Esc).
	var esc_now := Input.is_key_pressed(KEY_ESCAPE)
	if esc_now and not _esc_prev:
		_toggle_pause()
	_esc_prev = esc_now


func _try_toggle_car() -> void:
	if ended or paused:
		return
	if not in_car:
		var d := Vector2(player.global_position.x - car.global_position.x,
			player.global_position.z - car.global_position.z).length()
		if d <= 3.2:
			in_car = true
			player.active = false
			player.visible = false
			player.move_input = Vector2.ZERO
			car.active = true
			car.driver = player
			cam.target = car
			cam.chase_mode = true
			cam.focus_height = 1.4
			cam.distance = 8.2
			cam.yaw = car.rotation.y
			cam.snap()
			ui.set_driving(true)
	else:
		in_car = false
		car.active = false
		car.throttle = 0.0
		car.steer = 0.0
		car.brake = false
		car.driver = null
		# Step out on the left side of the car.
		var left := -car.global_transform.basis.x
		var exit_pos := car.global_position + left * 2.2
		exit_pos.y = 0.08
		player.teleport(exit_pos)
		player.visible = true
		player.active = true
		cam.target = player
		cam.chase_mode = false
		cam.focus_height = 1.5
		cam.distance = 6.5
		cam.yaw = car.rotation.y
		cam.snap()
		ui.set_driving(false)


func _on_camera_drag(relative: Vector2) -> void:
	if in_car or paused or ended:
		return
	cam.rotate_by(relative.x * 0.006, relative.y * 0.004)


func _on_pause_pressed() -> void:
	_toggle_pause()


func _on_resume_pressed() -> void:
	if paused:
		_toggle_pause()


func _toggle_pause() -> void:
	if ended:
		return
	paused = not paused
	ui.show_pause(paused)
	_set_simulation_active(not paused)
	if paused:
		ui.joystick._release()


func _set_simulation_active(active: bool) -> void:
	player.active = active and not in_car
	car.active = active and in_car
	for p in pedestrians:
		p.set_process(active)
	for t in traffic:
		t.set_process(active)


func _restart() -> void:
	if _restart_lock > 0.0:
		return
	_restart_lock = 0.25
	paused = false
	ended = false
	in_car = false
	ui.show_pause(false)
	ui.hide_end()
	player.teleport(SPAWN_POS)
	player.visible = true
	player.active = true
	player.move_input = Vector2.ZERO
	player.run_pressed = false
	car.teleport(CAR_START_POS, CAR_START_YAW)
	car.active = false
	car.driver = null
	cam.target = player
	cam.chase_mode = false
	cam.focus_height = 1.5
	cam.distance = 6.5
	cam.yaw = PI
	cam.snap()
	mission.reset()
	ui.set_driving(false)
	ui.joystick._release()
	_set_simulation_active(true)
	_demo_time = 0.0
	_demo_phase = 0
	_demo_wp = 0
	_demo_end_timer = 0.0
	if _demo:
		_setup_demo()


func _on_mission_state(state: int) -> void:
	if state == DeliveryMission.State.SUCCESS:
		ended = true
		_set_simulation_active(false)
		ui.show_end(true, mission.time_left)
	elif state == DeliveryMission.State.FAIL:
		ended = true
		_set_simulation_active(false)
		ui.show_end(false, 0.0)


# ---------------------------------------------------------------------------
# Demo autopilot
# ---------------------------------------------------------------------------

func _demo_update(delta: float) -> void:
	_demo_time += delta
	if _demo_phase == 0:
		# Short intro pause, then walk to marker A.
		if _demo_time < 1.5:
			player.move_input = Vector2.ZERO
			return
		_demo_walk_to(mission.marker_a_pos, delta)
		if mission.state == DeliveryMission.State.DELIVER:
			_demo_phase = 1
	elif _demo_phase == 1:
		# Walk to the parked car and get in.
		var to := car.global_position - player.global_position
		to.y = 0.0
		if to.length() <= 2.6:
			player.move_input = Vector2.ZERO
			_try_toggle_car()
			_demo_phase = 2
			_demo_wp = 0
		else:
			_demo_walk_to(car.global_position, delta)
	elif _demo_phase == 2:
		_demo_drive(delta)
		if _demo_wp >= _demo_route.size():
			_demo_phase = 3
	elif _demo_phase == 3:
		# Stop the car, then step out and walk the package to marker B.
		car.throttle = 0.0
		car.steer = 0.0
		car.brake = true
		if absf(car.speed) < 0.25:
			_try_toggle_car()
			_demo_phase = 4
	elif _demo_phase == 4:
		_demo_walk_to(mission.marker_b_pos, delta)


func _demo_walk_to(target: Vector3, delta: float) -> void:
	var to := target - player.global_position
	to.y = 0.0
	if to.length() < 0.15:
		player.move_input = Vector2.ZERO
		return
	var dir := to.normalized()
	var yaw := atan2(-dir.x, -dir.z)
	# Point the character exactly at the target, ease the camera behind them.
	player.camera_yaw = yaw
	cam.yaw = lerp_angle(cam.yaw, yaw, clampf(delta * 4.0, 0.0, 1.0))
	player.move_input = Vector2(0, 1)
	player.run_pressed = false


func _demo_drive(_delta: float) -> void:
	if _demo_wp >= _demo_route.size():
		car.throttle = 0.0
		car.steer = 0.0
		car.brake = true
		return
	var target := _demo_route[_demo_wp]
	var to := target - car.global_position
	to.y = 0.0
	if to.length() < 3.0:
		_demo_wp += 1
		return
	var desired_yaw := atan2(-to.x, -to.z)
	var diff := wrapf(desired_yaw - car.rotation.y, -PI, PI)
	car.steer = clampf(diff * 2.2, -1.0, 1.0)
	var speed_target := 10.0
	if absf(diff) > 0.45:
		speed_target = 5.0
	elif to.length() < 9.0 and absf(diff) > 0.18:
		speed_target = 5.5
	if car.speed < speed_target:
		car.throttle = 1.0
		car.brake = false
	elif car.speed > speed_target + 1.2:
		car.throttle = 0.0
		car.brake = true
	else:
		car.throttle = 0.0
		car.brake = false
