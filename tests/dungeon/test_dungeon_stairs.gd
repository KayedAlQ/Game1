extends GutTest
## M08 playtest: "can't go down the stairs" — Humaid must walk both ways on every flight.

const SECTION := preload("res://scenes/dungeon/layer_1/section_a.tscn")


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false


func after_each() -> void:
	SceneRouter.navigate = true
	GameState.reset()


func _walk(start: Vector3, input: Vector2, frames: int) -> Vector3:
	var s: Node = SECTION.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	for e: FieldEnemy in s.enemies():
		e.set_target(null)
	var h: HumaidController = s.humaid()
	h.global_position = start
	await wait_physics_frames(20)
	h.set_move_input(input)
	await wait_physics_frames(frames)
	h.clear_move_input()
	return h.global_position


func test_down_the_ledge_stairs() -> void:
	var p: Vector3 = await _walk(Vector3(0, 0.05, -16), Vector2(0, 1), 300) # north = down
	assert_lt(p.y, -2.5, "reached the bottom")
	assert_lt(p.z, -24.0)


func test_down_the_west_stairs() -> void:
	var p: Vector3 = await _walk(Vector3(-24, 0.05, -20), Vector2(0, 1), 300)
	assert_lt(p.y, -2.5)


func test_up_the_west_stairs() -> void:
	var p: Vector3 = await _walk(Vector3(-24, -2.95, -33), Vector2(0, -1), 300) # south = up
	assert_gt(p.y, -0.3)
	assert_gt(p.z, -23.0)
