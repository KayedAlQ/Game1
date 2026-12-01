class_name BattleAI
extends RefCounted
## Enemy AI v1: weighted random over affordable abilities (EnemyDef.ai_weights, default 1.0).


static func choose(unit: BattleUnit, engine: BattleEngine) -> AbilityDef:
	var options: Array[AbilityDef] = engine.available_abilities(unit)
	if options.is_empty():
		return null
	var weights: Dictionary = (unit.def as EnemyDef).ai_weights if unit.def is EnemyDef else {}
	var total: float = 0.0
	for a in options:
		total += maxf(float(weights.get(a.id, 1.0)), 0.0)
	if total <= 0.0:
		return options[0]
	var roll: float = engine.state.rng.randf() * total
	for a in options:
		roll -= maxf(float(weights.get(a.id, 1.0)), 0.0)
		if roll <= 0.0:
			return a
	return options[-1]
