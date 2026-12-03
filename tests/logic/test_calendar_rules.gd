extends GutTest
## CalendarRules: dates, slots, rollover, weeks, summer, activity rules, moon.


func test_day_one_is_first_of_september() -> void:
	assert_eq(CalendarRules.date_of(1), {"month": 9, "dom": 1})
	assert_eq(CalendarRules.date_of(30), {"month": 9, "dom": 30})
	assert_eq(CalendarRules.date_of(31), {"month": 10, "dom": 1})
	assert_eq(CalendarRules.date_of(122), {"month": 12, "dom": 31})
	assert_eq(CalendarRules.date_of(123), {"month": 1, "dom": 1}, "rolls into the new year")
	assert_eq(CalendarRules.date_label(45), "15 Oct")


func test_slots_roll_over_at_night() -> void:
	assert_eq(CalendarRules.next_slot(3, &"morning"), {"day": 3, "slot": &"afternoon"})
	assert_eq(CalendarRules.next_slot(3, &"afternoon"), {"day": 3, "slot": &"evening"})
	assert_eq(CalendarRules.next_slot(3, &"evening"), {"day": 3, "slot": &"night"})
	assert_eq(CalendarRules.next_slot(3, &"night"), {"day": 4, "slot": &"morning"})
	assert_eq(CalendarRules.next_slot(3, &"bogus"), {"day": 3, "slot": &"afternoon"}, "unknown = morning")


func test_weeks() -> void:
	assert_true(CalendarRules.is_week_start(1))
	assert_false(CalendarRules.is_week_start(7))
	assert_true(CalendarRules.is_week_start(8))
	assert_eq(CalendarRules.week_of(7), 1)
	assert_eq(CalendarRules.week_of(8), 2)


func test_summer_is_may_to_september() -> void:
	assert_true(CalendarRules.is_summer(1), "September")
	assert_false(CalendarRules.is_summer(31), "October")
	assert_false(CalendarRules.is_summer(123), "January")


func test_summer_afternoon_blocks_outdoor_work_only() -> void:
	assert_ne(CalendarRules.can_do(&"town_outdoor", 1, &"afternoon"), "", "too hot")
	assert_eq(CalendarRules.can_do(&"town_outdoor", 1, &"morning"), "")
	assert_eq(CalendarRules.can_do(&"town_indoor", 1, &"afternoon"), "", "indoor is fine")
	assert_eq(CalendarRules.can_do(&"town_outdoor", 31, &"afternoon"), "", "October afternoon is fine")


func test_slot_rules() -> void:
	assert_eq(CalendarRules.can_do(&"dungeon", 1, &"morning"), "")
	assert_ne(CalendarRules.can_do(&"dungeon", 1, &"afternoon"), "", "delves start in the morning only")
	assert_ne(CalendarRules.can_do(&"dungeon", 1, &"evening"), "", "a trip down takes the day")
	assert_ne(CalendarRules.can_do(&"town_indoor", 1, &"night"), "", "night is for rest")
	assert_eq(CalendarRules.can_do(&"social", 1, &"evening"), "")
	assert_ne(CalendarRules.can_do(&"social", 1, &"morning"), "", "the majlis meets in the evening")
	assert_eq(CalendarRules.can_do(&"sleep", 1, &"morning"), "", "you can always go to bed")
	assert_ne(CalendarRules.can_do(&"juggling", 1, &"morning"), "", "unknown activity")


func test_well_refusal_says_it_is_entered_in_the_morning() -> void:
	# Kayed 2026-12-03 (design/gdd/calendar.md R12): delves start in the morning only.
	for slot: StringName in [&"afternoon", &"evening", &"night"]:
		assert_eq(CalendarRules.can_do(&"dungeon", 1, slot), "The Well is entered in the morning.", String(slot))


func test_slot_cost() -> void:
	assert_eq(CalendarRules.slot_cost(&"town_outdoor"), 1)
	assert_eq(CalendarRules.slot_cost(&"town_indoor"), 1)
	assert_eq(CalendarRules.slot_cost(&"social"), 1)
	assert_eq(CalendarRules.slot_cost(&"dungeon"), 0, "the trip ends when you come back up")


func test_moon() -> void:
	assert_almost_eq(CalendarRules.moon_illumination(45, 45), 1.0, 0.001, "full on the night")
	assert_lt(CalendarRules.moon_illumination(31, 45), 0.1, "about new two weeks before")
	assert_gt(CalendarRules.moon_illumination(40, 45), CalendarRules.moon_illumination(35, 45), "waxing")


func test_deadline() -> void:
	assert_false(CalendarRules.deadline_missed(45, 45, false), "the moon night itself is still yours")
	assert_true(CalendarRules.deadline_missed(46, 45, false))
	assert_false(CalendarRules.deadline_missed(46, 45, true), "done in time")
