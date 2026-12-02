class_name Inventory
extends RefCounted
## What Humaid carries (M09): GameState.data["inventory"] = {item id → count, 1..stack_max}; zero
## counts are removed. Only registered items (Items) can be held; each stacks up to its stack_max
## and anything beyond that is left behind (add() says how many were taken).


static func count(id: String) -> int:
	return int((GameState.data["inventory"] as Dictionary).get(id, 0))


## Adds up to `n`, capped by the item's stack. Returns how many were actually taken.
static func add(id: String, n: int) -> int:
	if n <= 0 or not Items.exists(id):
		return 0
	var room: int = Items.stack_max(id) - count(id)
	var taken: int = clampi(n, 0, maxi(room, 0))
	if taken > 0:
		GameState.data["inventory"][id] = count(id) + taken
	return taken


## Gives a one-time reward (chests, battle loot, supplies, refunds): what fits goes in the bag and
## the rest is sent to the storeroom, so nothing given is ever lost (M09 review). Returns
## {"bag": {id → n}, "stored": {id → n}} — only the counts actually moved, unknown items skipped.
static func give(items: Dictionary) -> Dictionary:
	var bag: Dictionary = {}
	var stored: Dictionary = {}
	for key: Variant in items:
		var id: String = String(key)
		var n: int = int(items[key])
		if n <= 0 or not Items.exists(id):
			continue
		var took: int = add(id, n)
		if took > 0:
			bag[id] = took
		if n - took > 0:
			GameState.data["storage"][id] = Storage.count(id) + (n - took)
			stored[id] = n - took
	return {"bag": bag, "stored": stored}


## "2 rope, 1 coral stone" plus "(1 rope sent to the storeroom)" for a give() result.
static func given_text(given: Dictionary) -> String:
	var parts: PackedStringArray = []
	if not (given["bag"] as Dictionary).is_empty():
		parts.append(BuildRules.cost_text(given["bag"]))
	if not (given["stored"] as Dictionary).is_empty():
		parts.append("(bag full: %s sent to the storeroom)" % BuildRules.cost_text(given["stored"]))
	return " ".join(parts) if not parts.is_empty() else "nothing"


## Removes `n` if there are enough; false (and nothing removed) otherwise.
static func remove(id: String, n: int) -> bool:
	var have: int = count(id)
	if n < 0 or have < n:
		return false
	if have == n:
		(GameState.data["inventory"] as Dictionary).erase(id)
	else:
		GameState.data["inventory"][id] = have - n
	return true


## True if every {id → count} in `costs` is held.
static func has_all(costs: Dictionary) -> bool:
	for id: Variant in costs:
		if count(String(id)) < int(costs[id]):
			return false
	return true


static func display_name(id: String) -> String:
	return Items.display_name(id)


## Everything held, in a stable display order: [{id, count, def}].
static func entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var held: Dictionary = GameState.data["inventory"]
	var ids: Array = held.keys()
	ids.sort_custom(func(a: Variant, b: Variant) -> bool:
		var ia: int = Items.ORDER.find(String(a))
		var ib: int = Items.ORDER.find(String(b))
		return (ia if ia >= 0 else 999) < (ib if ib >= 0 else 999) or (ia == ib and String(a) < String(b)))
	for id: Variant in ids:
		out.append({"id": String(id), "count": int(held[id]), "def": Items.def(String(id))})
	return out
