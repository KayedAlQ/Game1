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


## Stores a validated deep copy of `value`. Only JSON-safe values (see StateSchema) are
## accepted; anything else is refused with a warning and returns false.
func set_flag(flag: StringName, value: Variant) -> bool:
	var clean: Dictionary = StateSchema.sanitize(value)
	if not clean["ok"]:
		push_warning("GameState.set_flag(%s): %s; ignored" % [flag, clean["reason"]])
		return false
	var stored: Variant = clean["value"]
	data["flags"][String(flag)] = stored
	EventBus.flag_set.emit(flag, stored)
	return true
