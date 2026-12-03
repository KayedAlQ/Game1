extends Node
## Scene changes, fades, and the field → battle → field hand-off (M06).
##
## start_battle(): remembers the return point (scene, Humaid's position + facing, enemy id) and the
##   battle setup (encounter, opening), then fades to the battle scene.
## The battle scene calls take_pending_battle() on ready, and finish_battle(result, token) when done
## (the token from start_battle pairs a battle with its return point; stale ones are ignored):
##   victory → enemy marked defeated in WorldState, fade back to the field scene;
##   defeat  → game-over scene (the calendar rewind replaces this in M07).
## The field scene calls take_return(its_path) on ready to restore Humaid and remove defeated enemies.
## One transition at a time: fade_to/start_battle/resume_saved refuse while one is in flight
## (is_transitioning()); a failed scene change rolls the hand-off back (transition_failed).
## resume_saved(): after a load, to the saved field scene, or to town if the save has no usable place.
## navigate = false (tests) records everything but doesn't change scenes; simulate_fades = true
## additionally runs the real fade tweens so the one-transition rule can be tested.

const BATTLE_SCENE: String = "res://scenes/battle/battle.tscn"
const GAME_OVER_SCENE: String = "res://scenes/main/game_over.tscn"
## Al-Nadra (M10): the town everywhere — new game, the Well's way up, a save with no usable place.
const TOWN_SCENE: String = "res://scenes/town/al_nadra.tscn"
const FADE_TIME: float = 0.25

signal transition_failed(scene_path: String)
signal transition_finished(scene_path: String) ## the fade-in after a scene change completed

## Scenes a save may point at (resume_saved maps anything else to town).
const FIELD_SCENES: PackedStringArray = [
	"res://scenes/town/al_nadra.tscn", "res://scenes/main/courtyard_test.tscn", "res://scenes/dungeon/test_room.tscn",
	"res://scenes/dungeon/layer_1/section_a.tscn"]

var navigate: bool = true
## Tests: run the real fade tweens (and the one-transition rule) even with navigate = false.
var simulate_fades: bool = false
var _pending_battle: Dictionary = {}
var _pending_return: Dictionary = {}
var _last_destination: String = ""
var _fade: ColorRect
var _busy: bool = false
var _transition: Tween
var _next_token: int = 0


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
## With navigation off (tests) it records the destination and still checks the scene exists.
func go_to(scene_path: String) -> Error:
	_last_destination = scene_path
	if not ResourceLoader.exists(scene_path):
		push_warning("SceneRouter: scene not found: %s" % scene_path)
		return ERR_FILE_NOT_FOUND
	if not navigate:
		return OK
	var err: Error = get_tree().change_scene_to_file(scene_path)
	if err != OK:
		push_error("SceneRouter: failed to open %s (%s)" % [scene_path, error_string(err)])
	return err


## True while a fade/scene change is in flight. Scenes block field input and menus meanwhile.
func is_transitioning() -> bool:
	return _busy


## Fade out → change scene → fade in. ONE transition at a time (M06 review #1): a request made
## while another is in flight is refused (returns false) — it never redirects or doubles it.
## If the scene change fails, the hand-off is rolled back and transition_failed is emitted so
## the old scene can give control back (M06 review #2).
func fade_to(scene_path: String) -> bool:
	if _busy:
		push_warning("SceneRouter: busy (going to %s); ignored %s" % [_last_destination, scene_path])
		return false
	if not navigate and not simulate_fades:
		return _arrive(scene_path)
	_busy = true
	_last_destination = scene_path
	_transition = create_tween()
	_transition.tween_property(_fade, "color:a", 1.0, FADE_TIME)
	_transition.tween_callback(func() -> void: _arrive(scene_path))
	_transition.tween_property(_fade, "color:a", 0.0, FADE_TIME)
	_transition.tween_callback(func() -> void:
		_busy = false
		transition_finished.emit(scene_path))
	return true


## TERMINAL transition (game over): the one exception to "one transition at a time". Cancels any
## transition in flight and any pending hand-off, then goes to `scene_path` (M07 review #3).
func force_to(scene_path: String) -> bool:
	if _transition and _transition.is_valid():
		_transition.kill()
	_transition = null
	_busy = false
	_pending_battle = {}
	_pending_return = {}
	return fade_to(scene_path)


func _arrive(scene_path: String) -> bool:
	if go_to(scene_path) == OK:
		return true
	_pending_battle = {}
	_pending_return = {}
	transition_failed.emit(scene_path)
	return false


## Starts a field battle. Returns its token (> 0), or 0 if refused (a transition is in flight or a
## battle hand-off is already pending). The token pairs the battle setup with its return point;
## finish_battle() must present it (M06 review #2).
func start_battle(encounter: EncounterDef, opening: StringName, enemy_id: StringName,
		return_scene: String, position: Vector3, yaw: float) -> int:
	if _busy or not _pending_battle.is_empty():
		return 0
	_next_token += 1
	var token: int = _next_token
	_pending_battle = {"encounter": encounter, "opening": opening, "token": token}
	_pending_return = {"scene": return_scene, "position": position, "yaw": yaw, "enemy_id": enemy_id,
		"victory": false, "token": token}
	if not fade_to(BATTLE_SCENE):
		_pending_battle = {}
		_pending_return = {}
		return 0
	return token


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
## so the field scene restores him and drops defeated enemies).
## &"resumed" — going to the saved spot; &"fallback" — the save has no usable place (old save,
## unknown or non-field scene), so going to town instead (M06 review #5); &"busy" — refused,
## a transition is already in flight (the caller must not have loaded; see PauseMenu).
func resume_saved() -> StringName:
	if _busy:
		return &"busy"
	var player: Dictionary = GameState.data.get("player", {})
	var scene: String = str(player.get("scene", ""))
	var pos: Variant = player.get("position")
	_pending_battle = {}
	if not is_field_scene(scene) or typeof(pos) != TYPE_ARRAY or (pos as Array).size() != 3:
		_pending_return = {}
		fade_to(TOWN_SCENE)
		return &"fallback"
	_pending_return = {"scene": scene, "position": Vector3(float(pos[0]), float(pos[1]), float(pos[2])),
		"yaw": float(player.get("yaw", 0.0)), "enemy_id": &"", "victory": false, "loaded": true}
	if not fade_to(scene):
		_pending_return = {}
		return &"busy"
	return &"resumed"


## A scene the player can stand in (and therefore be saved in).
func is_field_scene(scene_path: String) -> bool:
	return scene_path in FIELD_SCENES and ResourceLoader.exists(scene_path)


func pending_return() -> Dictionary:
	return _pending_return


## Called by the battle scene when the player continues past the result screen. `token` must be
## the one start_battle() returned; anything else is ignored (returns false).
func finish_battle(result: Dictionary, token: int) -> bool:
	if _pending_return.is_empty() or int(_pending_return.get("token", -1)) != token:
		push_warning("SceneRouter: finish_battle with a stale or unknown battle; ignored")
		return false
	if result.get("outcome") == &"victory":
		_pending_return["victory"] = true
		if StringName(_pending_return["enemy_id"]) != &"": # room fights (monster pit) mark nothing
			WorldState.mark_defeated(_pending_return["scene"], _pending_return["enemy_id"])
		return fade_to(_pending_return["scene"])
	_pending_return = {}
	return fade_to(GAME_OVER_SCENE)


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
	if _transition and _transition.is_valid():
		_transition.kill()
	_transition = null
	_busy = false
	if _fade:
		_fade.color.a = 0.0
