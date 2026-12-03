class_name EncounterDef
extends Resource
## A group of enemies met together.

@export var id: StringName
@export var enemies: Array[EnemyDef] = []


## The encounter's level: its strongest member's.
func level() -> int:
	var best: int = 1
	for e in enemies:
		if e:
			best = maxi(best, e.level)
	return best


## XP for beating the whole group.
func total_xp() -> int:
	var sum: int = 0
	for e in enemies:
		if e:
			sum += e.xp
	return sum


## Loot for beating the whole group: {item id (String) → count}, summed over each EnemyDef.loot —
## the one loot table. A victory (BattleEngine.result) and a rout give this same sum
## (design/gdd/combat.md F8).
func total_loot() -> Dictionary:
	var sum: Dictionary = {}
	for e in enemies:
		if e:
			for item: Variant in e.loot:
				var id: String = String(item)
				sum[id] = int(sum.get(id, 0)) + int(e.loot[item])
	return sum
