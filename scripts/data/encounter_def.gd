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
