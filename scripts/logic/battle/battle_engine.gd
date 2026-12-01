class_name BattleEngine
extends RefCounted
## Turn-based battle rules. No nodes: the battle scene drives it and animates the events.
##
## Flow: current_actor() → (party) act(unit, ability, targets) | (enemy) enemy_turn()
##       → returns a list of event dictionaries for the UI, then advances to the next actor.
## Events: {type: &"action", actor, ability} · {type: &"damage", target, amount, crit, weak,
##   resisted, guarded, missed} · {type: &"heal", target, amount} · {type: &"status", target,
##   status} · {type: &"ko", target} · {type: &"skip", actor, reason} · {type: &"round", round}
##   · {type: &"end", outcome}. Units in events are BattleUnit references.
## start_vitals: {character id → {"hp", "grit"}} carried in from the field; missing = full.
## Turn start (when a unit becomes the actor): its guard expires, it regains Grit, and if
## stunned it loses that turn.

var state := BattleState.new()
var balance: BattleBalance
var _queue: Array[BattleUnit] = []
var _turn: int = 0
var _pending: Array[Dictionary] = [] ## events produced while advancing (skips, rounds)


func _init(party: Array[CharacterDef], encounter: EncounterDef, opening: StringName = &"normal",
		seed: int = 0, bal: BattleBalance = null, items: Dictionary = {},
		start_vitals: Dictionary = {}) -> void:
	# Gameplay uses the shipped file; custom balances are for tests (M05 review #6).
	balance = bal if bal else load(BattleBalance.SHIPPED_PATH) as BattleBalance
	state.opening = opening
	state.items = items.duplicate()
	state.rng.seed = seed
	for i in party.size():
		var unit := BattleUnit.new(party[i], &"party", i)
		var carried: Variant = start_vitals.get(party[i].id) # from the field (PartyVitals)
		if typeof(carried) == TYPE_DICTIONARY:
			if (carried as Dictionary).has("grit"):
				unit.grit = clampi(int(carried["grit"]), 0, party[i].max_grit)
			if (carried as Dictionary).has("hp"):
				unit.hp = clampi(int(carried["hp"]), 1, party[i].max_hp)
		state.units.append(unit)
	for i in encounter.enemies.size():
		state.units.append(BattleUnit.new(encounter.enemies[i], &"enemy", i))
	_begin_round()
	_settle()


func current_actor() -> BattleUnit:
	return _queue[_turn] if _turn < _queue.size() else null


func outcome() -> StringName:
	if state.living(&"enemy").is_empty():
		return &"victory"
	if state.living(&"party").is_empty():
		return &"defeat"
	return &"ongoing"


## {outcome, xp, loot, rounds}. XP and loot only on victory.
func result() -> Dictionary:
	var xp: int = 0
	var loot: Dictionary = {}
	if outcome() == &"victory":
		for u in state.enemies():
			var e := u.def as EnemyDef
			if e:
				xp += e.xp
				for item: Variant in e.loot:
					loot[item] = int(loot.get(item, 0)) + int(e.loot[item])
	return {"outcome": outcome(), "xp": xp, "loot": loot, "rounds": state.round}


## Abilities `unit` can use right now: valid data, affordable, in stock, with a legal target.
func available_abilities(unit: BattleUnit) -> Array[AbilityDef]:
	var out: Array[AbilityDef] = []
	for a in unit.def.abilities:
		if a == null or a.validate() != "":
			continue
		if a.cost_resource == &"grit" and a.cost > unit.grit:
			continue
		if a.item_id != &"" and int(state.items.get(String(a.item_id), state.items.get(a.item_id, 0))) <= 0:
			continue
		if valid_targets(unit, a).is_empty():
			continue
		out.append(a)
	return out


## True if `unit` has at least one legal action.
func can_act(unit: BattleUnit) -> bool:
	return not available_abilities(unit).is_empty()


## The current actor gives up its turn because it has no legal action (M05 review #1).
func pass_turn(unit: BattleUnit) -> Array[Dictionary]:
	if outcome() != &"ongoing" or unit != current_actor() or can_act(unit):
		return []
	_advance()
	var events: Array[Dictionary] = [{"type": &"skip", "actor": unit, "reason": &"no_action"}]
	events.append_array(_take_pending())
	return events


func valid_targets(unit: BattleUnit, ability: AbilityDef) -> Array[BattleUnit]:
	var foes: StringName = &"enemy" if unit.side == &"party" else &"party"
	match ability.target:
		&"single_enemy", &"all_enemies":
			return state.living(foes)
		&"single_ally", &"all_allies":
			return state.living(unit.side)
		&"self":
			return [unit]
	return []


## Performs `ability` for the CURRENT actor. Returns events, or [] if the action is invalid.
func act(unit: BattleUnit, ability: AbilityDef, targets: Array[BattleUnit]) -> Array[Dictionary]:
	if outcome() != &"ongoing" or unit != current_actor() or not available_abilities(unit).has(ability):
		return []
	var valid: Array[BattleUnit] = valid_targets(unit, ability)
	var chosen: Array[BattleUnit] = []
	if ability.target in [&"all_enemies", &"all_allies"]:
		chosen = valid
	else:
		if targets.size() != 1 or not valid.has(targets[0]):
			return []
		chosen = targets
	var events: Array[Dictionary] = [{"type": &"action", "actor": unit, "ability": ability}]
	if ability.cost_resource == &"grit":
		unit.grit -= ability.cost
	if ability.item_id != &"":
		var key: Variant = String(ability.item_id) if state.items.has(String(ability.item_id)) else ability.item_id
		state.items[key] = int(state.items[key]) - 1
	for t in chosen:
		events.append_array(_apply(unit, t, ability))
	_advance()
	events.append_array(_take_pending())
	if outcome() != &"ongoing":
		events.append({"type": &"end", "outcome": outcome()})
	return events


## Lets the current ENEMY actor choose and perform an action.
func enemy_turn() -> Array[Dictionary]:
	var unit: BattleUnit = current_actor()
	if unit == null or unit.side != &"enemy" or outcome() != &"ongoing":
		return []
	var ability: AbilityDef = BattleAI.choose(unit, self)
	if ability == null:
		return pass_turn(unit)
	var targets: Array[BattleUnit] = valid_targets(unit, ability)
	var pick: Array[BattleUnit] = targets
	if not (ability.target in [&"all_enemies", &"all_allies"]):
		pick = [targets[state.rng.randi_range(0, targets.size() - 1)]]
	return act(unit, ability, pick)


func _apply(user: BattleUnit, target: BattleUnit, ability: AbilityDef) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	match ability.effect:
		&"guard":
			target.statuses[&"guard"] = 1
			events.append({"type": &"status", "target": target, "status": &"guard"})
		&"heal":
			var amount: int = ability.power
			if ability.item_id == &"":
				amount = roundi(ability.power * user.def.magic * balance.heal_magic_scale)
			var before: int = target.hp
			target.hp = mini(target.def.max_hp, target.hp + amount)
			events.append({"type": &"heal", "target": target, "amount": target.hp - before})
		&"damage", &"stun":
			var r: DamageResult = DamageCalc.compute(user, target, ability, state.rng, balance)
			target.hp = maxi(0, target.hp - r.amount)
			events.append({"type": &"damage", "target": target, "amount": r.amount, "crit": r.crit,
				"weak": r.weak, "resisted": r.resisted, "guarded": r.guarded, "missed": r.missed})
			if not target.alive():
				target.statuses.clear()
				events.append({"type": &"ko", "target": target})
			elif ability.effect == &"stun" and not r.missed and state.rng.randf() < ability.status_chance:
				target.statuses[&"stun"] = balance.stun_turns
				events.append({"type": &"status", "target": target, "status": &"stun"})
	return events


func _begin_round() -> void:
	_queue = TurnQueue.build(state.units, state.round, state.opening)
	_turn = 0


func _advance() -> void:
	_turn += 1
	_settle()


## Moves to the next unit that can act, handling turn-start effects and new rounds.
func _settle() -> void:
	for guard_loop in 1000:
		if outcome() != &"ongoing":
			return
		if _turn >= _queue.size():
			state.round += 1
			_begin_round()
			_pending.append({"type": &"round", "round": state.round})
			continue
		var u: BattleUnit = _queue[_turn]
		if not u.alive():
			_turn += 1
			continue
		u.statuses.erase(&"guard") # guard lasts until the unit's own next turn
		u.grit = mini(u.def.max_grit, u.grit + balance.grit_regen)
		if u.statuses.has(&"stun"):
			u.statuses[&"stun"] = int(u.statuses[&"stun"]) - 1
			if int(u.statuses[&"stun"]) <= 0:
				u.statuses.erase(&"stun")
			_pending.append({"type": &"skip", "actor": u, "reason": &"stun"})
			_turn += 1
			continue
		return


func _take_pending() -> Array[Dictionary]:
	var out: Array[Dictionary] = _pending
	_pending = []
	return out
