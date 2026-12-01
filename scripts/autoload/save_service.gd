extends Node
## Save/load: versioned JSON envelopes in user://saves/slot_N.json (+ optional slot_N.png thumbnail).
##
## Envelope: {schema_version, game_version, saved_at, state}. The version lives ONLY here.
## Save:  EventBus.before_save → validate state → write slot_N.json.tmp → previous file becomes
##        slot_N.json.bak → tmp renamed into place (a crash mid-write never corrupts the slot).
## Load:  read → parse → refuse newer versions → migrate → normalise → validate → only then
##        replace GameState.data → EventBus.state_loaded. A bad file never half-loads.

const DEFAULT_DIR: String = "user://saves"
const AUTOSAVE_SLOT: int = 0 ## weekly autosave / rewind point (M07)
const THUMB_SIZE: Vector2i = Vector2i(320, 180)

var save_dir: String = DEFAULT_DIR
var _last_error: String = ""


func is_ready() -> bool:
	return true


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_dir, slot]


func thumbnail_path(slot: int) -> String:
	return "%s/slot_%d.png" % [save_dir, slot]


## Human-readable reason for the last failed save/load ("" if the last call succeeded).
func last_error() -> String:
	return _last_error


func save(slot: int) -> Error:
	_last_error = ""
	EventBus.before_save.emit()
	var state: Variant = StateSchema.normalize(GameState.data)
	var problem: String = StateSchema.validate(state)
	if problem != "":
		return _fail(ERR_INVALID_DATA, "Can't save: " + problem)
	var envelope: Dictionary = {
		"schema_version": SaveMigrations.CURRENT,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"saved_at": Time.get_datetime_string_from_system(true) + "Z",
		"state": state,
	}
	var err: Error = DirAccess.make_dir_recursive_absolute(save_dir)
	if err != OK:
		return _fail(err, "Can't create the save folder (%s)" % error_string(err))
	var path: String = slot_path(slot)
	var tmp: String = path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return _fail(FileAccess.get_open_error(), "Can't write the save file")
	f.store_string(JSON.stringify(envelope, "\t"))
	f.close()
	if FileAccess.file_exists(path):
		var bak: String = path + ".bak"
		if FileAccess.file_exists(bak):
			DirAccess.remove_absolute(bak)
		err = DirAccess.rename_absolute(path, bak)
		if err != OK:
			DirAccess.remove_absolute(tmp)
			return _fail(err, "Can't keep a backup of the previous save")
	err = DirAccess.rename_absolute(tmp, path)
	if err != OK:
		return _fail(err, "Can't finish writing the save")
	_save_thumbnail(slot)
	return OK


func load(slot: int) -> Error:
	_last_error = ""
	var path: String = slot_path(slot)
	if not FileAccess.file_exists(path):
		return _fail(ERR_FILE_NOT_FOUND, "No save in slot %d" % slot)
	var parsed: Variant = _parse(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return _fail(ERR_FILE_CORRUPT, "Save slot %d is damaged and can't be read" % slot)
	var raw: Dictionary = parsed
	if raw.has("state") and int(raw.get("schema_version", 0)) > SaveMigrations.CURRENT:
		return _fail(ERR_FILE_UNRECOGNIZED, "Save slot %d is from a newer version of the game" % slot)
	var env: Dictionary = SaveMigrations.migrate(raw)
	if env.is_empty():
		return _fail(ERR_FILE_UNRECOGNIZED, "Save slot %d is from a newer version of the game" % slot)
	var state: Variant = StateSchema.normalize(env["state"])
	var problem: String = StateSchema.validate(state)
	if problem != "":
		return _fail(ERR_INVALID_DATA, "Save slot %d is invalid: %s" % [slot, problem])
	GameState.data = state
	EventBus.state_loaded.emit()
	return OK


## Saved slots, sorted by slot number: {slot, saved_at, day, game_version, corrupt, thumbnail}.
func list_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(save_dir):
		return out
	for file: String in DirAccess.get_files_at(save_dir):
		if not (file.begins_with("slot_") and file.ends_with(".json")):
			continue
		var num: String = file.trim_prefix("slot_").trim_suffix(".json")
		if not num.is_valid_int():
			continue
		var slot: int = int(num)
		var info: Dictionary = {"slot": slot, "saved_at": "", "day": 0, "game_version": "", "corrupt": false,
			"thumbnail": thumbnail_path(slot) if FileAccess.file_exists(thumbnail_path(slot)) else ""}
		var parsed: Variant = _parse(FileAccess.get_file_as_string(slot_path(slot)))
		if typeof(parsed) == TYPE_DICTIONARY and (parsed as Dictionary).has("state"):
			var env: Dictionary = parsed
			info["saved_at"] = str(env.get("saved_at", ""))
			info["game_version"] = str(env.get("game_version", ""))
			var cal: Variant = (env["state"] as Dictionary).get("calendar", {}) if typeof(env["state"]) == TYPE_DICTIONARY else {}
			info["day"] = int((cal as Dictionary).get("day", 0)) if typeof(cal) == TYPE_DICTIONARY else 0
		else:
			info["corrupt"] = true
		out.append(info)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["slot"] < b["slot"])
	return out


func delete(slot: int) -> Error:
	var path: String = slot_path(slot)
	if not FileAccess.file_exists(path):
		return ERR_FILE_NOT_FOUND
	for p: String in [path, path + ".bak", path + ".tmp", thumbnail_path(slot)]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	return OK


## Parses JSON quietly (JSON.parse_string prints an engine error on bad input); null on failure.
func _parse(text: String) -> Variant:
	var json := JSON.new()
	if json.parse(text) != OK:
		return null
	return json.data


func _fail(err: Error, message: String) -> Error:
	_last_error = message
	push_warning("SaveService: " + message)
	return err


## Best-effort screenshot of the current view; skipped when there's no real display.
func _save_thumbnail(slot: int) -> void:
	if DisplayServer.get_name() == "headless" or not is_inside_tree():
		return
	var tex: ViewportTexture = get_viewport().get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return
	img.resize(THUMB_SIZE.x, THUMB_SIZE.y, Image.INTERPOLATE_BILINEAR)
	img.save_png(thumbnail_path(slot))
