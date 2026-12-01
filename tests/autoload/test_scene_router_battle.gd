extends GutTest
## SceneRouter battle handoff: field → battle → back. Navigation is disabled in tests
## (SceneRouter.navigate = false); we check the recorded hand-off data and state changes.

const ENC := preload("res://data/encounters/crawlers_two.tres")


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()


func after_each() -> void:
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	GameState.reset()


func test_start_battle_records_return_point_and_battle_setup() -> void:
	SceneRouter.start_battle(ENC, &"advantage", &"crawler_a", "res://scenes/dungeon/test_room.tscn",
		Vector3(1, 0, 2), 0.5)
	var setup: Dictionary = SceneRouter.pending_battle()
	assert_eq(setup["encounter"], ENC)
	assert_eq(setup["opening"], &"advantage")
	var ret: Dictionary = SceneRouter.pending_return()
	assert_eq(ret["scene"], "res://scenes/dungeon/test_room.tscn")
	assert_eq(ret["position"], Vector3(1, 0, 2))
	assert_almost_eq(ret["yaw"], 0.5, 0.0001)
	assert_eq(ret["enemy_id"], &"crawler_a")


func test_victory_marks_enemy_defeated_and_keeps_return_point() -> void:
	SceneRouter.start_battle(ENC, &"normal", &"crawler_b", "res://scenes/dungeon/test_room.tscn", Vector3.ZERO, 0.0)
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 24, "loot": {}, "rounds": 3})
	assert_true(WorldState.is_defeated("res://scenes/dungeon/test_room.tscn", &"crawler_b"))
	assert_false(SceneRouter.pending_return().is_empty(), "the field scene still needs its return point")
	assert_true(SceneRouter.pending_return()["victory"])


func test_defeat_does_not_mark_the_enemy() -> void:
	SceneRouter.start_battle(ENC, &"normal", &"crawler_c", "res://scenes/dungeon/test_room.tscn", Vector3.ZERO, 0.0)
	SceneRouter.finish_battle({"outcome": &"defeat", "xp": 0, "loot": {}, "rounds": 3})
	assert_false(WorldState.is_defeated("res://scenes/dungeon/test_room.tscn", &"crawler_c"))
	assert_eq(SceneRouter.last_destination(), SceneRouter.GAME_OVER_SCENE)


func test_take_return_is_consumed_once() -> void:
	SceneRouter.start_battle(ENC, &"normal", &"x", "res://scenes/dungeon/test_room.tscn", Vector3.ONE, 0.0)
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 0, "loot": {}, "rounds": 1})
	assert_false(SceneRouter.take_return("res://scenes/dungeon/test_room.tscn").is_empty())
	assert_true(SceneRouter.take_return("res://scenes/dungeon/test_room.tscn").is_empty(), "consumed")


func test_take_return_ignores_other_scenes() -> void:
	SceneRouter.start_battle(ENC, &"normal", &"x", "res://scenes/dungeon/test_room.tscn", Vector3.ONE, 0.0)
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 0, "loot": {}, "rounds": 1})
	assert_true(SceneRouter.take_return("res://scenes/main/courtyard_test.tscn").is_empty())
