extends GutTest
## The battle screen: full auto-played battle, command-menu gating, defeat panel.

const BATTLE := preload("res://scenes/battle/battle.tscn")
const STRIKE := preload("res://data/abilities/strike.tres")

var _results: Array[Dictionary] = []


func _on_bus(result: Dictionary) -> void:
	_results.append(result)


func before_each() -> void:
	_results.clear()
	EventBus.battle_finished.connect(_on_bus)


func after_each() -> void:
	EventBus.battle_finished.disconnect(_on_bus)
	InputMode.reset()


func _make(seed_value: int = 5) -> BattleController:
	var b: BattleController = BATTLE.instantiate()
	b.auto_route = false
	b.randomize_seed = false
	b.rng_seed = seed_value
	b.anim_speed = 12.0
	return b


func test_auto_battle_wins_and_reports_once() -> void:
	var b := _make()
	add_child(b)
	watch_signals(b)
	b.auto_play_party(true)
	await get_tree().process_frame
	assert_eq(InputMode.current(), InputMode.BATTLE, "BATTLE while running")
	await wait_for_signal(b.finished, 30.0)
	assert_signal_emit_count(b, "finished", 1)
	assert_eq(_results.size(), 1, "battle_finished once")
	var res: Dictionary = get_signal_parameters(b, "finished")[0]
	assert_eq(res["outcome"], &"victory")
	assert_same(_results[0], res, "same dictionary")
	assert_true(b.victory_panel().visible)
	b.free()
	assert_eq(InputMode.current(), InputMode.EXPLORE, "EXPLORE after exit")


func test_menu_disables_unaffordable_skill() -> void:
	var b := _make()
	add_child_autofree(b)
	await get_tree().process_frame
	var actor: BattleUnit = b.engine().current_actor()
	assert_eq(actor.side, &"party")
	var skills: Array[Dictionary] = b.menu_entries(&"skill")
	assert_gt(skills.size(), 0)
	assert_true(skills[0]["enabled"], "affordable at start")
	actor.grit = 0
	b.refresh_menu()
	skills = b.menu_entries(&"skill")
	for s in skills:
		assert_false(s["enabled"], "%s disabled at 0 grit" % s["name"])
	assert_false(b.menu_entries(&"main")[1]["enabled"], "Skills row disabled too")
	assert_true(b.menu_entries(&"main")[0]["enabled"], "Attack still enabled")


func test_defeat_shows_game_over_panel() -> void:
	var c := CharacterDef.new()
	c.id = &"tiny"
	c.display_name = "Humaid"
	c.max_hp = 1
	c.max_grit = 5
	c.attack = 1
	c.defense = 0
	c.speed = 1
	c.abilities = [STRIKE] as Array[AbilityDef]
	var b := _make()
	b.party_override = [c] as Array[CharacterDef]
	add_child_autofree(b)
	b.auto_play_party(true)
	await wait_for_signal(b.finished, 30.0)
	assert_eq(_results[0]["outcome"], &"defeat")
	assert_true(b.defeat_panel().visible, "defeat panel shown")
	assert_false(b.victory_panel().visible)


func test_field_battle_uses_and_keeps_carried_grit() -> void:
	GameState.reset()
	var humaid: CharacterDef = load("res://data/characters/humaid.tres")
	PartyVitals.set_grit(humaid, 3)
	PartyVitals.set_hp(humaid, 40)
	var b := _make()
	b.carry_vitals = true
	add_child(b)
	assert_eq(b.engine().state.party()[0].grit, 3, "starts with what he walked in with")
	assert_eq(b.engine().state.party()[0].hp, 40, "HP carried too")
	b.auto_play_party(true)
	await wait_for_signal(b.finished, 30.0)
	assert_lte(PartyVitals.grit(humaid), 3, "never refilled by a fight")
	assert_lte(PartyVitals.hp(humaid), 40, "HP never refilled by a fight")
	assert_true((GameState.data["vitals"] as Dictionary).has("humaid"), "written back")
	assert_gt(Progress.xp(), 0, "field victory earns XP")
	b.free()
	GameState.reset()


func test_test_battle_from_menu_starts_full() -> void:
	GameState.reset()
	var humaid: CharacterDef = load("res://data/characters/humaid.tres")
	PartyVitals.set_grit(humaid, 3)
	var b := _make()
	add_child(b)
	assert_eq(b.engine().state.party()[0].grit, humaid.max_grit)
	b.free()
	GameState.reset()


const DATE_CAKE := preload("res://data/abilities/date_cake.tres")


## Starts a field battle with `cakes` in the bag and eats one for real on the first party turn.
func _field_battle_eating_a_cake(cakes: int) -> BattleController:
	GameState.reset()
	Inventory.remove("date_cake", Inventory.count("date_cake"))
	Inventory.add("date_cake", cakes)
	var b := _make()
	b.carry_vitals = true
	add_child(b)
	for i in 400:
		if b.get("_phase") == BattleController.Phase.MENU:
			break
		await get_tree().process_frame
	var actor: BattleUnit = b.engine().current_actor()
	assert_eq(actor.side, &"party", "a party turn")
	b.call("_execute", DATE_CAKE, [actor] as Array[BattleUnit])
	assert_eq(int(b.engine().state.items["date_cake"]), cakes - 1, "eaten in the fight")
	assert_eq(Inventory.count("date_cake"), cakes, "the bag is only settled when the fight is won")
	return b


func test_field_victory_takes_the_eaten_cake_and_adds_loot() -> void:
	var b := await _field_battle_eating_a_cake(2)
	b.auto_play_party(true)
	await wait_for_signal(b.finished, 30.0)
	assert_eq(Inventory.count("date_cake"), 1, "the eaten cake is gone from the bag")
	assert_gt(Inventory.count("coral_stone"), 0, "crawler loot went into the bag")
	b.free()
	GameState.reset()


func test_consumption_is_measured_from_the_start_not_the_live_bag() -> void:
	var b := await _field_battle_eating_a_cake(2)
	Inventory.add("date_cake", 1) # the bag gains a cake before settlement
	b.auto_play_party(true)
	await wait_for_signal(b.finished, 30.0)
	assert_eq(Inventory.count("date_cake"), 2, "2 + 1 gained − 1 eaten; never 2 removed")
	b.free()
	GameState.reset()


func test_full_stack_loot_goes_to_the_storeroom_and_the_panel_says_so() -> void:
	GameState.reset()
	Inventory.add("coral_stone", Items.stack_max("coral_stone"))
	var b := _make()
	b.carry_vitals = true
	add_child(b)
	b.auto_play_party(true)
	await wait_for_signal(b.finished, 30.0)
	var stored: Dictionary = b.received()["stored"]
	assert_gt(int(stored.get("coral_stone", 0)), 0, "loot that didn't fit is kept, in storage")
	assert_eq(Storage.count("coral_stone"), int(stored.get("coral_stone", 0)))
	assert_eq(Inventory.count("coral_stone"), Items.stack_max("coral_stone"))
	var body: String = (b.victory_panel().get_child(0).get_node("Body") as Label).text
	assert_string_contains(body, "storeroom")
	assert_false(body.contains("Coral Stone x"), "the panel doesn't claim bag loot that never arrived")
	b.free()
	GameState.reset()


func test_defeat_and_retry_roll_the_attempt_back() -> void:
	var b := await _field_battle_eating_a_cake(2)
	b.call("_enter_end", &"defeat")
	assert_eq(Inventory.count("date_cake"), 2, "a lost attempt spends nothing")
	b.retry_button().pressed.emit()
	assert_eq(int(b.engine().state.items["date_cake"]), 2, "the retry starts with the same bag")
	b.call("_enter_end", &"defeat")
	b.continue_button().pressed.emit()
	assert_eq(Inventory.count("date_cake"), 2, "defeat: the bag is as it was before the fight")
	assert_eq(Progress.xp(), 0, "no XP for a defeat")
	b.free()
	GameState.reset()
