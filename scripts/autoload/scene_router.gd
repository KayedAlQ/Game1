extends Node
## Scene changes and transitions. Full transitions arrive in M06.


func is_ready() -> bool:
	return true


## Changes to the scene at `scene_path`. Returns the engine's Error and logs failures.
func go_to(scene_path: String) -> Error:
	if not ResourceLoader.exists(scene_path):
		push_warning("SceneRouter: scene not found: %s" % scene_path)
		return ERR_FILE_NOT_FOUND
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("SceneRouter: failed to open %s (%s)" % [scene_path, error_string(err)])
	return err
