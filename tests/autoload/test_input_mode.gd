extends GutTest
## InputMode: a stack of modes; exploration controls only work in EXPLORE (M03 review #7).

const HUMAID: PackedScene = preload("res://scenes/player/humaid.tscn")


func after_each() -> void:
	InputMode.reset()
	Input.action_release("move_forward")


func test_stack_push_release() -> void:
	assert_eq(InputMode.current(), InputMode.EXPLORE)
	var b: int = InputMode.push(InputMode.BATTLE)
	var m: int = InputMode.push(InputMode.MENU)
	assert_eq(InputMode.current(), InputMode.MENU)
	InputMode.release(m)
	assert_eq(InputMode.current(), InputMode.BATTLE)
	InputMode.release(b)
	assert_eq(InputMode.current(), InputMode.EXPLORE)


func test_out_of_order_release_never_strands_a_mode() -> void:
	# Review #7 (reproduced by Codex): BATTLE → MENU → release BATTLE → release MENU left BATTLE active.
	var b: int = InputMode.push(InputMode.BATTLE)
	var m: int = InputMode.push(InputMode.MENU)
	InputMode.release(b)
	assert_eq(InputMode.current(), InputMode.MENU, "menu still on top")
	InputMode.release(m)
	assert_eq(InputMode.current(), InputMode.EXPLORE, "exploration restored")


func test_release_is_idempotent() -> void:
	var b: int = InputMode.push(InputMode.BATTLE)
	InputMode.release(b)
	InputMode.release(b)
	assert_eq(InputMode.current(), InputMode.EXPLORE)


func test_humaid_ignores_movement_outside_explore() -> void:
	var world := Node3D.new()
	add_child_autofree(world)
	var floor := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(50, 1, 50)
	cs.shape = box
	floor.add_child(cs)
	floor.position = Vector3(0, -0.5, 0)
	world.add_child(floor)
	var h := HUMAID.instantiate() as HumaidController
	h.position = Vector3(0, 0.02, 0)
	world.add_child(h)
	await wait_physics_frames(3)
	var tok: int = InputMode.push(InputMode.BATTLE)
	Input.action_press("move_forward")
	await wait_physics_frames(20)
	assert_almost_eq(h.global_position.z, 0.0, 0.01, "no movement while in battle mode")
	InputMode.release(tok)
	await wait_physics_frames(20)
	assert_lt(h.global_position.z, -0.1, "moves again in explore mode")
