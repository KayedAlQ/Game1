extends GutTest
## The dungeon test room: strike → battle request, defeated enemies stay gone, return placement.

const ROOM := preload("res://scenes/dungeon/test_room.tscn")
const ROOM_PATH: String = "res://scenes/dungeon/test_room.tscn"
const ENC := preload("res://data/encounters/crawlers_two.tres")


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()


func after_each() -> void:
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	GameState.reset()


func _room() -> Node:
	var room: Node = ROOM.instantiate()
	room.set(&"auto_route", false)
	add_child_autofree(room)
	return room


func test_striking_an_enemy_requests_an_advantage_battle() -> void:
	var room := _room()
	var h: HumaidController = room.humaid()
	var e: FieldEnemy = room.enemy(&"crawler_a")
	e.set_target(null) # keep it passive; only the strike matters
	e.global_position = h.global_position + h.facing() * 1.6
	e.set_home(e.global_position)
	watch_signals(room)
	await wait_physics_frames(3)
	h.strike()
	await wait_physics_frames(3)
	assert_signal_emitted_with_parameters(room, "battle_requested", [&"crawler_a", &"advantage"])
	assert_signal_emit_count(room, "battle_requested", 1)
	var ret: Dictionary = SceneRouter.pending_return()
	assert_eq(ret["scene"], ROOM_PATH)
	assert_eq(ret["enemy_id"], &"crawler_a")
	assert_true((ret["position"] as Vector3).distance_to(h.global_position) < 0.2)
	assert_false(h.input_enabled, "exploration input is off during the hand-off")
	assert_eq(SceneRouter.pending_battle()["opening"], &"advantage")


func test_defeated_enemy_is_absent() -> void:
	WorldState.mark_defeated(ROOM_PATH, &"crawler_c")
	var room := _room()
	assert_null(room.enemy(&"crawler_c"))
	assert_not_null(room.enemy(&"crawler_a"))
	assert_eq(room.enemies().size(), 2)


func test_return_from_victory_places_humaid_invulnerable_and_removes_enemy() -> void:
	var pos := Vector3(3, 0.05, 6)
	SceneRouter.start_battle(ENC, &"normal", &"crawler_b", ROOM_PATH, pos, 1.0)
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 1, "loot": {}, "rounds": 1})
	var room := _room()
	await wait_physics_frames(2)
	var h: HumaidController = room.humaid()
	assert_true(h.global_position.distance_to(pos) < 0.2, "Humaid is back where the battle began")
	assert_almost_eq((h.get_node("Visual") as Node3D).rotation.y, 1.0, 0.05)
	assert_true(h.is_invulnerable())
	assert_null(room.enemy(&"crawler_b"))
	assert_true(SceneRouter.pending_return().is_empty(), "return point consumed")


func test_rest_spot_refills_grit() -> void:
	GameState.reset()
	var room := _room()
	var humaid: CharacterDef = load("res://data/characters/humaid.tres")
	PartyVitals.set_grit(humaid, 1)
	var spot: RestSpot = room.rest_spot()
	assert_not_null(spot)
	spot.interact(room.humaid())
	assert_eq(PartyVitals.grit(humaid), humaid.max_grit)
	GameState.reset()


func test_action_button_uses_focus_else_strikes() -> void:
	var room := _room()
	var h: HumaidController = room.humaid()
	var spot: RestSpot = room.rest_spot()
	h.global_position = spot.global_position + Vector3(1.2, 0.05, 0)
	await wait_physics_frames(4)
	assert_eq(h.focused_interactable(), spot, "the jar is in focus")
	watch_signals(h)
	h.do_action()
	assert_signal_emitted(h, "interacted_with")
	assert_false(h.is_dashing(), "using the jar is not a swing")
	h.global_position = Vector3(6, 0.05, 9)
	await wait_physics_frames(4)
	assert_null(h.focused_interactable())
	h.do_action()
	assert_true(h.is_dashing(), "nothing in focus: swing")
