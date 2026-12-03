extends GutTest
## DungeonLayout rules + Layer 1 section A design checks (no soft-locks, shortcuts shorten).

const S := preload("res://scripts/dungeon/layer1_section_a_layout.gd")


func test_cells_and_heights() -> void:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 4, 2, 0.0)
	assert_eq(l.cells.size(), 2)
	assert_eq(DungeonLayout.cell_of(3.9, 1.0), Vector2i(1, 0))
	assert_eq(DungeonLayout.center_of(Vector2i(1, 0)), Vector3(3, 0, 1))


func test_flat_floor_connects_and_cliffs_do_not() -> void:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 0.0)
	l.add_floor(2, 0, 4, 2, 0.0)
	l.add_floor(4, 0, 6, 2, -3.0)
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(1, 0)), 1)
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(2, 0)), -1, "3 m cliff")


func test_stairs_connect_along_their_axis_only() -> void:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 0.0)
	l.add_stair(0, 2, 2, 8, -3.0, 0.0, Vector2i(0, -1)) # rises toward -z (toward the floor)
	l.add_floor(0, 8, 2, 10, -3.0)
	l.add_floor(2, 4, 4, 6, -1.5) # beside the middle of the flight
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(0, 4)), 4, "down the flight")
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(1, 2)), -1, "no stepping off the side")


func test_pit_bridge_rubble_ladder() -> void:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 0.0)
	l.add_pit(2, 0, 4, 2)
	l.add_floor(4, 0, 6, 2, 0.0)
	l.add_bridge(&"b", 2, 0, 4, 2, 0.0)
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(2, 0)), -1)
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(2, 0), {&"b": true}), 2)
	l.add_rubble(&"r", 4, 0, 6, 2)
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(2, 0), {&"b": true}), -1)
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(2, 0), {&"b": true, &"r": true}), 2)
	l.add_floor(0, 2, 2, 4, -3.0)
	l.add_ladder(&"l", Vector2i(0, 1), Vector2i(0, 0))
	assert_eq(l.path_length(Vector2i(0, 1), Vector2i(0, 0)), -1)
	assert_eq(l.path_length(Vector2i(0, 1), Vector2i(0, 0), {&"l": true}), 1)


# --- ladders on braced rubble (Kayed 2026-12-03, design/gdd/dungeon-building.md, A4) ------------

## A low floor (h 0) with rubble on cell (0,0) and a high ledge (h 3) on cell (1,0).
func _rubble_by_a_wall() -> DungeonLayout:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 0.0)
	l.add_floor(2, 0, 4, 2, 3.0)
	l.add_rubble(&"r", 0, 0, 2, 2)
	return l


func _ladder_ids(l: DungeonLayout) -> Array[String]:
	var out: Array[String] = []
	for sp: Dictionary in l.ladder_spots():
		out.append(sp["id"])
	return out


func test_unbraced_rubble_cannot_take_a_ladder() -> void:
	var l := _rubble_by_a_wall()
	var id: String = DungeonLayout.placement_id("ladder", Vector2i(0, 0), Vector2i(1, 0))
	assert_eq(l.canonical_placement(id), "")
	assert_false(l.can_place(id))
	assert_does_not_have(_ladder_ids(l), id)
	assert_eq(l.apply_placements([id]), [] as Array[String])


func test_braced_rubble_is_a_valid_ladder_spot_with_a_stable_id() -> void:
	var l := _rubble_by_a_wall()
	var id: String = "ladder@0,0>1,0"
	assert_does_not_have(_ladder_ids(l), id, "fills the spot cache before bracing")
	l.set_braced(&"r")
	assert_true(l.is_braced(&"r"))
	assert_eq(l.canonical_placement(id), id, "same id shape as any ladder")
	assert_true(l.can_place(id))
	assert_has(_ladder_ids(l), id, "the spot cache is refreshed by bracing")
	assert_eq(l.apply_placements([id]), [id] as Array[String])
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(1, 0), {&"r": true, StringName(id): true}), 1, "climbable")
	var mid: Vector3 = l.spot_anchor("ladder", {"bottom": Vector2i(0, 0), "top": Vector2i(1, 0)})
	assert_true(mid.is_finite(), "the ghost has a place to stand")


func test_bracing_an_unknown_id_changes_nothing() -> void:
	var l := _rubble_by_a_wall()
	l.set_braced(&"nope")
	assert_false(l.is_braced(&"nope"))
	assert_eq(l.canonical_placement("ladder@0,0>1,0"), "")


func test_braced_rubble_by_a_higher_ledge_takes_a_ladder_either_way_round() -> void:
	# A rubble cell can be either end; a high rubble cell over a low floor works too.
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 0.0)
	l.add_floor(2, 0, 4, 2, 3.0)
	l.add_rubble(&"top", 2, 0, 4, 2)
	var id: String = "ladder@0,0>1,0"
	assert_eq(l.canonical_placement(id), "", "rubble at the top, unbraced")
	l.set_braced(&"top")
	assert_eq(l.canonical_placement(id), id, "braced")


# --- section A design ---------------------------------------------------------------------

func _c(p: Vector3) -> Vector2i:
	return DungeonLayout.cell_of(p.x, p.z)


func test_section_a_is_explorable_without_building() -> void:
	var l: DungeonLayout = S.build()
	var entrance: Vector2i = _c(S.SPAWN)
	assert_gt(l.path_length(entrance, _c(S.DEEP_POINT)), 0, "the deep end is reachable the long way")
	assert_gt(l.path_length(_c(S.DEEP_POINT), entrance), 0, "and you can always walk back")
	assert_gt(l.path_length(entrance, _c(Vector3(13, -3, -31))), 0, "the rubble (brace site) is reachable from the lower street")
	assert_gt(l.path_length(entrance, _c(Vector3(1, 0, -5))), 0, "the chasm's edge is reachable")


func test_section_a_has_about_five_minutes_of_walking() -> void:
	var l: DungeonLayout = S.build()
	var walkable: int = 0
	for c: Vector2i in l.cells:
		if l.walkable(c, {}):
			walkable += 1
	# ~4 m² per cell; at walk speed 3.2 m/s a full sweep with fights and building is ~5 minutes.
	assert_between(walkable, 200, 500, "%d walkable cells" % walkable)


# --- free building ------------------------------------------------------------------------

func _cliff() -> DungeonLayout:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, -3.0) # low cell (0,0)
	l.add_floor(2, 0, 4, 2, 0.0)  # high cell (1,0)
	return l


func test_ladder_spots_on_cliffs_only() -> void:
	var l := _cliff()
	var spots := l.ladder_spots()
	assert_eq(spots.size(), 1)
	assert_eq(spots[0]["bottom"], Vector2i(0, 0))
	assert_eq(spots[0]["top"], Vector2i(1, 0))
	var flat := DungeonLayout.new()
	flat.add_floor(0, 0, 4, 2, 0.0)
	assert_eq(flat.ladder_spots().size(), 0, "no cliff, no ladder")


func test_bridge_spots_span_one_to_three_pit_cells_between_level_floors() -> void:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 0.0)
	l.add_pit(2, 0, 8, 2)
	l.add_floor(8, 0, 10, 2, 0.0)
	var spots := l.bridge_spots()
	assert_eq(spots.size(), 1, "one 3-cell bridge (found from both ends, kept once)")
	assert_eq(spots[0]["id"], "bridge@0,0>4,0", "stored by its floor ends")
	var wide := DungeonLayout.new()
	wide.add_floor(0, 0, 2, 2, 0.0)
	wide.add_pit(2, 0, 10, 2)
	wide.add_floor(10, 0, 12, 2, 0.0)
	assert_eq(wide.bridge_spots().size(), 0, "4 pit cells is too far")


func test_door_spots_face_rock() -> void:
	var l := DungeonLayout.new()
	l.add_floor(0, 0, 2, 2, 0.0)
	assert_eq(l.door_spots().size(), 4, "rock on all four sides")
	l.no_build[Vector2i(0, 0)] = true
	assert_eq(l.door_spots().size(), 0)


func test_placements_apply_to_paths_and_roundtrip() -> void:
	var l := _cliff()
	var id: String = l.ladder_spots()[0]["id"]
	assert_eq(DungeonLayout.parse_placement(id), {"kind": "ladder", "a": Vector2i(0, 0), "b": Vector2i(1, 0)})
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(1, 0)), -1)
	l.apply_placements([id, "garbage", "bridge@x"])
	assert_eq(l.path_length(Vector2i(0, 0), Vector2i(1, 0), {StringName(id): true}), 1)
	assert_eq(l.ladder_spots().size(), 0, "that spot is taken")


func test_choose_spot_picks_the_one_ahead() -> void:
	var l := _cliff()
	var at_top := Vector3(3, 0, 1) # high cell, facing west (toward the drop)
	assert_false(l.choose_spot("ladder", at_top, Vector3(-1, 0, 0)).is_empty())
	assert_true(l.choose_spot("ladder", at_top, Vector3(1, 0, 0)).is_empty(), "facing away")
	assert_true(l.choose_spot("ladder", Vector3(13, 0, 1), Vector3(-1, 0, 0)).is_empty(), "too far")


func test_section_a_shortcuts_by_free_building() -> void:
	var l: DungeonLayout = S.build()
	var deep: Vector2i = _c(S.DEEP_POINT)
	var home: Vector2i = _c(S.SPAWN)
	var long_way: int = l.path_length(deep, home)
	# The bridge over the junction chasm and a ladder from the canal up into the junction.
	var bridge: String = S.SHORTCUT_BRIDGE
	var ladder: String = S.SHORTCUT_LADDER
	var ids: Array[String] = []
	for s: Dictionary in l.bridge_spots():
		ids.append(s["id"])
	assert_has(ids, bridge, "the chasm can be bridged")
	ids.clear()
	for s: Dictionary in l.ladder_spots():
		ids.append(s["id"])
	assert_has(ids, ladder, "the canal wall can take a ladder")
	l.apply_placements([bridge, ladder])
	var by_bridge: int = l.path_length(deep, home, {StringName(bridge): true})
	var by_ladder: int = l.path_length(deep, home, {StringName(ladder): true, S.BRACE: true})
	gut.p("way back: long %d, bridge %d, ladder %d (cells of 2 m)" % [long_way, by_bridge, by_ladder])
	assert_lt(by_bridge, long_way * 0.8, "the bridge cuts the trip back by 20%+")
	assert_lt(by_ladder, long_way * 0.8, "so does the ladder")
	assert_eq(l.path_length(deep, home, {StringName(ladder): true}), long_way, "the ladder's foot is behind the rubble")


func test_fun_rooms_are_reachable_and_the_loft_needs_a_ladder() -> void:
	var l: DungeonLayout = S.build()
	var home: Vector2i = _c(S.SPAWN)
	assert_gt(l.path_length(home, _c(Vector3(-12, 0, 24))), 0, "coffee house")
	assert_gt(l.path_length(home, _c(S.POTTER)), 0, "the potter's room")
	assert_gt(l.path_length(home, _c(Vector3(-8, -3, -48))), 0, "the nest")
	var loft: Vector2i = _c(S.LOFT_CHEST)
	assert_eq(l.path_length(home, loft), -1, "the loft is out of reach...")
	var spots: Array[String] = []
	for s: Dictionary in l.ladder_spots():
		if s["top"].x == -2 / 2 - 1 or l.cells[s["top"]]["h"] == S.LOFT_H:
			spots.append(s["id"])
	assert_false(spots.is_empty(), "...until a ladder goes up from the street")
	l.apply_placements([spots[0]])
	assert_gt(l.path_length(home, loft, {StringName(spots[0]): true}), 0)
	assert_true(l.door_spots().filter(func(d: Dictionary) -> bool: return l.no_build.has(d["cell"])).is_empty(),
		"no safe-room doors inside the nest")
