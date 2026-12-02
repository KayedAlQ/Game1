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


func test_field_battle_uses_the_bag_and_adds_loot() -> void:
	GameState.reset()
	Inventory.remove("date_cake", 3)
	Inventory.add("date_cake", 2)
	var b := _make()
	b.carry_vitals = true
	add_child(b)
	assert_eq(int(b.engine().state.items.get("date_cake", 0)), 2, "the bag's cakes, not the practice stock")
	b.engine().state.items["date_cake"] = 1 # one eaten during the fight
	b.auto_play_party(true)
	await wait_for_signal(b.finished, 30.0)
	assert_eq(Inventory.count("date_cake"), 1, "the eaten cake is gone from the bag")
	assert_gt(Inventory.count("coral_stone"), 0, "crawler loot went into the bag")
	b.free()
	GameState.reset()
