class_name WorldState
extends RefCounted
## Persistent world facts in GameState.data["world"] (saved): defeated field enemies per scene.
## Respawn rule (Kayed, M06 playtest): beaten enemies come back after a long rest (a new day).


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
