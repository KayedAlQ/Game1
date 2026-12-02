class_name Inventory
extends RefCounted
## Item counts in GameState.data["inventory"] ({item id → count ≥ 1}; zero counts are removed).
## M08 needs only materials; item definitions, salvage and the inventory screen come in M09.

const NAMES: Dictionary = {
	"old_timber": "old timber", "rope": "rope", "iron_nails": "iron nails", "coral_stone": "coral stone",
}


static func count(id: String) -> int:
	return int((GameState.data["inventory"] as Dictionary).get(id, 0))


static func add(id: String, n: int) -> void:
	if n <= 0:
		return
	GameState.data["inventory"][id] = count(id) + n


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


static func display_name(id: String) -> String:
	return NAMES.get(id, id.replace("_", " "))
