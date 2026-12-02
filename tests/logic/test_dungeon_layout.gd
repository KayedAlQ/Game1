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


# --- section A design ---------------------------------------------------------------------

func _c(p: Vector3) -> Vector2i:
	return DungeonLayout.cell_of(p.x, p.z)


func test_section_a_is_explorable_without_building() -> void:
	var l: DungeonLayout = S.build()
	var entrance: Vector2i = _c(S.SPAWN)
	assert_gt(l.path_length(entrance, _c(S.DEEP_POINT)), 0, "the deep end is reachable the long way")
	assert_gt(l.path_length(_c(S.DEEP_POINT), entrance), 0, "and you can always walk back")
	assert_gt(l.path_length(entrance, _c(S.REST_SITE)), 0, "rest site reachable")
	assert_gt(l.path_length(entrance, _c(Vector3(13, -3, -31))), 0, "the rubble (brace site) is reachable from the lower street")
	assert_gt(l.path_length(entrance, _c(Vector3(1, 0, -3))), 0, "bridge site (junction side) reachable")


func test_each_shortcut_shortens_the_way_back() -> void:
	var l: DungeonLayout = S.build()
	var deep: Vector2i = _c(S.DEEP_POINT)
	var home: Vector2i = _c(S.SPAWN)
	var long_way: int = l.path_length(deep, home)
	var by_bridge: int = l.path_length(deep, home, {S.BRIDGE: true})
	var by_ladder: int = l.path_length(deep, home, {S.BRACE: true, S.LADDER: true})
	var ladder_no_brace: int = l.path_length(deep, home, {S.LADDER: true})
	gut.p("way back: long %d, bridge %d, ladder %d (cells of 2 m)" % [long_way, by_bridge, by_ladder])
	assert_lt(by_bridge, long_way * 0.8, "the bridge cuts the trip back by 20%+")
	assert_lt(by_ladder, long_way * 0.8, "so does the ladder")
	assert_eq(ladder_no_brace, long_way, "the ladder alone is unreachable until the rubble is braced")


func test_section_a_has_about_five_minutes_of_walking() -> void:
	var l: DungeonLayout = S.build()
	var walkable: int = 0
	for c: Vector2i in l.cells:
		if l.walkable(c, {}):
			walkable += 1
	# ~4 m² per cell; at walk speed 3.2 m/s a full sweep with fights and building is ~5 minutes.
	assert_between(walkable, 200, 500, "%d walkable cells" % walkable)
