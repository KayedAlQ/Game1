extends GutTest
## The shipped .tres data loads, references shared ability files, and gives a fair fight:
## the M05 test party beats two Rot-crawlers with basic play, but not trivially.

const PARTY_PATHS := ["res://data/characters/humaid.tres", "res://data/characters/mahra.tres", "res://data/characters/kayed.tres"]


func _party() -> Array[CharacterDef]:
	var out: Array[CharacterDef] = []
	for p: String in PARTY_PATHS:
		out.append(load(p) as CharacterDef)
	return out


func test_data_loads_and_shares_abilities() -> void:
	var party: Array[CharacterDef] = _party()
	for c in party:
		assert_not_null(c)
		assert_gt(c.abilities.size(), 2)
	assert_eq(party[0].abilities[0].resource_path, "res://data/abilities/strike.tres", "referenced, not embedded")
	assert_same(party[0].abilities[0], party[1].abilities[0], "one shared Strike")
	var enc := load("res://data/encounters/crawlers_two.tres") as EncounterDef
	assert_eq(enc.enemies.size(), 2)
	assert_eq(enc.enemies[0].resource_path, "res://data/enemies/rot_crawler.tres")
	assert_not_null(load("res://data/balance/battle.tres") as BattleBalance)


func test_encounter_total_loot_is_the_enemies_loot_summed() -> void:
	# design/gdd/combat.md F8: rout loot = same sum as victory loot (one loot table: EnemyDef.loot).
	var enc := load("res://data/encounters/crawlers_two.tres") as EncounterDef
	var expected: Dictionary = {}
	for e: EnemyDef in enc.enemies:
		for item: Variant in e.loot:
			expected[String(item)] = int(expected.get(String(item), 0)) + int(e.loot[item])
	assert_false(expected.is_empty(), "the shipped crawlers drop something")
	assert_eq(enc.total_loot(), expected)


func test_basic_play_wins_but_takes_a_few_rounds() -> void:
	var wins: int = 0
	var rounds: Array[int] = []
	for seed in 20:
		var e := BattleEngine.new(_party(), load("res://data/encounters/crawlers_two.tres"), &"normal", seed,
			load("res://data/balance/battle.tres"), {"date_cake": 2})
		for i in 300:
			if e.outcome() != &"ongoing":
				break
			var u: BattleUnit = e.current_actor()
			if u.side == &"enemy":
				e.enemy_turn()
			else:
				var strike: AbilityDef = u.def.abilities[0]
				e.act(u, strike, [e.valid_targets(u, strike)[0]])
		if e.outcome() == &"victory":
			wins += 1
			rounds.append(e.state.round)
	assert_eq(wins, 20, "the starter fight is always winnable with basic attacks")
	var avg: float = rounds.reduce(func(a: int, b: int) -> int: return a + b, 0) / float(rounds.size())
	assert_between(avg, 2.0, 6.0, "not a one-turn stomp, not a slog")


func test_grit_does_not_refill_during_a_fight() -> void:
	# Kayed, M05 playtest: Grit shouldn't refresh in a fight.
	var bal := load("res://data/balance/battle.tres") as BattleBalance
	assert_eq(bal.grit_regen, 0)
	var e := BattleEngine.new(_party(), load("res://data/encounters/crawlers_two.tres"), &"normal", 3, bal, {})
	var spent: Dictionary = {}
	for i in 12:
		if e.outcome() != &"ongoing":
			break
		var u: BattleUnit = e.current_actor()
		if u.side == &"enemy":
			e.enemy_turn()
			continue
		if not spent.has(u):
			var skill: AbilityDef = u.def.abilities[1]
			var targets: Array[BattleUnit] = []
			if skill.target == &"single_enemy":
				targets.append(e.valid_targets(u, skill)[0])
			e.act(u, skill, targets)
			spent[u] = u.grit
		else:
			assert_eq(u.grit, spent[u], "%s's Grit stayed spent on a later turn" % u.def.display_name)
			var strike: AbilityDef = u.def.abilities[0]
			e.act(u, strike, [e.valid_targets(u, strike)[0]])


func test_starter_fight_is_dangerous() -> void:
	# Kayed, M05 playtest: fights were too gentle. Basic play still wins, but costs real HP.
	var left: Array[float] = []
	for seed in 20:
		var e := BattleEngine.new(_party(), load("res://data/encounters/crawlers_two.tres"), &"normal", seed,
			load("res://data/balance/battle.tres"), {})
		for i in 300:
			if e.outcome() != &"ongoing":
				break
			var u: BattleUnit = e.current_actor()
			if u.side == &"enemy":
				e.enemy_turn()
			else:
				var strike: AbilityDef = u.def.abilities[0]
				e.act(u, strike, [e.valid_targets(u, strike)[0]])
		var hp: int = 0
		var mx: int = 0
		for u in e.state.party():
			hp += u.hp
			mx += u.def.max_hp
		left.append(float(hp) / mx)
	left.sort()
	assert_lt(left[10], 0.75, "median party HP after winning is under 75%")
