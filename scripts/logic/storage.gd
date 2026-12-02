class_name Storage
extends RefCounted
## The storeroom stash (M08 playtest 2): materials kept safe in GameState.data["storage"]
## ({item id → count ≥ 1}, save v8). Shared with town later.


static func count(id: String) -> int:
	return int((GameState.data["storage"] as Dictionary).get(id, 0))


## Moves every material from the inventory into storage; battle items (date cakes) stay in the
## bag so Humaid never walks into a fight without them. Returns how many items moved.
static func store_all() -> int:
	var moved: int = 0
	for id: Variant in (GameState.data["inventory"] as Dictionary).keys():
		var d: ItemDef = Items.def(String(id))
		if d and d.category == &"consumable":
			continue
		var n: int = Inventory.count(String(id))
		if n > 0 and Inventory.remove(String(id), n):
			GameState.data["storage"][String(id)] = count(String(id)) + n
			moved += n
	return moved


## Moves everything in storage into the inventory, as far as stacks allow (the rest stays
## stored). Returns how many items moved.
static func take_all() -> int:
	var moved: int = 0
	var store: Dictionary = GameState.data["storage"]
	for id: Variant in store.keys():
		var n: int = count(String(id))
		var took: int = Inventory.add(String(id), n)
		moved += took
		if took >= n:
			store.erase(id)
		else:
			store[id] = n - took
	return moved
