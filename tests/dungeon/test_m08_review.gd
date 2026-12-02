extends GutTest
## Regression tests for the M08 Codex review (findings #1–#11).

const SECTION := preload("res://scenes/dungeon/layer_1/section_a.tscn")
const PATH := "res://scenes/dungeon/layer_1/section_a.tscn"
const L := preload("res://scripts/dungeon/layer1_section_a_layout.gd")
const DIR := "user://test_saves_m08_review"


func before_each() -> void:
	GameState.reset()
	SaveService.save_dir = DIR
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.clear_failure()


func after_each() -> void:
	if DirAccess.dir_exists_absolute(DIR):
		for f in DirAccess.get_files_at(DIR):
			DirAccess.remove_absolute(DIR + "/" + f)
		DirAccess.remove_absolute(DIR)
	SaveService.save_dir = SaveService.DEFAULT_DIR
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	PauseLock.reset(get_tree())
	InputMode.reset()
	GameState.reset()


func _section() -> Node:
	var s: Node = SECTION.instantiate()
	s.set(&"auto_route", false)
	add_child_autofree(s)
	for e: FieldEnemy in s.enemies():
		e.set_target(null)
	return s


func _give_all() -> void:
	for id: String in ["old_timber", "rope", "iron_nails", "coral_stone"]:
		Inventory.add(id, 20)


# #1 — untrusted placements
func test_malformed_and_conflicting_placements_are_dropped() -> void:
	var l: DungeonLayout = L.build()
	var accepted: Array[String] = l.apply_placements([
		"bridge@-3,-9>4,-1",          # diagonal: used to loop forever
		"ladder@999,999>1000,999",    # cells that don't exist
		L.SHORTCUT_BRIDGE,            # valid
		"bridge@0,-7>0,-3",           # the same bridge again
		"bridge@0,-6>0,-4",           # old pit-end form of the same bridge: canonicalises to a duplicate
		"door@-3,12>-4,12",           # valid safe room
		"door@-3,12>-4,12",           # same wall twice
		"pit@-3,12>-4,12",            # another room on the same wall
		"door@-3,9>-3,8",             # a second safe room
		"door@-3,12>-5,12",           # side isn't a neighbour
		42, "ladder@a,b>c,d"])
	assert_eq(accepted, [L.SHORTCUT_BRIDGE, "door@-3,12>-4,12"] as Array[String])


func test_section_with_garbage_placements_still_loads() -> void:
	GameState.data["world"]["built"][PATH] = ["bridge@-3,-9>4,-1", "ladder@999,999>1000,999", L.SHORTCUT_BRIDGE]
	var s := _section()
	assert_eq((s.get("_structures") as Dictionary).size(), 1, "only the valid bridge was built")


# #4 — one-cell bridges keep direction and height
func test_one_cell_bridge_keeps_axis_and_height() -> void:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 3.0)
	l.add_pit(2, 0, 4, 2)
	l.add_floor(4, 0, 6, 2, 3.0)
	var spots := l.bridge_spots()
	assert_eq(spots.size(), 1)
	assert_eq(spots[0]["id"], "bridge@0,0>2,0", "an east-west one-cell gap, by its floor ends")
	var node: Node3D = DungeonStructures.make(l, spots[0]["id"])
	assert_almost_eq(node.position.y, 3.0, 0.01, "deck at the floor height")
	var deck := node.get_node("Deck") as StaticBody3D
	var size: Vector3 = ((deck.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
	assert_gt(size.z, 0.0)
	assert_almost_eq(size.x, DungeonLayout.CELL, 0.01, "spans the gap along x")
	node.free()
	assert_eq(l.canonical_placement("bridge@1,0>1,0"), "bridge@0,0>2,0", "old pit-end ids convert")


# #5 — a ladder opens its rail
func test_ladder_over_a_rail_removes_it() -> void:
	var l: DungeonLayout = L.build()
	l.apply_placements([L.SHORTCUT_LADDER])
	var p: Dictionary = DungeonLayout.parse_placement(L.SHORTCUT_LADDER)
	assert_true(l.opened_rails.has(DungeonLayout.rail_key(p["b"], p["a"] - p["b"])))
	GameState.data["world"]["built"][PATH] = [L.SHORTCUT_LADDER]
	var s := _section()
	assert_false((s.get("_rails") as Dictionary).has(DungeonLayout.rail_key(p["b"], p["a"] - p["b"])),
		"no rail where the ladder stands")


# #2 — Esc really closes the build menu
func test_escape_closes_the_build_menu_and_unpauses() -> void:
	var s := _section()
	s.build_mode.open_menu()
	assert_true(get_tree().paused)
	var ev := InputEventAction.new()
	ev.action = &"ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(3)
	assert_false(s.build_mode.is_menu_open())
	assert_false(get_tree().paused, "pause released")
	assert_true(InputMode.is_explore(), "input mode released")


# #7 — confirm rechecks everything and only charges a real build
func test_confirm_rechecks_blueprint_and_pose() -> void:
	_give_all()
	var s := _section()
	assert_false(s.build_mode.begin("pit"), "no blueprint: can't even start")
	var h: HumaidController = s.humaid()
	h.global_position = Vector3(1, 0.05, -5)
	(h.get_node("Visual") as Node3D).rotation.y = 0.0
	await wait_physics_frames(8)
	assert_true(s.build_mode.begin("bridge"))
	await wait_physics_frames(2)
	assert_false(s.build_mode.current_spot().is_empty(), "preview shows the chasm bridge")
	h.global_position = Vector3(1, 0.05, 25) # walked away from the chasm
	await wait_physics_frames(4)
	var timber: int = Inventory.count("old_timber")
	assert_false(s.build_mode.confirm(), "the spot is rechecked from where he stands now")
	assert_eq(Inventory.count("old_timber"), timber, "nothing charged")
	s.build_mode.cancel()


# #3 — moving through a door owns Humaid
func test_room_fade_blocks_pause_and_contacts() -> void:
	_give_all()
	var s := _section()
	h_place(s, Vector3(-5, 0.05, 24), PI * 0.5)
	await wait_physics_frames(8)
	s.build_mode.begin("door")
	await wait_physics_frames(2)
	assert_true(s.build_mode.confirm())
	var h: HumaidController = s.humaid()
	s.safe_room.enter(h, h.global_position, 0.0)
	assert_true(s.is_busy(), "the door owns Humaid during the fade")
	var crawler: FieldEnemy = s.enemies()[0]
	watch_signals(s)
	crawler.on_struck(null) # a contact mid-fade
	assert_signal_not_emitted(s, "battle_requested")
	assert_false(crawler.is_engaged(), "released, can engage later")
	await wait_seconds(PocketRoom.FADE * 2.0 + 0.2)
	assert_false(s.is_busy())
	assert_true(h.input_enabled)


func h_place(s: Node, at: Vector3, yaw: float) -> void:
	var h: HumaidController = s.humaid()
	h.global_position = at
	(h.get_node("Visual") as Node3D).rotation.y = yaw


# #6 — recovery never reuses an unsafe arrival
func test_arriving_over_the_chasm_recovers_to_the_section_spawn() -> void:
	GameState.data["player"] = {"scene": PATH, "position": [1.0, -1.0, -9.0], "yaw": 0.0}
	assert_eq(SceneRouter.resume_saved(), &"resumed")
	var s := _section()
	var h: HumaidController = s.humaid()
	await wait_physics_frames(150)
	assert_gt(h.global_position.y, -1.0, "back on solid ground")
	assert_lt(h.global_position.distance_to(L.SPAWN), 3.0, "at the section's own spawn")


# #8 — the first M08 build's fixed sites survive the update
func test_v8_legacy_build_ids_become_placements_or_refunds() -> void:
	var st: Dictionary = StateSchema.defaults()
	st["world"]["built"] = {PATH: ["l1a_bridge", "l1a_ladder", "l1a_rest", "l1a_brace"]}
	var out: Dictionary = SaveMigrations.migrate({"schema_version": 8, "state": st})
	assert_eq(out["state"]["world"]["built"][PATH], ["bridge@0,-7>0,-3", "ladder@5,-3>4,-3", "l1a_brace"])
	assert_eq(int(out["state"]["inventory"]["coral_stone"]), 2, "rest spot refunded")
	assert_eq(int(out["state"]["inventory"]["old_timber"]), 1)


# #9 — malformed parties fail validation cleanly
func test_party_with_non_text_members_is_rejected() -> void:
	assert_ne(Party.problem([1, 2, 3]), "")
	assert_ne(Party.problem([null, "mahra", "kayed"]), "")


# #11 — real flows
func test_walk_to_the_ladder_foot_and_climb_with_the_action_button() -> void:
	_give_all()
	GameState.data["world"]["built"][PATH] = [L.SHORTCUT_LADDER, L.BRACE]
	var s := _section()
	var h: HumaidController = s.humaid()
	h.global_position = Vector3(13.5, -2.95, -5)
	await wait_physics_frames(8)
	h.set_move_input(Vector2(-0.6, 0)) # walk west toward the foot
	var prompt: String = ""
	for i in 120:
		await wait_physics_frames(1)
		if h.focused_interactable():
			prompt = h.focused_interactable().prompt_text
			if prompt == "Climb up":
				break
	h.clear_move_input()
	assert_eq(prompt, "Climb up")
	h.do_action()
	await wait_seconds(LadderClimb.CLIMB_TIME + 0.4)
	assert_gt(h.global_position.y, -0.2, "up in the junction")


func test_save_inside_the_safe_room_load_and_walk_out() -> void:
	_give_all()
	GameState.data["world"]["built"][PATH] = ["door@-3,12>-4,12"]
	var s := _section()
	var h: HumaidController = s.humaid()
	s.safe_room.enter(h, Vector3(-5, 0.05, 25), PI * 0.5)
	await wait_seconds(PocketRoom.FADE * 2.0 + 0.2)
	assert_eq(SaveService.save(1), OK)
	s.free()
	assert_eq(SaveService.load(1), OK)
	assert_eq(SceneRouter.resume_saved(), &"resumed")
	var again := _section()
	var h2: HumaidController = again.humaid()
	await wait_physics_frames(3)
	assert_true(again.safe_room.is_inside(h2.global_position), "loaded inside the safe room")
	again.safe_room.leave(h2)
	await wait_seconds(PocketRoom.FADE * 2.0 + 0.2)
	assert_false(again.safe_room.is_inside(h2.global_position))
	assert_lt(h2.global_position.distance_to(Vector3(-5, 0.05, 25)), 1.0, "out by the door")


func test_pit_victory_returns_into_the_pit_and_out_through_its_door() -> void:
	_give_all()
	Blueprints.learn("pit")
	GameState.data["world"]["built"][PATH] = ["pit@-3,9>-3,8"]
	var s := _section()
	var h: HumaidController = s.humaid()
	var pit: PitRoom = s.room("pit")
	pit.enter(h, Vector3(-5, 0.05, 19), PI)
	await wait_seconds(PocketRoom.FADE * 2.0 + 0.2)
	pit.ring()
	var setup: Dictionary = SceneRouter.take_pending_battle()
	assert_false(setup.is_empty(), "the bell started a fight")
	assert_true(SceneRouter.finish_battle({"outcome": &"victory", "xp": 0, "loot": {}, "rounds": 1}, int(setup["token"])))
	s.free()
	var again := _section()
	var h2: HumaidController = again.humaid()
	await wait_physics_frames(3)
	var pit2: PitRoom = again.room("pit")
	assert_true(pit2.is_inside(h2.global_position), "back in the pit after the fight")
	pit2.leave(h2)
	await wait_seconds(PocketRoom.FADE * 2.0 + 0.2)
	assert_lt(h2.global_position.distance_to(Vector3(-5, 0.05, 19)), 1.5, "out through the pit's door")
