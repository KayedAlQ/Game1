class_name PartyVitals
extends RefCounted
## What the party carries between field battles, in GameState.data["vitals"] (saved, schema v3).
## Per character id: {"grit": n}. No entry = full. Grit only comes back at rest spots
## (M06 playtest: "grit should only be refreshed in rest spots").


## Current Grit for `def`, clamped to 0..max_grit. Missing → full.
static func grit(def: CombatantDef) -> int:
	var entry: Variant = (GameState.data["vitals"] as Dictionary).get(String(def.id))
	if typeof(entry) != TYPE_DICTIONARY or typeof((entry as Dictionary).get("grit")) != TYPE_INT:
		return def.max_grit
	return clampi(int(entry["grit"]), 0, def.max_grit)


static func set_grit(def: CombatantDef, value: int) -> void:
	var vitals: Dictionary = GameState.data["vitals"]
	var entry: Dictionary = vitals.get(String(def.id), {})
	entry["grit"] = clampi(value, 0, def.max_grit)
	vitals[String(def.id)] = entry


## {character id → Grit} for the battle engine.
static func start_grit(party: Array[CharacterDef]) -> Dictionary:
	var out: Dictionary = {}
	for c in party:
		out[c.id] = grit(c)
	return out


## A rest spot: everyone back to full.
static func restore_all() -> void:
	(GameState.data["vitals"] as Dictionary).clear()
