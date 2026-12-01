extends Node
## The one serialisable game state. Everything the game remembers lives in `data`.
## Shape and persistence rules: StateSchema. The save version lives on the save envelope
## (SaveMigrations.CURRENT), not in here.

var data: Dictionary = {}


func _ready() -> void:
	reset()


## Restores the default state for a new game.
func reset() -> void:
	data = StateSchema.defaults()


func get_flag(flag: StringName, default: Variant = null) -> Variant:
	return data["flags"].get(String(flag), default)


## Stores a deep copy of `value`. Only JSON-safe values (see StateSchema) are accepted;
## anything else is refused with a warning and returns false.
func set_flag(flag: StringName, value: Variant) -> bool:
	if not StateSchema.is_json_value(value):
		push_warning("GameState.set_flag(%s): value can't be saved, ignored" % flag)
		return false
	var stored: Variant = StateSchema.normalize(value)
	data["flags"][String(flag)] = stored
	EventBus.flag_set.emit(flag, stored)
	return true
