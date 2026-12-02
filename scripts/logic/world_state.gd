class_name WorldState
extends RefCounted
## Persistent world facts in GameState.data["world"] (saved): defeated field enemies per scene.
## Respawn rule (Kayed, M06 playtest): beaten enemies come back after a long rest (a new day).
## Built structures (M08: ladders, bridges, braces, rest spots) are permanent: world.built.


static func mark_defeated(scene_path: String, enemy_id: StringName) -> void:
	var defeated: Dictionary = GameState.data["world"]["defeated"]
	var ids: Array = defeated.get(scene_path, [])
	if not ids.has(String(enemy_id)):
		ids.append(String(enemy_id))
	defeated[scene_path] = ids


static func is_defeated(scene_path: String, enemy_id: StringName) -> bool:
	var ids: Array = GameState.data["world"]["defeated"].get(scene_path, [])
	return ids.has(String(enemy_id))


## Every beaten field enemy comes back (called by a long rest).
static func respawn_all() -> void:
	GameState.data["world"]["defeated"] = {}


static func mark_built(scene_path: String, build_id: StringName) -> void:
	var built: Dictionary = GameState.data["world"]["built"]
	var ids: Array = built.get(scene_path, [])
	if not ids.has(String(build_id)):
		ids.append(String(build_id))
	built[scene_path] = ids


static func is_built(scene_path: String, build_id: StringName) -> bool:
	var ids: Array = GameState.data["world"]["built"].get(scene_path, [])
	return ids.has(String(build_id))


## {build id → true} for a scene (what DungeonLayout paths and the kit need).
static func built_in(scene_path: String) -> Dictionary:
	var out: Dictionary = {}
	for id: Variant in GameState.data["world"]["built"].get(scene_path, []):
		out[StringName(String(id))] = true
	return out



## Salvage (M09): a salvage node comes back each in-game week (weeks: CalendarRules.week_of).
static func salvage_available(scene_path: String, node_id: StringName, day: int) -> bool:
	var taken: Variant = GameState.data["world"]["salvage"].get(scene_path, {}).get(String(node_id))
	return taken == null or int(taken) < CalendarRules.week_of(day)


static func take_salvage(scene_path: String, node_id: StringName, day: int) -> void:
	var table: Dictionary = GameState.data["world"]["salvage"]
	var nodes: Dictionary = table.get(scene_path, {})
	nodes[String(node_id)] = CalendarRules.week_of(day)
	table[scene_path] = nodes
