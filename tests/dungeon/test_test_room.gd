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
	var token: int = SceneRouter.start_battle(ENC, &"normal", &"crawler_b", ROOM_PATH, pos, 1.0)
	SceneRouter.take_pending_battle()
	SceneRouter.finish_battle({"outcome": &"victory", "xp": 1, "loot": {}, "rounds": 1}, token)
	var room := _room()
	await wait_physics_frames(2)
	var h: HumaidController = room.humaid()
	assert_true(h.global_position.distance_to(pos) < 0.2, "Humaid is back where the battle began")
	assert_almost_eq((h.get_node("Visual") as Node3D).rotation.y, 1.0, 0.05)
	assert_true(h.is_invulnerable())
	assert_null(room.enemy(&"crawler_b"))
	assert_true(SceneRouter.pending_return().is_empty(), "return point consumed")


func test_safe_spot_menu_rests_saves_and_goes_to_town() -> void:
	GameState.reset()
	SaveService.save_dir = "user://test_saves_safe_spot"
	var room := _room()
	var humaid: CharacterDef = load("res://data/characters/humaid.tres")
	PartyVitals.set_grit(humaid, 0)
	var spot: SafeSpot = room.safe_spot()
	spot.interact(room.humaid())
	assert_true(spot.menu.is_open())
	assert_true(spot.menu.town_button().visible, "dungeon spot offers the way home")
	assert_eq(spot.menu.rest_button().text, "Short rest (3 left)")
	spot.menu.rest_button().pressed.emit()
	assert_eq(PartyVitals.grit(humaid), ceili(humaid.max_grit * 0.5), "short rest: half Grit back")
	assert_eq(spot.menu.rest_button().text, "Short rest (2 left)")
	spot.menu.save_button().pressed.emit()
	assert_eq(spot.menu.status_text(), "Saved.")
	assert_eq(GameState.data["player"]["scene"], ROOM_PATH, "saved where he stands")
	watch_signals(room)
	spot.menu.town_button().pressed.emit()
	assert_signal_emitted(room, "town_requested")
	assert_eq(PartyVitals.grit(humaid), humaid.max_grit, "town = long rest: full")
	assert_eq(GameState.data["calendar"]["day"], 1, "same day...")
	assert_eq(GameState.data["calendar"]["slot"], "evening", "...but the day's trip is spent")
	assert_eq(PartyVitals.short_rests_left(), PartyVitals.SHORT_RESTS_PER_DELVE)
	assert_false(spot.menu.is_open())
	assert_false(get_tree().paused)
	for f in DirAccess.get_files_at(SaveService.save_dir):
		DirAccess.remove_absolute(SaveService.save_dir + "/" + f)
	DirAccess.remove_absolute(SaveService.save_dir)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	GameState.reset()


func test_outclassed_enemy_struck_first_is_routed_without_battle() -> void:
	GameState.reset()
	var room := _room()
	room.set_party_level(20)
	var h: HumaidController = room.humaid()
	var e: FieldEnemy = room.enemy(&"crawler_a")
	assert_eq(e.threat(), &"outclassed")
	e.set_target(null)
	e.global_position = h.global_position + h.facing() * 1.6
	e.set_home(e.global_position)
	watch_signals(room)
	await wait_physics_frames(3)
	h.strike()
	await wait_physics_frames(3)
	assert_signal_emitted_with_parameters(room, "routed", [&"crawler_a"])
	assert_signal_not_emitted(room, "battle_requested")
	assert_true(WorldState.is_defeated(ROOM_PATH, &"crawler_a"))
	assert_gt(Progress.xp(), 0, "XP earned")
	assert_true(h.input_enabled, "play goes on")
	GameState.reset()


## Routs a level-20 party through crawler_a; returns the foe's expected loot.
func _rout_crawler_a(room: Node) -> Dictionary:
	room.set_party_level(20)
	var h: HumaidController = room.humaid()
	var e: FieldEnemy = room.enemy(&"crawler_a")
	var loot: Dictionary = e.encounter.total_loot()
	e.set_target(null)
	e.global_position = h.global_position + h.facing() * 1.6
	e.set_home(e.global_position)
	await wait_physics_frames(3)
	h.strike()
	await wait_physics_frames(3)
	return loot


func test_a_rout_gives_the_full_battle_loot_and_says_so() -> void:
	# Kayed 2026-12-03 (design/gdd/combat.md R11/F8): a rout gives full loot.
	var room := _room()
	var xp_before: int = Progress.xp()
	var loot: Dictionary = await _rout_crawler_a(room)
	assert_false(loot.is_empty(), "the crawler drops something")
	for id: String in loot:
		assert_eq(Inventory.count(id), int(loot[id]), "%s in the bag" % id)
	var xp: int = Progress.xp() - xp_before
	var want: String = "Routed! +%d XP · %s" % [xp, Inventory.given_text({"bag": loot, "stored": {}})]
	assert_eq(room.message_text(), want)
	GameState.reset()


func test_a_rout_with_a_full_bag_sends_the_loot_to_the_storeroom() -> void:
	var room := _room()
	var loot: Dictionary = room.enemy(&"crawler_a").encounter.total_loot()
	for id: String in loot:
		Inventory.add(id, Items.stack_max(id))
	await _rout_crawler_a(room)
	for id: String in loot:
		assert_eq(Storage.count(id), int(loot[id]), "%s overflowed to the storeroom" % id)
		assert_eq(Inventory.count(id), Items.stack_max(id))
	assert_string_contains(room.message_text(), "sent to the storeroom")
	GameState.reset()


func test_action_button_uses_focus_else_strikes() -> void:
	var room := _room()
	var h: HumaidController = room.humaid()
	var spot: SafeSpot = room.safe_spot()
	h.global_position = spot.global_position + Vector3(1.2, 0.05, 0)
	await wait_physics_frames(4)
	assert_eq(h.focused_interactable(), spot, "the jar is in focus")
	watch_signals(h)
	h.do_action()
	assert_signal_emitted(h, "interacted_with")
	assert_false(h.is_dashing(), "using the jar is not a swing")
	spot.menu.close()
	h.global_position = Vector3(6, 0.05, 9)
	await wait_physics_frames(4)
	assert_null(h.focused_interactable())
	h.do_action()
	assert_true(h.is_dashing(), "nothing in focus: swing")


func test_going_to_town_freezes_the_dungeon_before_the_menu_closes() -> void:
	GameState.reset()
	var room := _room()
	var spot: SafeSpot = room.safe_spot()
	spot.interact(room.humaid())
	spot.menu.town_button().pressed.emit()
	assert_true(room.is_in_handoff())
	assert_false(room.humaid().input_enabled, "no input during the fade")
	for e: FieldEnemy in room.enemies():
		assert_false(e.is_physics_processing(), "enemies frozen: nothing can engage")
	assert_false(get_tree().paused)
	GameState.reset()


func test_refused_battle_gives_control_back() -> void:
	var room := _room()
	var h: HumaidController = room.humaid()
	var e: FieldEnemy = room.enemy(&"crawler_a")
	# Another hand-off already pending: the router refuses this one.
	SceneRouter.start_battle(ENC, &"normal", &"other", ROOM_PATH, Vector3.ZERO, 0.0)
	e.on_struck(null)
	assert_true(h.input_enabled, "control returned")
	assert_false(room.is_in_handoff())
	assert_false(e.is_engaged(), "the enemy can engage again later")


func test_checkpoint_records_the_restored_position_not_the_entrance() -> void:
	# M07 review #6: arriving by a load with no checkpoint yet used to save the default spawn.
	GameState.reset()
	SaveService.save_dir = "user://test_saves_room_checkpoint"
	Calendar.clear_failure()
	GameState.data["player"] = {"scene": ROOM_PATH, "position": [4.0, 0.05, -3.0], "yaw": 0.0}
	assert_eq(SceneRouter.resume_saved(), &"resumed")
	var room: Node = ROOM.instantiate() # auto_route on: it makes the checkpoint itself
	add_child_autofree(room)
	await wait_physics_frames(3)
	var st: Dictionary = SaveService.peek(SaveService.AUTOSAVE_SLOT)
	assert_false(st.is_empty(), "a checkpoint was made")
	var pos: Array = st["player"]["position"] if not st.is_empty() else [0, 0, 0]
	assert_almost_eq(float(pos[0]), 4.0, 0.2, "where Humaid was placed")
	assert_almost_eq(float(pos[2]), -3.0, 0.2)
	for f in DirAccess.get_files_at(SaveService.save_dir):
		DirAccess.remove_absolute(SaveService.save_dir + "/" + f)
	DirAccess.remove_absolute(SaveService.save_dir)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	GameState.reset()
