extends GutTest
## M11 step 1: the falaj grid and the water solver (design/gdd/falaj-routing.md R1–R5, F1–F4).
## Grids here are small synthetic districts; destinations are given as cell lists.

const N := FalajGrid.N
const E := FalajGrid.E
const S := FalajGrid.S
const W := FalajGrid.W


## A 10 × 10 grid; one head at (0, 5); the Well at (9, 5).
func _grid() -> DistrictDef:
	var d := DistrictDef.new()
	d.grid_origin = Vector3.ZERO
	d.grid_size = Vector2i(10, 10)
	d.cell_size = 2.0
	var heads: Array[Vector2i] = [Vector2i(0, 5)]
	d.falaj_heads = heads
	d.well_cell = Vector2i(9, 5)
	d.head_capacity = 6
	return d


## A straight run along row j from i0 to i1 (inclusive), east-west openings.
func _run(pieces: Dictionary, j: int, i0: int, i1: int) -> void:
	for i in range(i0, i1 + 1):
		pieces[FalajGrid.cell_id(Vector2i(i, j))] = {"k": "s", "o": E | W}


func _dest(id: String, cells: Array) -> Dictionary:
	var out: Array[Vector2i] = []
	for c: Vector2i in cells:
		out.append(c)
	return {"id": id, "cells": out}


func test_cell_ids_round_trip() -> void:
	assert_eq(FalajGrid.cell_id(Vector2i(4, 7)), "4,7")
	assert_eq(FalajGrid.parse(" 4,7"), Vector2i(-1, -1), "strict format")
	assert_eq(FalajGrid.parse("4,7"), Vector2i(4, 7))
	assert_eq(FalajGrid.parse("x"), Vector2i(-1, -1))


func test_dir_bits_and_neighbours() -> void:
	assert_eq(FalajGrid.dir_bit(Vector2i(2, 2), Vector2i(2, 3)), N)
	assert_eq(FalajGrid.dir_bit(Vector2i(2, 2), Vector2i(3, 2)), E)
	assert_eq(FalajGrid.dir_bit(Vector2i(2, 2), Vector2i(4, 2)), 0, "not neighbours")
	assert_eq(FalajGrid.opposite(N), S)
	assert_eq(FalajGrid.kind_of({"k": "s", "o": E | W}), "straight")
	assert_eq(FalajGrid.kind_of({"k": "s", "o": N | E}), "corner")
	assert_eq(FalajGrid.kind_of({"k": "s", "o": N | E | S}), "split")
	assert_eq(FalajGrid.kind_of({"k": "s", "o": E}), "end")
	assert_eq(FalajGrid.kind_of({"k": "g", "o": E | W}), "gate")
	assert_eq(FalajGrid.kind_of({"k": "c", "o": 15}), "cistern")


func test_water_runs_from_the_head_through_connected_pieces() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 4)
	var r: Dictionary = WaterNetwork.solve(_grid(), p, [], [])
	for i in range(1, 5):
		assert_true(r["wet"].has("%d,5" % i))


func test_unconnected_openings_carry_nothing() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 2)
	p["3,5"] = {"k": "s", "o": N | S} # turned the wrong way: no opening toward 2,5
	p["4,5"] = {"k": "s", "o": E | W}
	var r: Dictionary = WaterNetwork.solve(_grid(), p, [], [])
	assert_true(r["wet"].has("2,5"))
	assert_false(r["wet"].has("3,5"))
	assert_false(r["wet"].has("4,5"), "disconnected pieces are dry")


func test_split_wets_every_branch_and_loops_finish() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 2)
	p["3,5"] = {"k": "s", "o": W | E | N}
	_run(p, 5, 4, 5)
	p["3,6"] = {"k": "s", "o": S | E}
	p["4,6"] = {"k": "s", "o": W | S}
	p["4,5"] = {"k": "s", "o": W | E | N} # closes a loop 3,5 → 3,6 → 4,6 → 4,5
	var r: Dictionary = WaterNetwork.solve(_grid(), p, [], [])
	for id: String in ["3,6", "4,6", "4,5", "5,5"]:
		assert_true(r["wet"].has(id), id)


func test_closed_gate_stops_water_beyond_it() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 2)
	p["3,5"] = {"k": "g", "o": E | W}
	_run(p, 5, 4, 5)
	var r: Dictionary = WaterNetwork.solve(_grid(), p, ["3,5"], [])
	assert_true(r["wet"].has("3,5"), "water stands at the gate")
	assert_false(r["wet"].has("4,5"))
	r = WaterNetwork.solve(_grid(), p, [], [])
	assert_true(r["wet"].has("5,5"), "open gate passes")


func test_buildings_beside_a_wet_channel_are_wet_others_dry() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 5)
	var dests: Array = [_dest("near", [Vector2i(3, 6), Vector2i(3, 7)]), _dest("far", [Vector2i(3, 9)])]
	var r: Dictionary = WaterNetwork.solve(_grid(), p, [], dests)
	assert_true(r["served"].has("near"))
	assert_false(r["served"].has("far"))
	assert_true(r["reached"].has("near"))
	assert_eq(r["coverage"], 0.5)
	assert_true(r["has_needs"])


func test_cistern_waters_plots_within_two_cells() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 2)
	p["3,5"] = {"k": "c", "o": 15}
	var r: Dictionary = WaterNetwork.solve(_grid(), p, [], [_dest("two_away", [Vector2i(3, 7)]), _dest("three_away", [Vector2i(3, 8)])])
	assert_true(r["served"].has("two_away"), "Kayed: a cistern waters plots within 2 cells")
	assert_false(r["served"].has("three_away"))


func test_water_to_the_well() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 8)
	var r: Dictionary = WaterNetwork.solve(_grid(), p, [], [])
	assert_true(r["well"], "a wet channel leading into the Well")
	p["8,5"] = {"k": "s", "o": W | N}
	r = WaterNetwork.solve(_grid(), p, [], [])
	assert_false(r["well"], "beside it but not opening into it")


func test_head_capacity_nearest_first_the_well_takes_a_place() -> void:
	# GDD F2b, scaled to C = 3: houses at channel distance 1, 3 and 8; the Well is reached from the
	# cell at distance 8 too and sorts after a house on a tie.
	var d := _grid()
	d.head_capacity = 3
	var p: Dictionary = {}
	_run(p, 5, 1, 8)
	var dests: Array = [_dest("h1", [Vector2i(1, 6)]), _dest("h2", [Vector2i(3, 6)]), _dest("h3", [Vector2i(8, 6)])]
	var r: Dictionary = WaterNetwork.solve(d, p, [], dests)
	assert_true(r["served"].has("h1") and r["served"].has("h2") and r["served"].has("h3"))
	assert_eq(r["head_count"]["0,5"], 3)
	assert_false(r["well"], "the head is full before the Well")
	assert_true(r["well_full"])
	d.head_capacity = 4
	r = WaterNetwork.solve(d, p, [], dests)
	assert_true(r["well"], "with a place left, water reaches the Well")


func test_full_head_leaves_the_furthest_dry_and_says_so() -> void:
	var d := _grid()
	d.head_capacity = 2
	var p: Dictionary = {}
	_run(p, 5, 1, 6)
	var dests: Array = [_dest("a", [Vector2i(1, 6)]), _dest("b", [Vector2i(3, 6)]), _dest("c", [Vector2i(6, 6)])]
	var r: Dictionary = WaterNetwork.solve(d, p, [], dests)
	assert_true(r["served"].has("a") and r["served"].has("b"))
	assert_false(r["served"].has("c"))
	assert_true(r["full"].has("c"), "dry because the head is full, not because no water reaches it")


func test_the_well_counts_against_the_head() -> void:
	var d := _grid()
	d.head_capacity = 1
	var p: Dictionary = {}
	_run(p, 5, 1, 8)
	var r: Dictionary = WaterNetwork.solve(d, p, [], [_dest("far_house", [Vector2i(8, 4)])])
	# far_house is reached at distance 8, the Well at 9 → the house takes the one place.
	assert_true(r["served"].has("far_house"))
	assert_false(r["well"], "no place left for the Well")
	assert_true(r["well_full"])


func test_solve_never_mutates_its_input() -> void:
	var p: Dictionary = {}
	_run(p, 5, 1, 3)
	var before: Dictionary = p.duplicate(true)
	var closed: Array = ["2,5"]
	WaterNetwork.solve(_grid(), p, closed, [])
	assert_eq(p, before)
	assert_eq(closed, ["2,5"])


func test_well_quarter_grid_and_plot_cells() -> void:
	var d: DistrictDef = TownData.districts()[0]
	assert_eq(d.grid_size, Vector2i(15, 38))
	assert_eq(FalajGrid.cell_center(d, d.well_cell), Vector3(0, 0, 0), "the Well sits in its cell")
	var cells: Array[Vector2i] = FalajGrid.plot_cells(d, TownData.plot("fb_plot_2")) # medium, 8 × 8 at (-8, -26)
	assert_eq(cells.size(), 9, "the cells whose centres lie inside the lot")
	for c: Vector2i in cells:
		assert_true(FalajGrid.is_plot_cell(d, c))
	assert_false(FalajGrid.is_routing_cell(d, d.well_cell), "the Well is not a routing cell")
	assert_false(FalajGrid.is_routing_cell(d, d.falaj_heads[0]))
	assert_true(FalajGrid.is_routing_cell(d, Vector2i(7, 20)), "the street")
	assert_eq(FalajGrid.cell_at(d, Vector3(0.6, 0, -27.4)), Vector2i(7, 20))
