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
	SceneRouter.simulate_fades = false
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
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"crawler_b", "res://scenes/dungeon/test_room.tscn", Vector3.ZERO, 0.0)
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 24, "loot": {}, "rounds": 3}, token)
	assert_true(WorldState.is_defeated("res://scenes/dungeon/test_room.tscn", &"crawler_b"))
	assert_false(SceneRouter.pending_return().is_empty(), "the field scene still needs its return point")
	assert_true(SceneRouter.pending_return()["victory"])


func test_defeat_does_not_mark_the_enemy() -> void:
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"crawler_c", "res://scenes/dungeon/test_room.tscn", Vector3.ZERO, 0.0)
	SceneRouter.finish_battle({"outcome": &"defeat", "xp": 0, "loot": {}, "rounds": 3}, token)
	assert_false(WorldState.is_defeated("res://scenes/dungeon/test_room.tscn", &"crawler_c"))
	assert_eq(SceneRouter.last_destination(), SceneRouter.GAME_OVER_SCENE)


func test_take_return_is_consumed_once() -> void:
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"x", "res://scenes/dungeon/test_room.tscn", Vector3.ONE, 0.0)
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 0, "loot": {}, "rounds": 1}, token)
	assert_false(SceneRouter.take_return("res://scenes/dungeon/test_room.tscn").is_empty())
	assert_true(SceneRouter.take_return("res://scenes/dungeon/test_room.tscn").is_empty(), "consumed")


func test_take_return_ignores_other_scenes() -> void:
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"x", "res://scenes/dungeon/test_room.tscn", Vector3.ONE, 0.0)
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 0, "loot": {}, "rounds": 1}, token)
	assert_true(SceneRouter.take_return("res://scenes/main/courtyard_test.tscn").is_empty())


# --- M06 review: one transition at a time, tokens, safe resume -----------------------------

func test_load_during_battle_fade_is_refused_and_battle_proceeds() -> void:
	# Review #1 (reproduced by Codex): start_battle then resume_saved used to redirect mid-fade.
	SceneRouter.simulate_fades = true
	GameState.data["player"] = {"scene": "res://scenes/main/courtyard_test.tscn", "position": [0, 0, 0], "yaw": 0.0}
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"a", "res://scenes/dungeon/test_room.tscn", Vector3.ONE, 0.0)
	assert_gt(token, 0)
	assert_true(SceneRouter.is_transitioning())
	assert_eq(SceneRouter.resume_saved(), &"busy", "a load can't hijack the battle hand-off")
	assert_eq(SceneRouter.pending_battle()["token"], token, "battle setup intact")
	assert_eq(SceneRouter.start_battle(ENC, &"normal", &"b", "res://scenes/dungeon/test_room.tscn", Vector3.ZERO, 0.0), 0,
		"no second battle while one is pending")
	await wait_seconds(SceneRouter.FADE_TIME * 2.0 + 0.2)
	assert_false(SceneRouter.is_transitioning(), "transition finished")
	assert_eq(SceneRouter.last_destination(), SceneRouter.BATTLE_SCENE)
	assert_eq(SceneRouter.pending_return()["enemy_id"], &"a", "the original return point survived")


func test_finish_battle_with_wrong_token_is_ignored() -> void:
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"a", "res://scenes/dungeon/test_room.tscn", Vector3.ONE, 0.0)
	assert_false(SceneRouter.finish_battle({"outcome": &"victory"}, token + 99))
	assert_false(WorldState.is_defeated("res://scenes/dungeon/test_room.tscn", &"a"))
	assert_true(SceneRouter.finish_battle({"outcome": &"victory"}, token))
	assert_true(WorldState.is_defeated("res://scenes/dungeon/test_room.tscn", &"a"))


func test_finish_battle_after_a_load_replaced_the_return_is_ignored() -> void:
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"a", "res://scenes/dungeon/test_room.tscn", Vector3.ONE, 0.0)
	SceneRouter.take_pending_battle()
	GameState.data["player"] = {"scene": "res://scenes/dungeon/test_room.tscn", "position": [1, 0, 1], "yaw": 0.0}
	assert_eq(SceneRouter.resume_saved(), &"resumed")
	assert_false(SceneRouter.finish_battle({"outcome": &"victory"}, token), "stale battle can't use the load's return")
	assert_false(WorldState.is_defeated("res://scenes/dungeon/test_room.tscn", &"a"))


func test_resume_with_unknown_scene_or_no_place_falls_back_to_town() -> void:
	GameState.data["player"] = {"scene": "res://nowhere.tscn", "position": [0, 0, 0], "yaw": 0.0}
	assert_eq(SceneRouter.resume_saved(), &"fallback")
	assert_eq(SceneRouter.last_destination(), SceneRouter.TOWN_SCENE)
	assert_true(SceneRouter.pending_return().is_empty())
	GameState.data["player"] = {"scene": SceneRouter.BATTLE_SCENE, "position": [0, 0, 0], "yaw": 0.0}
	assert_eq(SceneRouter.resume_saved(), &"fallback", "not a field scene")
	GameState.data["player"] = {}
	assert_eq(SceneRouter.resume_saved(), &"fallback", "old save without a place")


func test_resume_valid_scene_records_return() -> void:
	GameState.data["player"] = {"scene": "res://scenes/dungeon/test_room.tscn", "position": [1, 2, 3], "yaw": 0.5}
	assert_eq(SceneRouter.resume_saved(), &"resumed")
	assert_eq(SceneRouter.last_destination(), "res://scenes/dungeon/test_room.tscn")
	assert_eq(SceneRouter.pending_return()["position"], Vector3(1, 2, 3))


func test_failed_scene_change_rolls_back_the_handoff() -> void:
	watch_signals(SceneRouter)
	assert_false(SceneRouter.fade_to("res://scenes/missing.tscn"))
	assert_signal_emitted(SceneRouter, "transition_failed")
	assert_false(SceneRouter.is_transitioning())
