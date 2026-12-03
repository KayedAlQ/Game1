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
func _field_battle_eating_a_cake(cakes: int, allow_retry: bool = false) -> BattleController:
	GameState.reset()
	Inventory.remove("date_cake", Inventory.count("date_cake"))
	Inventory.add("date_cake", cakes)
	var b := _make()
	b.carry_vitals = true
	b.allow_retry = allow_retry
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
	# Retry is a dev/test-scene feature (allow_retry); a lost attempt still spends nothing.
	var b := await _field_battle_eating_a_cake(2, true)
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


# --- No Retry after a field loss (Kayed 2026-12-03, design/gdd/combat.md R8) ----------------

func _defeat_buttons(b: BattleController) -> PackedStringArray:
	var out: PackedStringArray = []
	for c: Node in b.defeat_panel().get_child(0).get_children():
		if c is Button:
			out.append((c as Button).text)
	return out


func test_a_battle_offers_no_retry_unless_the_scene_allows_it() -> void:
	var b := _make()
	add_child_autofree(b)
	await get_tree().process_frame
	b.call("_enter_end", &"defeat")
	assert_null(b.retry_button(), "no Retry by default")
	assert_eq(_defeat_buttons(b), PackedStringArray(["Continue"]))


func test_a_field_battle_never_offers_retry_and_a_loss_goes_to_game_over() -> void:
	GameState.reset()
	SceneRouter.navigate = false
	SceneRouter.clear_handoff()
	Calendar.take_game_over_reason()
	var token: int = SceneRouter.start_battle(load("res://data/encounters/crawlers_two.tres"), &"normal",
		&"crawler_a", "res://scenes/dungeon/test_room.tscn", Vector3.ZERO, 0.0)
	assert_ne(token, 0)
	var b := _make()
	b.allow_retry = true # even a scene flagged for Retry: a real field battle never offers it
	add_child_autofree(b)
	await get_tree().process_frame
	b.call("_enter_end", &"defeat")
	assert_null(b.retry_button(), "no Retry after a field loss")
	assert_eq(_defeat_buttons(b), PackedStringArray(["Continue"]))
	b.continue_button().pressed.emit()
	assert_eq(Calendar.take_game_over_reason(), &"defeat", "the loss goes the defeat/rewind path")
	assert_eq(SceneRouter.last_destination(), SceneRouter.GAME_OVER_SCENE)
	SceneRouter.navigate = true
	SceneRouter.clear_handoff()
	GameState.reset()


func test_the_practice_battle_scene_keeps_retry() -> void:
	var b: BattleController = (load("res://scenes/battle/practice_battle.tscn") as PackedScene).instantiate()
	b.auto_route = false
	b.randomize_seed = false
	b.anim_speed = 12.0
	add_child_autofree(b)
	await get_tree().process_frame
	assert_true(b.allow_retry)
	b.call("_enter_end", &"defeat")
	assert_not_null(b.retry_button())
	assert_true(b.retry_button().visible)


func test_the_boot_menu_practice_battle_uses_the_practice_scene() -> void:
	var consts: Dictionary = (load("res://scripts/main/boot.gd") as GDScript).get_script_constant_map()
	assert_eq(consts.get("BATTLE_SCENE", ""), "res://scenes/battle/practice_battle.tscn")
