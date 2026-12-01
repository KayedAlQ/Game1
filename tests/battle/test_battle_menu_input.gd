extends GutTest
## Drives the battle menus with real ui_* input events, the way a player would (the auto-play
## path used by other tests bypasses menus and targeting).

const BATTLE := preload("res://scenes/battle/battle.tscn")

var battle: BattleController


func before_each() -> void:
	battle = BATTLE.instantiate() as BattleController
	battle.auto_route = false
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
