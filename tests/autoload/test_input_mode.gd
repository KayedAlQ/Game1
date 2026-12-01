extends GutTest
## InputMode: a stack of modes; exploration controls only work in EXPLORE (M03 review #7).

const HUMAID: PackedScene = preload("res://scenes/player/humaid.tscn")


func after_each() -> void:
	InputMode.reset()
	Input.action_release("move_forward")


func test_stack_push_pop() -> void:
	assert_eq(InputMode.current(), InputMode.EXPLORE)
	InputMode.push(InputMode.BATTLE)
	InputMode.push(InputMode.MENU)
	assert_eq(InputMode.current(), InputMode.MENU)
	InputMode.pop(InputMode.MENU)
	assert_eq(InputMode.current(), InputMode.BATTLE)
	InputMode.pop(InputMode.BATTLE)
	assert_eq(InputMode.current(), InputMode.EXPLORE)


func test_pop_of_wrong_mode_is_ignored() -> void:
	InputMode.push(InputMode.BATTLE)
	InputMode.pop(InputMode.MENU) # not on top: ignored with a warning
	assert_eq(InputMode.current(), InputMode.BATTLE)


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
	InputMode.push(InputMode.BATTLE)
	Input.action_press("move_forward")
	await wait_physics_frames(20)
	assert_almost_eq(h.global_position.z, 0.0, 0.01, "no movement while in battle mode")
	InputMode.pop(InputMode.BATTLE)
	await wait_physics_frames(20)
	assert_lt(h.global_position.z, -0.1, "moves again in explore mode")
