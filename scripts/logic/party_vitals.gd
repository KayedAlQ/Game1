class_name PartyVitals
extends RefCounted
## What the party carries between field battles (M06 playtests, Kayed): HP and Grit stay as they
## are after a fight and only come back by resting, D&D style:
##   SHORT REST — at a dungeon safe spot, SHORT_RESTS_PER_DELVE per trip down the Well;
##                each restores SHORT_REST_FRACTION of every member's max HP and Grit.
##   LONG REST  — going back to town (or sleeping at home): everything full, short rests reset,
##                a day passes, and beaten field enemies come back.
## Saved in GameState.data["vitals"] ({id → {"hp", "grit"}}, missing = full; schema v3) and
## GameState.data["delve"] ({"short_rests_left"}; schema v5).

const SHORT_RESTS_PER_DELVE: int = 3
const SHORT_REST_FRACTION: float = 0.5
## The field party until the roster arrives (M18).
const DEFAULT_PARTY: PackedStringArray = [
	"res://data/characters/humaid.tres", "res://data/characters/mahra.tres", "res://data/characters/kayed.tres"]


static func party() -> Array[CharacterDef]:
	var out: Array[CharacterDef] = []
	for p in DEFAULT_PARTY:
		var c := load(p) as CharacterDef
		if c:
			out.append(c)
	return out


static func hp(def: CombatantDef) -> int:
	return _read(def, "hp", def.max_hp)


static func grit(def: CombatantDef) -> int:
	return _read(def, "grit", def.max_grit)


static func set_hp(def: CombatantDef, value: int) -> void:
	_write(def, "hp", clampi(value, 0, def.max_hp))


static func set_grit(def: CombatantDef, value: int) -> void:
	_write(def, "grit", clampi(value, 0, def.max_grit))


## {character id → {"hp", "grit"}} for the battle engine.
static func start_vitals(members: Array[CharacterDef]) -> Dictionary:
	var out: Dictionary = {}
	for c in members:
		out[c.id] = {"hp": hp(c), "grit": grit(c)}
	return out


## After a won field battle: keep what's left. Knocked-out members get back up with 1 HP.
static func store_after_battle(units: Array[BattleUnit]) -> void:
	for u in units:
		set_hp(u.def, maxi(u.hp, 1))
		set_grit(u.def, u.grit)


static func short_rests_left() -> int:
	return clampi(int((GameState.data["delve"] as Dictionary).get("short_rests_left", SHORT_RESTS_PER_DELVE)),
		0, SHORT_RESTS_PER_DELVE)


## Restores SHORT_REST_FRACTION of max HP and Grit to everyone. False (and nothing changes) if
## no short rests are left this delve.
static func short_rest(members: Array[CharacterDef] = party()) -> bool:
	var left: int = short_rests_left()
	if left <= 0:
		return false
	for c in members:
		set_hp(c, hp(c) + ceili(c.max_hp * SHORT_REST_FRACTION))
		set_grit(c, grit(c) + ceili(c.max_grit * SHORT_REST_FRACTION))
	GameState.data["delve"]["short_rests_left"] = left - 1
	return true


## Back in town: everyone full, short rests reset, and the next day begins.
## (The calendar proper — slots, deadlines — arrives in M07; this only moves the day on.)
static func long_rest() -> void:
	(GameState.data["vitals"] as Dictionary).clear()
	GameState.data["delve"]["short_rests_left"] = SHORT_RESTS_PER_DELVE
	WorldState.respawn_all()
	var cal: Dictionary = GameState.data["calendar"]
	cal["day"] = int(cal.get("day", 1)) + 1
	cal["slot"] = "morning"
	EventBus.day_advanced.emit(int(cal["day"]))


static func _read(def: CombatantDef, key: String, full: int) -> int:
	var entry: Variant = (GameState.data["vitals"] as Dictionary).get(String(def.id))
	if typeof(entry) != TYPE_DICTIONARY or typeof((entry as Dictionary).get(key)) != TYPE_INT:
		return full
	return clampi(int(entry[key]), 0, full)


static func _write(def: CombatantDef, key: String, value: int) -> void:
	var vitals: Dictionary = GameState.data["vitals"]
	var entry: Dictionary = vitals.get(String(def.id), {})
	entry[key] = value
	vitals[String(def.id)] = entry
