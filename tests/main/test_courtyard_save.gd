extends GutTest
## Save/load in the courtyard: Humaid's position + facing and the crate flag survive a round trip.

const COURTYARD := preload("res://scenes/main/courtyard_test.tscn")
const DIR := "user://test_saves_courtyard"


func before_each() -> void:
	SaveService.save_dir = DIR
	GameState.reset()


func after_each() -> void:
	for f in DirAccess.get_files_at(DIR) if DirAccess.dir_exists_absolute(DIR) else PackedStringArray():
		DirAccess.remove_absolute(DIR + "/" + f)
	DirAccess.remove_absolute(DIR)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	GameState.reset()
	get_tree().paused = false


func test_position_and_crate_flag_round_trip() -> void:
	var scene: Node = COURTYARD.instantiate()
	scene.set(&"auto_route", false)
	add_child_autofree(scene)
	await wait_physics_frames(3)
	var humaid: HumaidController = scene.find_children("*", "HumaidController", true, false)[0]
	humaid.global_position = Vector3(3.0, 0.02, 4.0)
	await wait_physics_frames(3)
	scene.call(&"inspect_crate")
	assert_true(GameState.get_flag(&"courtyard_crate_inspected"))
	assert_eq(SaveService.save(1), OK)
	var saved: Vector3 = humaid.global_position
	humaid.global_position = Vector3(-6.0, 0.02, -2.0)
	GameState.reset()
	assert_eq(SaveService.load(1), OK)
	await wait_physics_frames(2)
	assert_almost_eq(humaid.global_position.distance_to(saved), 0.0, 0.1, "position restored")
	assert_true(GameState.get_flag(&"courtyard_crate_inspected"), "flag restored")
	assert_string_contains(scene.call(&"crate_prompt"), "done", "crate prompt reflects the flag")
