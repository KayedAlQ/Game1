extends Node
## Scene changes and transitions. Stub until M06.


func is_ready() -> bool:
	return true


func go_to(scene_path: String) -> void:
	get_tree().change_scene_to_file(scene_path)
