class_name TurnQueue
extends RefCounted
## Round order: fastest first; ties → party before enemies, then line-up order.
## Opening: round 1 is party-only on &"advantage" (field strike), enemies-only on &"ambush".


static func build(units: Array[BattleUnit], round: int, opening: StringName) -> Array[BattleUnit]:
	var out: Array[BattleUnit] = []
	for u in units:
		if not u.alive():
			continue
		if round == 1 and opening == &"advantage" and u.side != &"party":
			continue
		if round == 1 and opening == &"ambush" and u.side != &"enemy":
			continue
		out.append(u)
	out.sort_custom(_before)
	return out


static func _before(a: BattleUnit, b: BattleUnit) -> bool:
	if a.def.speed != b.def.speed:
		return a.def.speed > b.def.speed
	if a.side != b.side:
		return a.side == &"party"
	return a.index < b.index
