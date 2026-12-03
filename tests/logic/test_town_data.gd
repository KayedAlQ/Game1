extends GutTest
## M10 step 1: the town data (design/gdd/town-district.md R3–R5, DECISIONS 2026-12-03).


func test_eight_plots_in_the_well_quarter() -> void:
	var ds: Array[DistrictDef] = TownData.districts()
	assert_eq(ds.size(), 1)
	assert_eq(String(ds[0].id), "fereej_al_bir")
	assert_eq(ds[0].local_name, "Fereej al-Bir")
	assert_eq(TownData.plot_ids().size(), 9, "Kayed: 8 plots, plus the majlis's fixed plot (M13)")


func test_day_one_three_lived_in_houses_ten_people() -> void:
	var houses: int = 0
	var people: int = 0
	for id: String in TownData.plot_ids():
		var p: PlotDef = TownData.plot(id)
		if p.start_lived_in:
			houses += 1
			people += p.start_people
			assert_ne(String(p.start_building), "", "a lived-in plot has a house")
	assert_eq(houses, 3)
	assert_eq(people, 10)


func test_every_plot_takes_at_least_two_buildings_of_its_exact_size() -> void:
	for id: String in TownData.plot_ids():
		if TownData.plot(id).fixed:
			assert_eq(TownRules.fitting_buildings(id), ["majlis"], "the majlis plot takes only the majlis")
			continue
		assert_gte(TownRules.fitting_buildings(id).size(), 2, id)


func test_start_buildings_fit_their_plots() -> void:
	for id: String in TownData.plot_ids():
		var p: PlotDef = TownData.plot(id)
		if p.start_building != &"":
			assert_true(TownRules.fits(id, String(p.start_building)), id)


func test_buildings_are_complete_and_cost_known_items() -> void:
	assert_eq(TownData.building_ids().size(), 10, "8 from day 1 + the arish seat a checklist reward unlocks + the majlis (M13)")
	for id: String in TownData.building_ids():
		var b: BuildingDef = TownData.building(id)
		assert_not_null(b, id)
		assert_eq(String(b.id), id)
		assert_true(b.size in TownData.SIZES, id)
		assert_false(b.cost.is_empty(), id)
		for item: Variant in b.cost:
			assert_true(Items.exists(String(item)), "%s costs a known item" % id)


func test_work_points_by_size() -> void:
	assert_eq(TownData.work_points(TownData.building("house_coral")), 4)
	assert_eq(TownData.work_points(TownData.building("house_barjeel")), 8)
	assert_eq(TownData.work_points(TownData.building("garden_dates")), 12)


func test_workers_ustad_juma_and_hamdan_lead() -> void:
	# M12: the stand-in helper neighbours are real residents now (tests/logic/test_residents.gd).
	assert_eq(TownData.builder_ids(), ["juma"] as Array[String])
	assert_eq(TownData.lead_ids(&"falaj_keeper"), ["hamdan"] as Array[String])
	assert_eq(TownData.worker("juma").display_name, "Ustad Juma")
	assert_eq(TownData.helper_ids().size(), 0)


func test_unknown_ids() -> void:
	assert_null(TownData.building("palace"))
	assert_null(TownData.building("../x"))
	assert_null(TownData.plot("fb_plot_99"))
	assert_null(TownData.worker("nobody"))
