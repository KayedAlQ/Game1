extends Node
## The one serialisable game state. Everything the game remembers lives in `data`.

const SCHEMA_VERSION: int = 1

var data: Dictionary = {}


func _ready() -> void:
	reset()


## Restores the default state for a new game.
func reset() -> void:
	data = {
		"schema_version": SCHEMA_VERSION,
		"calendar": {"day": 1, "slot": "morning"},
		"flags": {},
		"party": [],
		"inventory": {},
		"town": {},
		"bonds": {},
	}


func get_flag(flag: StringName, default: Variant = null) -> Variant:
	return data["flags"].get(String(flag), default)


func set_flag(flag: StringName, value: Variant) -> void:
	data["flags"][String(flag)] = value
	EventBus.flag_set.emit(flag, value)
