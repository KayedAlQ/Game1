class_name WorldState
extends RefCounted
## Persistent world facts in GameState.data["world"] (saved): defeated field enemies per scene.
## Respawn rules (e.g. weekly) arrive with the calendar/dungeon milestones.


static func mark_defeated(scene_path: String, enemy_id: StringName) -> void:
	var defeated: Dictionary = GameState.data["world"]["defeated"]
	var ids: Array = defeated.get(scene_path, [])
	if not ids.has(String(enemy_id)):
		ids.append(String(enemy_id))
	defeated[scene_path] = ids


static func is_defeated(scene_path: String, enemy_id: StringName) -> bool:
	var ids: Array = GameState.data["world"]["defeated"].get(scene_path, [])
	return ids.has(String(enemy_id))
