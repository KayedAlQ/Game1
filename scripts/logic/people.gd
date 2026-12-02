class_name People
extends RefCounted
## Lost people found in the dungeon (M08 playtest 2). Each is "lost" (where you found them),
## "sheltered" (waiting in a shelter you built) or "home" (back in Al-Nadra: a resident in M12).
## Sheltered people come home with you the next time you go back to town.
## Stored as flags "person_<id>". (The first M08 build used "found_khalfan" = home.)

const LOST: String = "lost"
const SHELTERED: String = "sheltered"
const HOME: String = "home"
const NAMES: Dictionary = {"khalfan": "Khalfan the potter"}


static func state(id: String) -> String:
	if id == "khalfan" and bool(GameState.get_flag(&"found_khalfan", false)):
		return HOME
	return String(GameState.get_flag(StringName("person_" + id), LOST))


static func set_state(id: String, s: String) -> void:
	GameState.set_flag(StringName("person_" + id), s)


static func sheltered() -> Array[String]:
	var out: Array[String] = []
	for id: String in NAMES:
		if state(id) == SHELTERED:
			out.append(id)
	return out


## Everyone waiting in a shelter heads home. Returns who.
static func bring_home_sheltered() -> Array[String]:
	var out: Array[String] = sheltered()
	for id: String in out:
		set_state(id, HOME)
	return out
