extends Node
## Scene changes, fades, and the field → battle → field hand-off (M06).
##
## start_battle(): remembers the return point (scene, Humaid's position + facing, enemy id) and the
##   battle setup (encounter, opening), then fades to the battle scene.
## The battle scene calls take_pending_battle() on ready, and finish_battle(result) when done:
##   victory → enemy marked defeated in WorldState, fade back to the field scene;
##   defeat  → game-over scene (the calendar rewind replaces this in M07).
## The field scene calls take_return(its_path) on ready to restore Humaid and remove defeated enemies.
## navigate = false (tests) records everything but doesn't change scenes.

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const GAME_OVER_SCENE: String = "res://scenes/main/game_over.tscn"
## Stand-in for Al-Nadra until the town greybox (M10): the M03 courtyard.
const TOWN_SCENE: String = "res://scenes/main/courtyard_test.tscn"
const FADE_TIME: float = 0.25

var navigate: bool = true
var _pending_battle: Dictionary = {}
var _pending_return: Dictionary = {}
var _last_destination: String = ""
var _fade: ColorRect
var _fading: bool = false


func _ready() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_fade = ColorRect.new()
	_fade.color = Color(0.04, 0.03, 0.08, 0.0)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_fade)
	process_mode = Node.PROCESS_MODE_ALWAYS


func is_ready() -> bool:
	return true


## Changes to the scene at `scene_path`. Returns the engine's Error and logs failures.
func go_to(scene_path: String) -> Error:
	_last_destination = scene_path
	if not navigate:
		return OK
	if not ResourceLoader.exists(scene_path):
		push_warning("SceneRouter: scene not found: %s" % scene_path)
		return ERR_FILE_NOT_FOUND
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("SceneRouter: failed to open %s (%s)" % [scene_path, error_string(err)])
	return err


## Fade out → change scene → fade in. Falls back to go_to when not navigating.
func fade_to(scene_path: String) -> void:
	if not navigate or _fading:
		go_to(scene_path)
		return
	_fading = true
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	tw.tween_callback(func() -> void: go_to(scene_path))
	tw.tween_property(_fade, "color:a", 0.0, FADE_TIME)
	tw.tween_callback(func() -> void: _fading = false)


func start_battle(encounter: EncounterDef, opening: StringName, enemy_id: StringName,
		return_scene: String, position: Vector3, yaw: float) -> void:
	_pending_battle = {"encounter": encounter, "opening": opening}
	_pending_return = {"scene": return_scene, "position": position, "yaw": yaw, "enemy_id": enemy_id, "victory": false}
	fade_to(BATTLE_SCENE)


func has_pending_battle() -> bool:
	return not _pending_battle.is_empty()


func pending_battle() -> Dictionary:
	return _pending_battle


## Called by the battle scene on ready: returns and clears the setup ({} if none).
func take_pending_battle() -> Dictionary:
	var out: Dictionary = _pending_battle
	_pending_battle = {}
	return out


## After a load: go to the saved scene and put Humaid where he saved (via the return hand-off,
## so the field scene restores him and drops defeated enemies). False if the save has no place.
func resume_saved() -> bool:
	var player: Dictionary = GameState.data.get("player", {})
	var scene: String = str(player.get("scene", ""))
	var pos: Variant = player.get("position")
	if scene == "" or typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 3:
		return false
	_pending_battle = {}
	_pending_return = {"scene": scene, "position": Vector3(float(pos[0]), float(pos[1]), float(pos[2])),
		"yaw": float(player.get("yaw", 0.0)), "enemy_id": &"", "victory": false, "loaded": true}
	fade_to(scene)
	return true


func pending_return() -> Dictionary:
	return _pending_return


## Called by the battle scene when the player continues past the result screen.
func finish_battle(result: Dictionary) -> void:
	if _pending_return.is_empty():
		go_to("res://scenes/main/boot.tscn")
		return
	if result.get("outcome") == &"victory":
		_pending_return["victory"] = true
		WorldState.mark_defeated(_pending_return["scene"], _pending_return["enemy_id"])
		fade_to(_pending_return["scene"])
	else:
		_pending_return = {}
		fade_to(GAME_OVER_SCENE)


## Called by a field scene on ready: its return point (consumed once), or {} if it isn't ours.
func take_return(scene_path: String) -> Dictionary:
	if _pending_return.is_empty() or _pending_return["scene"] != scene_path:
		return {}
	var out: Dictionary = _pending_return
	_pending_return = {}
	return out


func last_destination() -> String:
	return _last_destination


func clear_handoff() -> void:
	_pending_battle = {}
	_pending_return = {}
	_last_destination = ""
