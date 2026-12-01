extends GutTest
## DamageCalc: formula, multipliers, floor of 1, misses, determinism.

const F := preload("res://tests/logic/battle/battle_fixtures.gd")


func _unit(def: CombatantDef, side: StringName) -> BattleUnit:
	return BattleUnit.new(def, side, 0)


func test_formula_basic() -> void:
	var b: BattleBalance = F.flat_balance()
	var hit: AbilityDef = F.ability("hit", &"attack", 20)
	var a := _unit(F.character("a", 50, 12, 5, 5, [hit]), &"party")
	var d := _unit(F.enemy("d", 50, 5, 8, 5, [hit]), &"enemy")
	var r: DamageResult = DamageCalc.compute(a, d, hit, RandomNumberGenerator.new(), b)
	# 20 * 12 / (12 + 8) = 12
	assert_eq(r.amount, 12)
	assert_false(r.missed)


func test_weakness_resistance_guard() -> void:
	var b: BattleBalance = F.flat_balance()
	var splash: AbilityDef = F.ability("splash", &"skill", 20, &"single_enemy", 0, &"water", &"magic")
	var a := _unit(F.character("a", 50, 12, 5, 5, [splash]), &"party")
	var weak := _unit(F.enemy("w", 50, 5, 8, 5, [splash], [&"water"]), &"enemy")
	assert_eq(DamageCalc.compute(a, weak, splash, RandomNumberGenerator.new(), b).amount, 18, "12 × 1.5")
	assert_true(DamageCalc.compute(a, weak, splash, RandomNumberGenerator.new(), b).weak)
	var res_def: EnemyDef = F.enemy("r", 50, 5, 8, 5, [splash])
	res_def.resist = [&"water"]
	assert_eq(DamageCalc.compute(a, _unit(res_def, &"enemy"), splash, RandomNumberGenerator.new(), b).amount, 6, "12 × 0.5")
	var guarded := _unit(F.enemy("g", 50, 5, 8, 5, [splash]), &"enemy")
	guarded.statuses[&"guard"] = 1
	assert_eq(DamageCalc.compute(a, guarded, splash, RandomNumberGenerator.new(), b).amount, 6, "guard halves")


func test_minimum_one_damage() -> void:
	var b: BattleBalance = F.flat_balance()
	var poke: AbilityDef = F.ability("poke", &"attack", 1)
	var a := _unit(F.character("a", 50, 1, 5, 5, [poke]), &"party")
	var d := _unit(F.enemy("d", 50, 5, 99, 5, [poke]), &"enemy")
	assert_eq(DamageCalc.compute(a, d, poke, RandomNumberGenerator.new(), b).amount, 1)


func test_same_seed_same_result_and_variance_bounded() -> void:
	var b: BattleBalance = load("res://data/balance/battle.tres") # shipped variance + crits
	var hit: AbilityDef = F.ability("hit", &"attack", 20)
	var a := _unit(F.character("a", 50, 12, 5, 5, [hit]), &"party")
	var d := _unit(F.enemy("d", 50, 5, 8, 5, [hit]), &"enemy")
	var r1 := RandomNumberGenerator.new()
	r1.seed = 42
	var r2 := RandomNumberGenerator.new()
	r2.seed = 42
	for i in 50:
		var x: DamageResult = DamageCalc.compute(a, d, hit, r1, b)
		var y: DamageResult = DamageCalc.compute(a, d, hit, r2, b)
		assert_eq(x.amount, y.amount, "deterministic")
		assert_between(x.amount, 10, 20, "12 ± variance, ×1.5 on crit")


func test_accuracy_can_miss() -> void:
	var b: BattleBalance = F.flat_balance()
	var wild: AbilityDef = F.ability("wild", &"attack", 20)
	wild.accuracy = 0.0
	var a := _unit(F.character("a", 50, 12, 5, 5, [wild]), &"party")
	var d := _unit(F.enemy("d", 50, 5, 8, 5, [wild]), &"enemy")
	var r: DamageResult = DamageCalc.compute(a, d, wild, RandomNumberGenerator.new(), b)
	assert_true(r.missed)
	assert_eq(r.amount, 0)
