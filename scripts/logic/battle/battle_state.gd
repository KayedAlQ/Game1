class_name BattleState
extends RefCounted
## Everything a battle knows right now.

var units: Array[BattleUnit] = []
var round: int = 1
var opening: StringName = &"normal"
var items: Dictionary = {} ## item id → count available in this battle
var rng := RandomNumberGenerator.new()


func party() -> Array[BattleUnit]:
	return units.filter(func(u: BattleUnit) -> bool: return u.side == &"party")


func enemies() -> Array[BattleUnit]:
	return units.filter(func(u: BattleUnit) -> bool: return u.side == &"enemy")


func living(side: StringName) -> Array[BattleUnit]:
	return units.filter(func(u: BattleUnit) -> bool: return u.side == side and u.alive())
