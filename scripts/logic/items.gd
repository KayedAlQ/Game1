class_name Items
extends RefCounted
## The item registry (M09): ids → ItemDef from data/items/. Unknown ids are not items.

const DIR: String = "res://data/items/"
const ORDER: Array[String] = ["old_timber", "rope", "iron_nails", "coral_stone", "date_cake"]

static var _cache: Dictionary = {}


static func def(id: String) -> ItemDef:
	if _cache.has(id):
		return _cache[id]
	var path: String = DIR + id + ".tres"
	var d: ItemDef = load(path) as ItemDef if id.is_valid_identifier() and ResourceLoader.exists(path) else null
	_cache[id] = d
	return d


static func exists(id: String) -> bool:
	return def(id) != null


static func stack_max(id: String) -> int:
	var d: ItemDef = def(id)
	return d.stack_max if d else 0


static func display_name(id: String) -> String:
	var d: ItemDef = def(id)
	return d.display_name if d else id.replace("_", " ")
