class_name DamageCalc
extends RefCounted
## Damage formula (all multipliers from BattleBalance):
##   base = power × atk ÷ (atk + def)          atk/def = attack/defense or magic/resistance
##   × (1 ± variance)  × crit_mult on crit
##   × weak_mult if the defender is weak to the element, × resist_mult if it resists
##   × guard_mult if the defender is guarding
##   rounded, minimum 1 on a hit; 0 on a miss.


static func compute(attacker: BattleUnit, defender: BattleUnit, ability: AbilityDef, rng: RandomNumberGenerator, balance: BattleBalance) -> DamageResult:
	var r := DamageResult.new()
	if ability.accuracy < 1.0 and rng.randf() >= ability.accuracy:
		r.missed = true
		return r
	var magic: bool = ability.stat == &"magic"
	var atk: float = float(attacker.def.magic if magic else attacker.def.attack)
	var def: float = float(defender.def.resistance if magic else defender.def.defense)
	var amount: float = float(ability.power) * atk / maxf(atk + def, 1.0)
	if balance.variance > 0.0:
		amount *= 1.0 + rng.randf_range(-balance.variance, balance.variance)
	if balance.crit_chance > 0.0 and rng.randf() < balance.crit_chance:
		r.crit = true
		amount *= balance.crit_mult
	if ability.element != &"none":
		if defender.def.weak.has(ability.element):
			r.weak = true
			amount *= balance.weak_mult
		elif defender.def.resist.has(ability.element):
			r.resisted = true
			amount *= balance.resist_mult
	if defender.statuses.has(&"guard"):
		r.guarded = true
		amount *= balance.guard_mult
	r.amount = maxi(1, roundi(amount))
	return r
