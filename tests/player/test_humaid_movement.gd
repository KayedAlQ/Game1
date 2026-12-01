extends GutTest
## HumaidController on a code-built test world: walk, stop, run, step-up, steep ramp, disabled input, facing.

const HUMAID: PackedScene = preload("res://scenes/player/humaid.tscn")

var world: Node3D
var humaid: HumaidController


func before_each() -> void:
	world = Node3D.new()
	add_child_autofree(world)
	_static_box(Vector3(0, -0.5, 0), Vector3(200, 1, 200), Vector3.ZERO) # floor, top at y=0
	humaid = HUMAID.instantiate() as HumaidController
	humaid.position = Vector3(0, 0.02, 0)
	world.add_child(humaid)


func _static_box(pos: Vector3, size: Vector3, rot: Vector3) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	body.position = pos
	body.rotation = rot
	world.add_child(body)


func _hspeed() -> float:
	return Vector2(humaid.velocity.x, humaid.velocity.z).length()


func test_forward_moves_toward_minus_z() -> void:
	await wait_physics_frames(3)
	var start: Vector3 = humaid.position
	humaid.set_move_input(Vector2(0, 1))
	await wait_physics_frames(30)
	assert_lt(humaid.position.z, start.z - 1.0, "moved toward -Z")
	assert_true(humaid.is_on_floor(), "on floor")
	assert_almost_eq(_hspeed(), Locomotion.WALK_SPEED, 0.3, "walk speed")


func test_release_stops() -> void:
	humaid.set_move_input(Vector2(0, 1))
	await wait_physics_frames(30)
	humaid.clear_move_input()
	await wait_physics_frames(30)
	assert_lt(_hspeed(), 0.05, "stopped")


func test_run_is_faster_than_walk() -> void:
	await wait_physics_frames(3)
	var start: float = humaid.position.z
	humaid.set_move_input(Vector2(0, 1), false)
	await wait_physics_frames(60)
	var walked: float = start - humaid.position.z
	humaid.clear_move_input()
	humaid.position = Vector3(0, 0.02, 0)
	humaid.velocity = Vector3.ZERO
	await wait_physics_frames(3)
	start = humaid.position.z
	humaid.set_move_input(Vector2(0, 1), true)
	await wait_physics_frames(60)
	var ran: float = start - humaid.position.z
	assert_gt(ran, walked * 1.3, "run covers more ground")


func test_climbs_step() -> void:
	_static_box(Vector3(0, 0.1, -3), Vector3(6, 0.2, 4), Vector3.ZERO) # top at y=0.2, front edge z=-1
	await wait_physics_frames(3)
	humaid.set_move_input(Vector2(0, 1))
	await wait_physics_frames(90)
	assert_almost_eq(humaid.position.y, 0.2, 0.05, "standing on step")
	assert_lt(humaid.position.z, -1.5, "got past the edge")


func test_cannot_climb_steep_ramp() -> void:
	# 55 degree slab rising toward -Z, low end near z=-1.
	var a: float = deg_to_rad(55.0)
	_static_box(Vector3(0, 2.0 * sin(a), -1.0 - 2.0 * cos(a)), Vector3(6, 0.3, 4), Vector3(a, 0, 0))
	await wait_physics_frames(3)
	humaid.set_move_input(Vector2(0, 1))
	await wait_physics_frames(60)
	assert_lt(humaid.position.y, 0.5, "did not climb the steep ramp")


func test_input_disabled_does_not_move() -> void:
	humaid.input_enabled = false
	humaid.set_move_input(Vector2(0, 1))
	await wait_physics_frames(30)
	assert_almost_eq(humaid.position.z, 0.0, 0.01, "no movement")


func test_visual_faces_movement_direction() -> void:
	humaid.set_move_input(Vector2(1, 0))
	await wait_physics_frames(60)
	var visual: Node3D = humaid.get_node("Visual")
	assert_almost_eq(visual.rotation.y, -PI / 2.0, 0.1, "faces +X")
	assert_gt(humaid.position.x, 1.0, "moved +X")


# --- M03 Codex review regressions ---

func test_partial_stick_through_real_actions_moves() -> void:
	# Review #6: deadzone was applied twice (get_vector + Locomotion); 0.25 strength did nothing.
	Input.action_press("move_forward", 0.25)
	await wait_physics_frames(30)
	Input.action_release("move_forward")
	assert_lt(humaid.global_position.z, -0.05, "a light stick push walks slowly")


func test_constant_speed_on_slopes_enabled() -> void:
	# Review #2.
	assert_true(humaid.floor_constant_speed)


func test_no_lift_under_low_ceiling() -> void:
	# 0.2 m step 1 m ahead, with a ceiling whose underside (1.85 m) leaves no headroom once lifted.
	_static_box(Vector3(0, 0.1, -2.0), Vector3(3, 0.2, 2), Vector3.ZERO)
	_static_box(Vector3(0, 2.35, -2.0), Vector3(3, 1.0, 3), Vector3.ZERO)
	humaid.set_move_input(Vector2(0, 1))
	await wait_physics_frames(90)
	assert_lt(humaid.global_position.y, 0.1, "stays down: no room above the step")
	assert_true(humaid.is_on_floor())


func test_thin_lip_never_leaves_him_floating() -> void:
	# Review #1: a 0.2 m tall, 5 cm thin lip. Whatever happens, he must end up grounded.
	_static_box(Vector3(0, 0.1, -1.0), Vector3(3, 0.2, 0.05), Vector3.ZERO)
	humaid.set_move_input(Vector2(0, 1))
	for i in 120:
		await wait_physics_frames(1)
	await wait_physics_frames(10)
	assert_true(humaid.is_on_floor(), "grounded")
	assert_lt(humaid.global_position.y, 0.25)


func test_walks_off_a_ledge_and_lands() -> void:
	_static_box(Vector3(0, 0.4, 0), Vector3(3, 0.8, 3), Vector3.ZERO) # platform under him
	humaid.global_position = Vector3(0, 0.82, 0)
	await wait_physics_frames(5)
	humaid.set_move_input(Vector2(0, 1))
	await wait_physics_frames(90)
	humaid.clear_move_input()
	await wait_physics_frames(10)
	assert_almost_eq(humaid.global_position.y, 0.0, 0.05, "landed on the floor below")
	assert_true(humaid.is_on_floor())
