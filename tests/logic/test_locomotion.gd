extends GutTest
## Locomotion: input → world direction, speed curve, turning. Pure logic, no nodes.


func _approx_vec(a: Vector3, b: Vector3, msg: String = "") -> void:
	assert_almost_eq(a.x, b.x, 0.001, msg + " x")
	assert_almost_eq(a.y, b.y, 0.001, msg + " y")
	assert_almost_eq(a.z, b.z, 0.001, msg + " z")


func test_deadzone_gives_zero() -> void:
	_approx_vec(Locomotion.input_to_direction(Vector2(0.1, 0.05), 0.0), Vector3.ZERO, "inside deadzone")


func test_forward_with_camera_yaw_zero_is_minus_z() -> void:
	_approx_vec(Locomotion.input_to_direction(Vector2(0, 1), 0.0), Vector3(0, 0, -1), "forward")
	_approx_vec(Locomotion.input_to_direction(Vector2(1, 0), 0.0), Vector3(1, 0, 0), "right")


func test_forward_follows_camera_yaw() -> void:
	# Godot: rotating +90° about Y turns -Z toward -X.
	_approx_vec(Locomotion.input_to_direction(Vector2(0, 1), PI / 2.0), Vector3(-1, 0, 0), "forward at yaw 90°")


func test_diagonal_is_not_faster() -> void:
	assert_almost_eq(Locomotion.input_to_direction(Vector2(1, 1), 0.3).length(), 1.0, 0.001)


func test_partial_stick_is_slower_and_rescaled_past_deadzone() -> void:
	var half: float = Locomotion.input_to_direction(Vector2(0, 0.575), 0.0).length()
	assert_almost_eq(half, 0.5, 0.01, "0.575 raw → 0.5 after deadzone rescale")


func test_target_speed_walk_and_run() -> void:
	assert_almost_eq(Locomotion.target_speed(1.0, false), Locomotion.WALK_SPEED, 0.001)
	assert_almost_eq(Locomotion.target_speed(1.0, true), Locomotion.RUN_SPEED, 0.001)
	assert_almost_eq(Locomotion.target_speed(0.5, false), Locomotion.WALK_SPEED * 0.5, 0.001)
	assert_gt(Locomotion.RUN_SPEED, Locomotion.WALK_SPEED)


func test_accelerates_to_walk_speed_quickly_but_not_instantly() -> void:
	var v := Vector3.ZERO
	var target := Vector3(0, 0, -Locomotion.WALK_SPEED)
	v = Locomotion.step_velocity(v, target, 1.0 / 60.0)
	assert_lt(v.length(), Locomotion.WALK_SPEED, "not instant")
	for i in 30: # half a second
		v = Locomotion.step_velocity(v, target, 1.0 / 60.0)
	_approx_vec(v, target, "reached walk speed within 0.5 s")


func test_decelerates_to_stop() -> void:
	var v := Vector3(0, 0, -Locomotion.RUN_SPEED)
	for i in 30:
		v = Locomotion.step_velocity(v, Vector3.ZERO, 1.0 / 60.0)
	_approx_vec(v, Vector3.ZERO, "stopped within 0.5 s")


func test_step_velocity_ignores_vertical() -> void:
	var v: Vector3 = Locomotion.step_velocity(Vector3(0, 5, 0), Vector3(1, 0, 0), 1.0 / 60.0)
	assert_almost_eq(v.y, 0.0, 0.0001, "horizontal only; gravity is the controller's job")


func test_turn_toward_rotates_smoothly_and_settles() -> void:
	var yaw: float = 0.0
	var dir := Vector3(1, 0, 0) # facing +X means yaw = -90° (model faces -Z at yaw 0)
	yaw = Locomotion.turn_toward(yaw, dir, 1.0 / 60.0)
	assert_gt(absf(yaw), 0.0, "started turning")
	assert_lt(absf(yaw), PI / 2.0, "not instant")
	for i in 60:
		yaw = Locomotion.turn_toward(yaw, dir, 1.0 / 60.0)
	assert_almost_eq(wrapf(yaw, -PI, PI), -PI / 2.0, 0.01, "faces +X")


func test_turn_toward_zero_dir_keeps_yaw() -> void:
	assert_almost_eq(Locomotion.turn_toward(1.2, Vector3.ZERO, 1.0 / 60.0), 1.2, 0.0001)
