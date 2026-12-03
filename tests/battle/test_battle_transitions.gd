extends GutTest
## M05 Codex review: UI/engine transitions most likely to strand a battle or the input mode.

const BATTLE := preload("res://scenes/battle/battle.tscn")


func after_each() -> void:
	InputMode.reset()


func _make(auto: bool, party_override: Array[CharacterDef] = [], allow_retry: bool = false) -> BattleController:
	var b := BATTLE.instantiate() as BattleController
	b.auto_route = false
	b.allow_retry = allow_retry
	b.randomize_seed = false
	b.rng_seed = 5
	b.anim_speed = 12.0
	if not party_override.is_empty():
		b.party_override = party_override
	add_child_autofree(b)
	if auto:
		b.auto_play_party(true)
	return b


func _until(cond: Callable, frames: int = 900) -> bool:
	for i in frames:
		if cond.call():
			return true
		await wait_process_frames(1)
	return false


func _press(action: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait_process_frames(1)


func test_seed_used_is_reported_for_replay() -> void:
	var b := _make(false)
	assert_eq(b.seed_used(), 5, "explicit seed kept (0 is a valid seed too)")
	var r := BATTLE.instantiate() as BattleController
	r.auto_route = false
	r.randomize_seed = true
	add_child_autofree(r)
	assert_ne(r.seed_used(), -1, "randomised seed is recorded")


func test_rapid_confirm_during_playback_acts_once() -> void:
	var b := _make(false)
	assert_true(await _until(func() -> bool:
		var u: BattleUnit = b.engine().current_actor()
		return u and u.side == &"party" and not b.is_animating()))
	var actor: BattleUnit = b.engine().current_actor()
	await _press(&"ui_accept") # Attack
	await _press(&"ui_accept") # confirm first target
	for i in 6: # mash during playback
		await _press(&"ui_accept")
	var actions: int = b.action_count(actor)
	assert_eq(actions, 1, "mashing during playback didn't queue extra actions")


func test_rejected_action_keeps_the_menu() -> void:
	# Review #4: an action the engine rejects must not start playback.
	var b := _make(false)
	assert_true(await _until(func() -> bool:
		var u: BattleUnit = b.engine().current_actor()
		return u and u.side == &"party" and not b.is_animating()))
	await _press(&"ui_down") # Skills
	await _press(&"ui_accept")
	b.engine().current_actor().grit = 0 # becomes unaffordable after the menu was built
	await _press(&"ui_accept") # try to use the first skill
	await _press(&"ui_accept") # (confirm target if it got that far)
	assert_false(b.is_animating(), "no playback for a rejected action")
	assert_string_contains(b.message_text().to_lower(), "can't")


func test_party_with_no_legal_action_doesnt_stall() -> void:
	# Review #1: a hero with nothing usable gets an automatic pass, not a dead menu.
	var lonely := CharacterDef.new()
	lonely.id = &"lonely"
	lonely.display_name = "Lonely"
	lonely.max_hp = 999
	lonely.max_grit = 0
	lonely.speed = 99
	var pricey := AbilityDef.new()
	pricey.id = &"pricey"
	pricey.kind = &"skill"
	pricey.cost = 5
	lonely.abilities = [pricey]
	var b := _make(false, [lonely])
	assert_true(await _until(func() -> bool: return b.engine().current_actor() != null and b.engine().current_actor().side == &"enemy"),
		"the turn passed to the enemies")


func test_defeat_retry_runs_a_fresh_battle_and_reports_once() -> void:
	# Review #5/#8.
	var weak := CharacterDef.new()
	weak.id = &"weak"
	weak.display_name = "Weak"
	weak.max_hp = 1
	weak.abilities = [load("res://data/abilities/strike.tres")]
	var b := _make(true, [weak], true) # Retry: dev/test scenes only
	watch_signals(b)
	assert_true(await _until(func() -> bool: return b.defeat_panel().visible), "defeat shown")
	var first_engine: BattleEngine = b.engine()
	b.auto_play_party(false)
	b.retry_button().pressed.emit()
	await wait_process_frames(2)
	assert_ne(b.engine(), first_engine, "a fresh engine")
	assert_false(b.defeat_panel().visible)
	b.auto_play_party(true)
	assert_true(await _until(func() -> bool: return b.defeat_panel().visible), "the retry also ends")
	assert_true(await _until(func() -> bool: return get_signal_emit_count(b, "finished") > 0))
	assert_signal_emit_count(b, "finished", 1, "exactly one result")


func test_freeing_battle_mid_animation_under_a_menu_restores_exploration() -> void:
	# Review #7/#8.
	var b := _make(true)
	await wait_process_frames(10)
	var menu_token: int = InputMode.push(InputMode.MENU)
	b.free()
	assert_eq(InputMode.current(), InputMode.MENU)
	InputMode.release(menu_token)
	assert_eq(InputMode.current(), InputMode.EXPLORE, "exploration input resumes")
