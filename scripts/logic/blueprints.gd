class_name Blueprints
extends RefCounted
## Room blueprints (M08 playtest 2): finding a hand-made room and sketching it teaches Humaid to
## build one like it (through a wall door, one per area). The safe room is known from the start.
## Stored as flags "blueprint_<kind>" (saved with the game).

const NAMES: Dictionary = {
	"door": "Safe room", "pit": "Monster pit", "shelter": "Shelter", "maqha": "Coffee house", "store": "Storeroom",
}


static func known(kind: String) -> bool:
	return kind == "door" or bool(GameState.get_flag(StringName("blueprint_" + kind), false))


## True if newly learned.
static func learn(kind: String) -> bool:
	if known(kind) or not NAMES.has(kind):
		return false
	GameState.set_flag(StringName("blueprint_" + kind), true)
	return true
