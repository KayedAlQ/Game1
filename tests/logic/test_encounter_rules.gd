extends GutTest
## EncounterRules: who opens the battle. Player facing is a horizontal unit vector.


func test_strike_gives_advantage() -> void:
	assert_eq(EncounterRules.opening(true, Vector3.FORWARD, Vector3(0, 0, -1)), &"advantage")
	assert_eq(EncounterRules.opening(true, Vector3.FORWARD, Vector3(0, 0, 1)), &"advantage", "even from behind")


func test_contact_from_the_front_is_normal() -> void:
	# player faces -Z; enemy is in front (-Z)
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3(0, 0, -2)), &"normal")
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3(2, 0, 0)), &"normal", "from the side")


func test_contact_from_behind_is_ambush() -> void:
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3(0, 0, 2)), &"ambush")
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3(0.8, 0, 2)), &"ambush", "inside the rear arc")


func test_rear_arc_boundary() -> void:
	# Rear arc: angle from facing > 135° (M06 playtest: narrowed from 120°).
	var at_134 := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(134.0))
	var at_136 := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(136.0))
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, at_134), &"normal")
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, at_136), &"ambush")


func test_degenerate_vectors_are_normal() -> void:
	assert_eq(EncounterRules.opening(false, Vector3.ZERO, Vector3(0, 0, 2)), &"normal")
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3.ZERO), &"normal")


func test_outclassed_strike_is_a_rout() -> void:
	assert_eq(EncounterRules.opening(true, Vector3.FORWARD, Vector3(0, 0, -1), true), &"rout")
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3(0, 0, -1), true), &"normal",
		"plain contact is still a normal fight")


func test_level_gap_classes() -> void:
	assert_eq(LevelGap.classify(7, 2), &"outclassed", "5 above")
	assert_eq(LevelGap.classify(6, 2), &"even", "4 above")
	assert_eq(LevelGap.classify(2, 2), &"even")
	assert_eq(LevelGap.classify(1, 5), &"even", "4 below")
	assert_eq(LevelGap.classify(1, 6), &"deadly", "5 below")
