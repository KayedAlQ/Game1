class_name BattleFixtures
extends RefCounted
## Small in-code battle data for tests (independent of the shipped .tres balance).


static func ability(id: String, kind: StringName, power: int, target: StringName = &"single_enemy",
		cost: int = 0, element: StringName = &"none", stat: StringName = &"physical", effect: StringName = &"damage") -> AbilityDef:
	var a := AbilityDef.new()
	a.id = StringName(id)
	a.display_name = id
	a.kind = kind
	a.power = power
	a.target = target
	a.cost = cost
	a.cost_resource = &"grit"
	a.element = element
	a.stat = stat
	a.effect = effect
	a.accuracy = 1.0
	return a


static func character(id: String, hp: int, atk: int, def: int, spd: int, abilities: Array[AbilityDef]) -> CharacterDef:
	var c := CharacterDef.new()
	c.id = StringName(id)
	c.display_name = id
	c.max_hp = hp
	c.max_grit = 10
	c.attack = atk
	c.defense = def
	c.magic = atk
	c.resistance = def
	c.speed = spd
	c.abilities = abilities
	return c


static func enemy(id: String, hp: int, atk: int, def: int, spd: int, abilities: Array[AbilityDef], weak: Array[StringName] = []) -> EnemyDef:
	var e := EnemyDef.new()
	e.id = StringName(id)
	e.display_name = id
	e.max_hp = hp
	e.max_grit = 0
	e.attack = atk
	e.defense = def
	e.magic = atk
	e.resistance = def
	e.speed = spd
	e.abilities = abilities
	e.weak = weak
	e.xp = 10
	e.loot = {"coral_stone": 1}
	return e


static func encounter(enemies: Array[EnemyDef]) -> EncounterDef:
	var enc := EncounterDef.new()
	enc.id = &"test"
	enc.enemies = enemies
	return enc


## Balance with no randomness: variance 0, no crits, standard multipliers. Explicit, so tests
## don't depend on BattleBalance's (neutral) script defaults.
static func flat_balance() -> BattleBalance:
	var b := BattleBalance.new()
	b.variance = 0.0
	b.crit_chance = 0.0
	b.crit_mult = 1.5
	b.weak_mult = 1.5
	b.resist_mult = 0.5
	b.guard_mult = 0.5
	b.grit_regen = 0
	b.stun_turns = 1
	b.heal_magic_scale = 0.1
	return b
