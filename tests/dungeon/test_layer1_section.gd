extends GutTest
## Layer 1 section A (M08): build sites, permanence, walking the shortcuts, ladder, fall guard,
## rest spot, the way up the Well.

const SECTION := preload("res://scenes/dungeon/layer_1/section_a.tscn")
const PATH := "res://scenes/dungeon/layer_1/section_a.tscn"
const L := preload("res://scripts/dungeon/layer1_section_a_layout.gd")


func before_each() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.clear_failure()


func after_each() -> void:
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	get_tree().paused = false
	GameState.reset()


func _section() -> Node:
	var s: Node = SECTION.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	for e: FieldEnemy in s.enemies():
		e.set_target(null) # keep the crawlers out of these tests
	return s


func _give_all() -> void:
	for id: String in ["old_timber", "rope", "iron_nails", "coral_stone"]:
		Inventory.add(id, 10)


func test_only_the_rubble_is_a_fixed_site() -> void:
	var s := _section()
	assert_not_null(s.buildable(L.BRACE))
	assert_string_contains(s.buildable(L.BRACE).site().prompt_text, "2 iron nails, 2 old timber")
	assert_null(s.safe_spot(), "no safe room until one is built")


func test_debug_supplies_once() -> void:
	var s := _section()
	s.take_supplies(null, null)
	s.take_supplies(null, null)
	assert_eq(Inventory.count("old_timber"), 8, "given once")
	assert_string_contains(s.materials_text(), "8 old timber")


func _place(s: Node, kind: String, at: Vector3, facing_yaw: float) -> bool:
	var h: HumaidController = s.humaid()
	h.global_position = at
	(h.get_node("Visual") as Node3D).rotation.y = facing_yaw
	await wait_physics_frames(8)
	s.build_mode.begin(kind)
	await wait_physics_frames(2)
	return s.build_mode.confirm()


func test_build_menu_lists_three_kinds_with_costs() -> void:
	var s := _section()
	s.build_mode.open_menu()
	assert_true(s.build_mode.is_menu_open())
	assert_string_contains(s.build_mode.menu_button("ladder").text, "2 old timber, 1 rope")
	assert_string_contains(s.build_mode.menu_button("door").text, "Safe room")
	s.build_mode.close_menu()
	assert_false(get_tree().paused)


func test_nothing_is_built_without_a_spot_or_materials() -> void:
	var s := _section()
	Inventory.add("old_timber", 10)
	Inventory.add("rope", 10)
	# In the middle of the plaza facing open floor: no ladder spot.
	assert_false(await _place(s, "ladder", Vector3(0, 0.05, 24), 0.0))
	assert_eq(Inventory.count("old_timber"), 10, "nothing paid")
	s.build_mode.cancel()
	GameState.data["inventory"] = {"old_timber": 1}
	# At the chasm's edge facing it: a spot, but too poor.
	assert_false(await _place(s, "bridge", Vector3(1, 0.05, -5), 0.0))
	assert_eq(Inventory.count("old_timber"), 1)
	s.build_mode.cancel()


func test_free_bridge_over_the_chasm_carries_humaid_and_persists() -> void:
	_give_all()
	var s := _section()
	assert_true(await _place(s, "bridge", Vector3(1, 0.05, -5), 0.0), "built at the chasm edge, facing north")
	var h: HumaidController = s.humaid()
	h.set_move_input(Vector2(0, 1))
	await wait_physics_frames(200)
	h.clear_move_input()
	assert_lt(h.global_position.z, -13.0, "across onto the ledge")
	assert_gt(h.global_position.y, -0.5, "never fell")
	s.queue_free()
	await wait_frames(2)
	var again := _section()
	var kinds: Array[String] = []
	for id: StringName in WorldState.built_in(PATH):
		kinds.append(DungeonLayout.placement_kind(String(id)))
	assert_has(kinds, "bridge")
	assert_eq(again.get("_structures").size(), 1, "rebuilt from the save")


func test_free_ladder_up_the_canal_wall_climbs() -> void:
	_give_all()
	var s := _section()
	# In the canal (x 10..16), facing west toward the junction's wall.
	assert_true(await _place(s, "ladder", Vector3(11, -2.95, -5), -PI * 0.5 * -1.0))
	var ladder: LadderClimb = null
	for id: String in s.get("_structures"):
		ladder = s.structure(id) as LadderClimb
	assert_not_null(ladder)
	var h: HumaidController = s.humaid()
	assert_true(ladder.climb(h, true))
	await wait_seconds(LadderClimb.CLIMB_TIME + 0.3)
	assert_gt(h.global_position.y, -0.2, "up in the junction")
	assert_true(ladder.climb(h, false))
	await wait_seconds(LadderClimb.CLIMB_TIME + 0.3)
	assert_lt(h.global_position.y, -2.5, "back in the canal")


func test_safe_room_door_on_a_wall_leads_to_a_separate_room() -> void:
	_give_all()
	var s := _section()
	# Plaza, west wall (x = -6), facing west.
	assert_true(await _place(s, "door", Vector3(-5, 0.05, 24), PI * 0.5))
	assert_not_null(s.safe_room, "the room exists")
	assert_eq(s.safe_spot(), s.safe_room.camp, "its camp is the safe spot")
	s.build_mode.open_menu()
	assert_true(s.build_mode.menu_button("door").disabled, "one safe room per area")
	s.build_mode.close_menu()
	var h: HumaidController = s.humaid()
	var outside: Vector3 = h.global_position
	s.safe_room.enter(h, outside, 0.0)
	await wait_seconds(PocketRoom.FADE * 2.0 + 0.2)
	assert_true(s.safe_room.is_inside(h.global_position), "inside the room")
	s.safe_room.leave(h)
	await wait_seconds(PocketRoom.FADE * 2.0 + 0.2)
	assert_lt(h.global_position.distance_to(outside), 0.5, "back at the door")
	assert_true(h.is_invulnerable(), "a moment's grace stepping out")


func test_party_board_in_the_safe_room_changes_the_party() -> void:
	_give_all()
	var s := _section()
	await _place(s, "door", Vector3(-5, 0.05, 24), PI * 0.5)
	var m: PartyMenu = s.safe_room.party_menu
	m.open()
	m.toggle("mahra").button_pressed = false
	m.toggle("george").button_pressed = true
	m.done_button().pressed.emit()
	assert_eq(Party.ids(), ["humaid", "kayed", "george"])


func test_rubble_blocks_until_braced() -> void:
	_give_all()
	var s := _section()
	var h: HumaidController = s.humaid()
	h.global_position = Vector3(13, -2.95, -33)
	await wait_physics_frames(3)
	h.set_move_input(Vector2(0, -1)) # walk south (+z) into the rubble
	await wait_physics_frames(90)
	assert_lt(h.global_position.z, -30.0, "stopped at the rubble's face (z = -30)")
	s.buildable(L.BRACE).try_build()
	await wait_physics_frames(90)
	assert_gt(h.global_position.z, -27.0, "walked through once braced")
	h.clear_move_input()


func test_bracing_the_rubble_tells_the_layout() -> void:
	# Braced rubble cells are ladder spots (A4). In section A no rubble cell borders a higher floor,
	# so this checks the wiring; the rule itself is tested in test_dungeon_layout.gd.
	_give_all()
	var s := _section()
	assert_false(s.layout.is_braced(L.BRACE))
	s.buildable(L.BRACE).try_build()
	assert_true(s.layout.is_braced(L.BRACE), "build mode now sees the braced rubble")


func test_a_saved_brace_is_known_to_the_layout_on_load() -> void:
	WorldState.mark_built(PATH, L.BRACE)
	var s := _section()
	assert_true(s.layout.is_braced(L.BRACE), "set before saved placements are applied")


func test_falling_into_the_chasm_puts_humaid_back() -> void:
	var s := _section()
	var h: HumaidController = s.humaid()
	h.global_position = Vector3(0, 0.05, -4)
	await wait_physics_frames(20) # settle on the junction floor
	h.global_position = Vector3(0, -1, -9) # over the open chasm
	await wait_physics_frames(120)
	assert_gt(h.global_position.y, -1.0, "back on solid ground")


func test_climbing_out_ends_the_trip_and_goes_to_town() -> void:
	var s := _section()
	PartyVitals.set_hp(load("res://data/characters/humaid.tres"), 5)
	watch_signals(s)
	s.climb_out()
	assert_signal_emitted(s, "town_requested")
	assert_eq(Calendar.slot(), &"evening")
	assert_eq(PartyVitals.hp(load("res://data/characters/humaid.tres")), 60, "long rest")


func test_falling_before_ever_landing_returns_to_the_arrival_point() -> void:
	var s := _section()
	var h: HumaidController = s.humaid()
	h.global_position = Vector3(0, -1, -9) # straight into the chasm on the first frame
	await wait_physics_frames(120)
	assert_gt(h.global_position.y, -1.0, "put back where he arrived")


func test_chests_give_materials_once() -> void:
	var s := _section()
	s.open_chest("l1a_loft_chest", null, null)
	s.open_chest("l1a_loft_chest", null, null)
	assert_eq(Inventory.count("rope"), 2, "once")
	assert_string_contains(s.materials_text(), "2 rope")


func test_nest_has_three_crawlers_and_coffee_house_clues() -> void:
	var s := _section()
	var nest: int = 0
	for e: FieldEnemy in s.enemies():
		if String(e.enemy_id).begins_with("l1a_nest"):
			nest += 1
	assert_eq(nest, 3)
	assert_not_null(s.get_node_or_null("World/Dallah"))
	assert_not_null(s.get_node_or_null("World/SandDoorLook"))


# --- built rooms & blueprints (M08 playtest 2) ---------------------------------------------

func _learn_all() -> void:
	for k: String in ["pit", "shelter", "maqha", "store"]:
		Blueprints.learn(k)


func test_rooms_need_their_blueprint_from_sketching() -> void:
	var s := _section()
	s.build_mode.open_menu()
	assert_true(s.build_mode.menu_button("maqha").disabled, "no blueprint yet")
	assert_string_contains(s.build_mode.menu_button("maqha").text, "?????", "undiscovered rooms are a mystery")
	assert_false(s.build_mode.menu_button("maqha").text.contains("Coffee"), "no spoilers")
	assert_false(s.build_mode.menu_button("door").disabled, "the safe room is known")
	s.build_mode.close_menu()
	s.sketch("maqha")
	assert_true(Blueprints.known("maqha"))
	s.build_mode.open_menu()
	assert_false(s.build_mode.menu_button("maqha").disabled)
	assert_string_contains(s.build_mode.menu_button("maqha").text, "Coffee house", "named once found")
	s.build_mode.close_menu()


func test_each_room_kind_builds_once_on_its_own_wall() -> void:
	_give_all()
	_give_all()
	_learn_all()
	var s := _section()
	var walls: Dictionary = {"pit": [Vector3(-5, 0.05, 19), 0.0], "shelter": [Vector3(7, 0.05, 19), 0.0],
		"maqha": [Vector3(-5, 0.05, 29), PI], "store": [Vector3(7, 0.05, 29), PI]}
	for kind: String in walls:
		assert_true(await _place(s, kind, walls[kind][0], walls[kind][1]), kind)
		assert_not_null(s.room(kind), kind + " room exists")
	s.build_mode.open_menu()
	for kind: String in walls:
		assert_true(s.build_mode.menu_button(kind).disabled, kind + ": one per area")
	s.build_mode.close_menu()


func test_monster_pit_bell_starts_a_fight_and_chest_refills_daily() -> void:
	_give_all()
	_learn_all()
	var s := _section()
	await _place(s, "pit", Vector3(-5, 0.05, 19), 0.0)
	var pit: PitRoom = s.room("pit")
	assert_false(pit.open_chest().is_empty(), "full today")
	assert_true(pit.open_chest().is_empty(), "empty until tomorrow")
	Calendar.sleep()
	assert_false(pit.open_chest().is_empty(), "refilled")
	pit.ring()
	assert_true(SceneRouter.has_pending_battle(), "a fight starts on demand")
	assert_eq(SceneRouter.pending_return()["enemy_id"], &"", "nothing gets marked defeated")


func test_potter_needs_a_shelter_then_comes_home_with_you() -> void:
	_give_all()
	_learn_all()
	var s := _section()
	for i in 4:
		s.talk_to_potter(null, null)
	assert_eq(People.state("khalfan"), People.LOST, "no shelter yet: he waits")
	await _place(s, "shelter", Vector3(7, 0.05, 19), 0.0)
	s.talk_to_potter(null, null)
	assert_eq(People.state("khalfan"), People.SHELTERED)
	assert_eq((s.room("shelter") as ShelterRoom).guests(), ["khalfan"])
	s.climb_out()
	assert_eq(People.state("khalfan"), People.HOME, "he came up with you")


func test_coffee_house_restores_grit_once_a_day() -> void:
	_give_all()
	_learn_all()
	var s := _section()
	await _place(s, "maqha", Vector3(-5, 0.05, 29), PI)
	var humaid: CharacterDef = Party.members()[0]
	PartyVitals.set_grit(humaid, 0)
	assert_true((s.room("maqha") as MaqhaRoom).pour())
	assert_eq(PartyVitals.grit(humaid), ceili(humaid.max_grit * MaqhaRoom.GRIT_SHARE))
	assert_false((s.room("maqha") as MaqhaRoom).pour(), "once a day")


func test_storeroom_stashes_and_returns_materials_and_saves() -> void:
	Inventory.add("rope", 4)
	assert_eq(Storage.store_all(), 4, "4 rope; the 3 date cakes stay in the bag for battles")
	assert_eq(Inventory.count("date_cake"), 3)
	assert_eq(Inventory.count("rope"), 0)
	assert_eq(Storage.count("rope"), 4)
	var st: Dictionary = StateSchema.defaults()
	st.erase("storage")
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 7, "state": st})
	assert_eq(out["state"]["storage"], {}, "v7 saves get an empty stash")
	assert_eq(Storage.take_all(), 4)
	assert_eq(Inventory.count("rope"), 4)


func test_blueprints_are_visible_markers_until_sketched() -> void:
	var s := _section()
	for k: String in ["maqha", "shelter", "pit", "store"]:
		assert_not_null(s.get_node_or_null("World/BlueprintMarker_" + k), k + " marker visible")
	s.sketch("shelter", s.get_node_or_null("World/Sketch_shelter"))
	await wait_frames(2)
	assert_null(s.get_node_or_null("World/BlueprintMarker_shelter"), "gone once sketched")
	assert_true(Blueprints.known("shelter"))


func test_sketch_prompt_hides_the_room_name_until_sketched() -> void:
	# Kayed 2026-12-03 (design/gdd/dungeon-building.md R6): no spoilers, like the "?????" build menu.
	var s := _section()
	for k: String in ["maqha", "shelter", "pit", "store"]:
		var it := s.get_node_or_null("World/Sketch_" + k) as Interactable
		assert_not_null(it, k + " prompt")
		if it:
			assert_eq(it.prompt_text, "Sketch this room (room sketch: ?????)", k)
			assert_false(it.prompt_text.contains(String(Blueprints.NAMES[k])), k + ": name hidden")


func test_room_sketch_wording_replaces_blueprint_in_player_text() -> void:
	# Kayed 2026-12-03: player-facing text says "room sketch"; code ids and save flags keep "blueprint".
	var s := _section()
	var label: Label3D = null
	for c: Node in s.get_node("World/BlueprintMarker_maqha").get_children():
		if c is Label3D:
			label = c
	assert_eq(label.text if label else "", "Room sketch")
	assert_eq(s.build_mode.why_not("maqha"), "a room sketch not yet found")
	s.build_mode.open_menu()
	var menu_text: String = s.build_mode.menu_button("maqha").text
	s.build_mode.close_menu()
	assert_false(menu_text.to_lower().contains("blueprint"), menu_text)
	s.sketch("maqha")
	assert_eq(s.message_text(), "You sketch the room. Room sketch: Coffee house — build one with [B] → Rooms.")
	assert_true(GameState.get_flag(&"blueprint_maqha", false), "save flag name unchanged")


func test_the_bag_waits_for_travel_and_build_placement() -> void:
	var s := _section()
	await wait_frames(2)
	assert_true(s.can_open_bag(), "free exploration")
	var trip := RefCounted.new()
	assert_true(s.begin_travel(trip))
	assert_false(s.can_open_bag(), "not during ladder/room travel")
	s.end_travel(trip)
	_give_all()
	assert_true(s.build_mode.begin("ladder"))
	assert_false(s.can_open_bag(), "not while placing a build")
	s.build_mode.cancel()
	assert_true(s.can_open_bag())
	InputMode.reset()


func test_home_key_fills_every_material_to_a_full_stack() -> void:
	var s := _section()
	await wait_frames(2)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_HOME
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_frames(3)
	for id: String in ["old_timber", "rope", "iron_nails", "coral_stone"]:
		assert_eq(Inventory.count(id), Items.stack_max(id), id)
	assert_eq(Inventory.count("date_cake"), 3, "cakes untouched")
