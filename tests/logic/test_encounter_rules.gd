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
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3(0.8, 0, 2)), &"ambush", "inside the rear third")


func test_rear_arc_boundary() -> void:
	# Rear arc = the back 120° (angle from facing > 120°).
	var at_119 := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(119.0))
	var at_121 := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(121.0))
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, at_119), &"normal")
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, at_121), &"ambush")


func test_degenerate_vectors_are_normal() -> void:
	assert_eq(EncounterRules.opening(false, Vector3.ZERO, Vector3(0, 0, 2)), &"normal")
	assert_eq(EncounterRules.opening(false, Vector3.FORWARD, Vector3.ZERO), &"normal")
