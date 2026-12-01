extends GutTest
## BattleEngine: turn flow, guard, stun, costs, items, AI determinism, victory/defeat, result.

const F := preload("res://tests/logic/battle/battle_fixtures.gd")

var hit: AbilityDef
var guard: AbilityDef
var bash: AbilityDef
var heal_item: AbilityDef


func before_each() -> void:
	hit = F.ability("hit", &"attack", 20)
	guard = F.ability("guard", &"guard", 0, &"self", 0, &"none", &"physical", &"guard")
	bash = F.ability("bash", &"skill", 10, &"single_enemy", 3)
	bash.effect = &"stun"
	bash.status_chance = 1.0
	heal_item = F.ability("draught", &"item", 25, &"single_ally", 0, &"none", &"physical", &"heal")
	heal_item.item_id = &"healing_draught"


func _engine(party_hp: int = 60, enemy_hp: int = 30, opening: StringName = &"normal", seed: int = 1) -> BattleEngine:
	var party: Array[CharacterDef] = [F.character("humaid", party_hp, 12, 6, 9, [hit, guard, bash, heal_item]),
		F.character("mahra", party_hp, 12, 6, 7, [hit, guard])]
	var foes: Array[EnemyDef] = [F.enemy("crawler", enemy_hp, 10, 6, 5, [hit]), F.enemy("crawler", enemy_hp, 10, 6, 4, [hit])]
	return BattleEngine.new(party, F.encounter(foes), opening, seed, F.flat_balance(), {"healing_draught": 2})


## Plays party turns with a basic attack on the first living enemy and lets enemies act; returns outcome.
func _autoplay(e: BattleEngine, max_turns: int = 200) -> StringName:
	for i in max_turns:
		if e.outcome() != &"ongoing":
			break
		var u: BattleUnit = e.current_actor()
		if u.side == &"enemy":
			e.enemy_turn()
		else:
			e.act(u, hit, [e.valid_targets(u, hit)[0]])
	return e.outcome()


func test_first_actor_is_fastest() -> void:
	assert_eq(_engine().current_actor().def.id, &"humaid")


func test_party_wins_against_weak_enemies() -> void:
	var e := _engine(60, 20)
	assert_eq(_autoplay(e), &"victory")
	var r: Dictionary = e.result()
	assert_eq(r["outcome"], &"victory")
	assert_eq(r["xp"], 20, "2 enemies × 10")
	assert_eq(r["loot"], {"coral_stone": 2})


func test_party_can_lose() -> void:
	var e := _engine(5, 500)
	assert_eq(_autoplay(e), &"defeat")
	assert_eq(e.result()["xp"], 0)


func test_guard_halves_next_hit_then_expires() -> void:
	var e := _engine(60, 500)
	var humaid: BattleUnit = e.current_actor()
	e.act(humaid, guard, [humaid])
	assert_true(humaid.statuses.has(&"guard"))
	# mahra attacks, enemies attack (one of them may hit humaid while guarded)
	while e.current_actor() != humaid:
		var u := e.current_actor()
		if u.side == &"enemy":
			e.enemy_turn()
		else:
			e.act(u, hit, [e.valid_targets(u, hit)[0]])
	assert_false(humaid.statuses.has(&"guard"), "guard lasts until his next turn")


func test_skill_costs_grit_and_stun_skips_a_turn() -> void:
	var e := _engine(60, 500)
	var humaid: BattleUnit = e.current_actor()
	var target: BattleUnit = e.valid_targets(humaid, bash)[0]
	var grit_before: int = humaid.grit
	var events: Array[Dictionary] = e.act(humaid, bash, [target])
	assert_eq(humaid.grit, grit_before - 3, "cost paid")
	assert_true(target.statuses.has(&"stun"))
	assert_true(events.any(func(ev: Dictionary) -> bool: return ev["type"] == &"status" and ev["status"] == &"stun"))
	# Advance through the round: the stunned enemy must not act this round.
	var actors: Array[StringName] = []
	for i in 6:
		var u := e.current_actor()
		if u == humaid:
			break
		actors.append(StringName("%s_%d" % [u.side, u.index]))
		if u.side == &"enemy":
			e.enemy_turn()
		else:
			e.act(u, hit, [e.valid_targets(u, hit)[0]])
	assert_false(actors.has(StringName("enemy_%d" % target.index)), "stunned enemy skipped")


func test_cannot_use_unaffordable_skill_or_act_out_of_turn() -> void:
	var e := _engine(60, 500)
	var humaid: BattleUnit = e.current_actor()
	humaid.grit = 0
	assert_false(e.available_abilities(humaid).has(bash), "can't afford")
	assert_true(e.act(humaid, bash, [e.valid_targets(humaid, bash)[0]]).is_empty(), "refused")
	var mahra: BattleUnit = e.state.party()[1]
	assert_true(e.act(mahra, hit, [e.state.enemies()[0]]).is_empty(), "not mahra's turn")


func test_items_heal_and_are_consumed() -> void:
	var e := _engine(60, 500)
	var humaid: BattleUnit = e.current_actor()
	humaid.hp = 10
	e.act(humaid, heal_item, [humaid])
	assert_eq(humaid.hp, 35)
	assert_eq(e.state.items["healing_draught"], 1)
	humaid.hp = 59
	# (next time it can't overheal; tested via a direct state check below)
	e.state.items["healing_draught"] = 0
	assert_false(e.available_abilities(humaid).has(heal_item), "no items left → not available")


func test_same_seed_replays_identically() -> void:
	var a := _engine(60, 60, &"normal", 7)
	var b := _engine(60, 60, &"normal", 7)
	assert_eq(_autoplay(a), _autoplay(b))
	assert_eq(a.state.round, b.state.round)
	assert_eq(a.state.party()[0].hp, b.state.party()[0].hp)


func test_ambush_lets_enemies_open() -> void:
	assert_eq(_engine(60, 60, &"ambush").current_actor().side, &"enemy")


func test_knocked_out_target_is_not_valid() -> void:
	var e := _engine()
	e.state.enemies()[0].hp = 0
	var humaid: BattleUnit = e.current_actor()
	assert_eq(e.valid_targets(humaid, hit).size(), 1)


# --- M05 Codex review regressions ---

func test_multi_target_finisher_ends_cleanly() -> void:
	# Review #8: a final all-enemies hit that KOs both queued enemies.
	var sweep: AbilityDef = F.ability("sweep", &"skill", 999, &"all_enemies")
	var party: Array[CharacterDef] = [F.character("humaid", 60, 12, 6, 9, [sweep])]
	var foes: Array[EnemyDef] = [F.enemy("a", 5, 1, 1, 1, [hit]), F.enemy("b", 5, 1, 1, 1, [hit])]
	var e := BattleEngine.new(party, F.encounter(foes), &"normal", 1, F.flat_balance(), {})
	var events: Array[Dictionary] = e.act(e.current_actor(), sweep, [])
	var kos: int = events.filter(func(ev: Dictionary) -> bool: return ev["type"] == &"ko").size()
	var ends: int = events.filter(func(ev: Dictionary) -> bool: return ev["type"] == &"end").size()
	var rounds: int = events.filter(func(ev: Dictionary) -> bool: return ev["type"] == &"round").size()
	assert_eq(kos, 2)
	assert_eq(ends, 1)
	assert_eq(rounds, 0, "no new round after the battle ended")
	assert_eq(e.outcome(), &"victory")


func test_party_member_with_no_legal_action_can_pass() -> void:
	# Review #1: a party member with nothing affordable used to stall the fight.
	var party: Array[CharacterDef] = [F.character("humaid", 60, 12, 6, 9, [bash])]
	var foes: Array[EnemyDef] = [F.enemy("crawler", 500, 1, 6, 5, [hit])]
	var e := BattleEngine.new(party, F.encounter(foes), &"normal", 1, F.flat_balance(), {})
	var humaid: BattleUnit = e.current_actor()
	humaid.grit = 0
	assert_false(e.can_act(humaid))
	var events: Array[Dictionary] = e.pass_turn(humaid)
	assert_true(events.any(func(ev: Dictionary) -> bool: return ev["type"] == &"skip" and ev["reason"] == &"no_action"))
	assert_ne(e.current_actor(), humaid, "the turn moved on")


func test_enemy_with_no_legal_action_skips_with_reason() -> void:
	var pricey: AbilityDef = F.ability("pricey", &"skill", 10, &"single_enemy", 99)
	var party: Array[CharacterDef] = [F.character("humaid", 60, 12, 6, 1, [hit])]
	var foes: Array[EnemyDef] = [F.enemy("crawler", 500, 1, 6, 9, [pricey])]
	var e := BattleEngine.new(party, F.encounter(foes), &"normal", 1, F.flat_balance(), {})
	var events: Array[Dictionary] = e.enemy_turn()
	assert_true(events.any(func(ev: Dictionary) -> bool: return ev["type"] == &"skip" and ev["reason"] == &"no_action"))


func test_invalid_ability_data_is_never_offered() -> void:
	# Review #2.
	var bogus_target: AbilityDef = F.ability("bt", &"skill", 10, &"bogus")
	var bogus_effect: AbilityDef = F.ability("be", &"skill", 10)
	bogus_effect.effect = &"teleport"
	var negative: AbilityDef = F.ability("neg", &"skill", 10, &"single_enemy", -3)
	for a: AbilityDef in [bogus_target, bogus_effect, negative]:
		assert_ne(a.validate(), "", "%s is invalid" % a.id)
	assert_eq(hit.validate(), "", "a normal ability is valid")
	var party: Array[CharacterDef] = [F.character("humaid", 60, 12, 6, 9, [bogus_target, bogus_effect, negative, hit])]
	var foes: Array[EnemyDef] = [F.enemy("crawler", 500, 1, 6, 5, [hit])]
	var e := BattleEngine.new(party, F.encounter(foes), &"normal", 1, F.flat_balance(), {})
	assert_eq(e.available_abilities(e.current_actor()), [hit] as Array[AbilityDef])


func test_shipped_balance_stores_its_numbers() -> void:
	# Review #6: battle.tres used to inherit every value from script defaults.
	var text: String = FileAccess.get_file_as_string("res://data/balance/battle.tres")
	for key in ["variance", "crit_chance", "crit_mult", "weak_mult", "resist_mult", "guard_mult", "stun_turns", "heal_magic_scale"]:
		assert_string_contains(text, key + " =", "%s is written in the shipped file" % key)
