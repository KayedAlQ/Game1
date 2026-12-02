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


func test_four_build_sites_start_unbuilt_with_prompts() -> void:
	var s := _section()
	for id: StringName in [L.BRIDGE, L.LADDER, L.BRACE, L.REST]:
		var b: Buildable = s.buildable(id)
		assert_not_null(b, String(id))
		assert_false(b.is_built())
		assert_not_null(b.site(), "has a build prompt")
	assert_string_contains(s.buildable(L.LADDER).site().prompt_text, "2 old timber, 1 rope")
	assert_null(s.safe_spot(), "no rest spot until it's built")


func test_debug_supplies_once() -> void:
	var s := _section()
	s.take_supplies(null, null)
	s.take_supplies(null, null)
	assert_eq(Inventory.count("old_timber"), 8, "given once")
	assert_string_contains(s.materials_text(), "8 old timber")


func test_building_without_materials_costs_nothing() -> void:
	var s := _section()
	Inventory.add("old_timber", 1)
	watch_signals(s.buildable(L.LADDER))
	assert_false(s.buildable(L.LADDER).try_build())
	assert_signal_emitted(s.buildable(L.LADDER), "message")
	assert_eq(Inventory.count("old_timber"), 1)
	assert_false(WorldState.is_built(PATH, L.LADDER))


func test_built_structures_are_permanent_across_visits() -> void:
	_give_all()
	var s := _section()
	for id: StringName in [L.BRIDGE, L.LADDER, L.BRACE, L.REST]:
		assert_true(s.buildable(id).try_build(), String(id))
	assert_eq(Inventory.count("old_timber"), 10 - 8, "paid: 3 + 2 + 2 + 1 timber")
	s.queue_free()
	await wait_frames(2)
	var again := _section()
	for id: StringName in [L.BRIDGE, L.LADDER, L.BRACE, L.REST]:
		assert_true(again.buildable(id).is_built())
		assert_null(again.buildable(id).site(), "no prompt once built")
	assert_not_null(again.safe_spot(), "the built rest spot is the safe spot")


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


func test_bridge_carries_humaid_over_the_chasm() -> void:
	_give_all()
	var s := _section()
	s.buildable(L.BRIDGE).try_build()
	var h: HumaidController = s.humaid()
	h.global_position = Vector3(0, 0.05, -4)
	await wait_physics_frames(3)
	h.set_move_input(Vector2(0, 1)) # north
	await wait_physics_frames(200)
	h.clear_move_input()
	assert_lt(h.global_position.z, -13.0, "across onto the ledge")
	assert_gt(h.global_position.y, -0.5, "never fell")


func test_ladder_climbs_up_and_down() -> void:
	_give_all()
	var s := _section()
	s.buildable(L.LADDER).try_build()
	var ladder: LadderClimb = s.buildable(L.LADDER).built_part
	var h: HumaidController = s.humaid()
	h.global_position = Vector3(11.2, -2.95, -5)
	await wait_physics_frames(3)
	assert_true(ladder.climb(h, true))
	await wait_seconds(LadderClimb.CLIMB_TIME + 0.3)
	assert_gt(h.global_position.y, -0.2, "up on the junction")
	assert_lt(h.global_position.x, 10.0)
	assert_true(h.input_enabled)
	assert_true(ladder.climb(h, false))
	await wait_seconds(LadderClimb.CLIMB_TIME + 0.3)
	assert_lt(h.global_position.y, -2.5, "back down in the canal")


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
