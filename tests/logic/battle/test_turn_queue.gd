extends GutTest
## TurnQueue: speed order, stable ties (party before enemies, then line-up), openings, KO'd skipped.

const F := preload("res://tests/logic/battle/battle_fixtures.gd")


func _units() -> Array[BattleUnit]:
	var hit: AbilityDef = F.ability("hit", &"attack", 10)
	var out: Array[BattleUnit] = []
	out.append(BattleUnit.new(F.character("slow", 10, 5, 5, 3, [hit]), &"party", 0))
	out.append(BattleUnit.new(F.character("fast", 10, 5, 5, 9, [hit]), &"party", 1))
	out.append(BattleUnit.new(F.character("tie_p", 10, 5, 5, 6, [hit]), &"party", 2))
	out.append(BattleUnit.new(F.enemy("tie_e", 10, 5, 5, 6, [hit]), &"enemy", 0))
	out.append(BattleUnit.new(F.enemy("mid_e", 10, 5, 5, 7, [hit]), &"enemy", 1))
	return out


func _ids(order: Array[BattleUnit]) -> Array[String]:
	var ids: Array[String] = []
	for u in order:
		ids.append(String(u.def.id))
	return ids


func test_speed_order_with_stable_ties() -> void:
	assert_eq(_ids(TurnQueue.build(_units(), 1, &"normal")), ["fast", "mid_e", "tie_p", "tie_e", "slow"])


func test_advantage_round_one_is_party_only() -> void:
	assert_eq(_ids(TurnQueue.build(_units(), 1, &"advantage")), ["fast", "tie_p", "slow"])
	assert_eq(TurnQueue.build(_units(), 2, &"advantage").size(), 5, "round 2 is normal")


func test_ambush_round_one_is_enemies_only() -> void:
	assert_eq(_ids(TurnQueue.build(_units(), 1, &"ambush")), ["mid_e", "tie_e"])


func test_knocked_out_units_skip() -> void:
	var units: Array[BattleUnit] = _units()
	units[1].hp = 0 # "fast" is KO
	assert_false(_ids(TurnQueue.build(units, 1, &"normal")).has("fast"))
