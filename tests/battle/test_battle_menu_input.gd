extends GutTest
## Drives the battle menus with real ui_* input events, the way a player would (the auto-play
## path used by other tests bypasses menus and targeting).

const BATTLE := preload("res://scenes/battle/battle.tscn")

var battle: BattleController


func before_each() -> void:
	battle = BATTLE.instantiate() as BattleController
	battle.auto_route = false
	battle.randomize_seed = false
	battle.rng_seed = 5
	battle.anim_speed = 12.0
	add_child_autofree(battle)
	await _until_party_menu()


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(2)


func _until_party_menu() -> void:
	for i in 600:
		var u: BattleUnit = battle.engine().current_actor()
		if u and u.side == &"party" and not battle.is_animating():
			return
		await wait_process_frames(1)
	fail_test("party menu never opened")


func _hp(i: int) -> int:
	return battle.engine().state.enemies()[i].hp


func _max(i: int) -> int:
	return battle.engine().state.enemies()[i].def.max_hp


func test_attack_second_enemy_with_cursor() -> void:
	var before := [_hp(0), _hp(1)]
	await _press(&"ui_accept") # Attack
	await _press(&"ui_right") # move to enemy 2
	await _press(&"ui_accept") # confirm
	for i in 120:
		if _hp(1) < before[1]:
			break
		await wait_process_frames(1)
	assert_lt(_hp(1), before[1], "the selected (second) enemy was hit")
	assert_eq(_hp(0), before[0], "the other enemy was untouched")


func test_cancel_from_targeting_spends_nothing() -> void:
	var actor: BattleUnit = battle.engine().current_actor()
	await _press(&"ui_accept") # Attack → targeting
	await _press(&"ui_cancel") # back out
	await wait_process_frames(5)
	assert_eq(battle.engine().current_actor(), actor, "still the same actor's turn")
	assert_eq(_hp(0), _max(0))
	assert_eq(_hp(1), _max(1))


func test_skills_submenu_opens_and_closes() -> void:
	await _press(&"ui_down") # Skills
	await _press(&"ui_accept") # open submenu
	var skills: Array[Dictionary] = battle.menu_entries(&"skill")
	assert_gt(skills.size(), 0, "actor has skills listed")
	await _press(&"ui_cancel") # back to main
	await _press(&"ui_accept") # main menu index reset to Attack → targeting
	await _press(&"ui_cancel")
	assert_eq(_hp(0), _max(0), "nothing happened by navigating")


func test_wasd_navigates_menus() -> void:
	# M05 playtest: menus also work with WASD (physical keys), alongside arrows/D-pad/stick.
	for pair: Array in [[&"ui_up", KEY_W], [&"ui_down", KEY_S], [&"ui_left", KEY_A], [&"ui_right", KEY_D]]:
		var ev := InputEventKey.new()
		ev.physical_keycode = pair[1]
		ev.pressed = true
		assert_true(ev.is_action(pair[0]), "%s answers to %s" % [pair[0], OS.get_keycode_string(pair[1])])
	var arrow := InputEventKey.new()
	arrow.physical_keycode = KEY_UP
	arrow.keycode = KEY_UP
	assert_true(arrow.is_action(&"ui_up"), "arrow keys still work")


func test_item_target_shows_who_gets_it() -> void:
	await _press(&"ui_down") # Skills
	await _press(&"ui_down") # Items
	await _press(&"ui_accept") # open Items
	await _press(&"ui_accept") # Date Cake → choose an ally
	var t: BattleUnit = battle.targeted()
	assert_not_null(t, "choosing a target")
	assert_eq(t.side, &"party", "date cake targets allies")
	assert_string_contains(battle.message_text(), t.def.display_name, "the target is named on screen")
	assert_string_contains(battle.party_row_name(t), "»", "the ally's panel is marked")
	await _press(&"ui_right")
	var t2: BattleUnit = battle.targeted()
	assert_ne(t2, t, "cursor moves to the next ally")
	assert_string_contains(battle.message_text(), t2.def.display_name)
	assert_false(battle.party_row_name(t).contains("»"), "old mark cleared")
	await _press(&"ui_cancel")
	assert_null(battle.targeted())
	assert_eq(battle.message_text(), "", "prompt cleared on cancel")
