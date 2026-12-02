class_name BuildRules
extends RefCounted
## Paying for dungeon structures (M08). Costs are {item id → count}. Pure over Inventory.


## What's still missing for `cost`: {item id → shortfall}; {} = affordable.
static func missing(cost: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in cost:
		var short: int = int(cost[id]) - Inventory.count(String(id))
		if short > 0:
			out[String(id)] = short
	return out


## Takes the whole cost or nothing. True if paid.
static func pay(cost: Dictionary) -> bool:
	if not missing(cost).is_empty():
		return false
	for id: Variant in cost:
		Inventory.remove(String(id), int(cost[id]))
	return true


## "2 old timber, 1 rope" (stable order: by item id).
static func cost_text(cost: Dictionary) -> String:
	var ids: Array = cost.keys()
	ids.sort()
	var parts: PackedStringArray = []
	for id: Variant in ids:
		parts.append("%d %s" % [int(cost[id]), Inventory.display_name(String(id))])
	return ", ".join(parts)
