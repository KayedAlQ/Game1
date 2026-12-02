extends Node
## Save/load: versioned JSON envelopes in user://saves/slot_N.json (+ optional slot_N.png thumbnail).
##
## Envelope: {schema_version, game_version, saved_at, state}. The version lives ONLY here.
##
## SAVE (M04 review #1): sanitise + validate state → write a uniquely named staging file
##   slot_N.json.new.<usec> → re-read and verify it → ONLY THEN rotate: a VALID primary becomes
##   .bak (a damaged primary is discarded, so it never replaces a good backup) → promote staging
##   to primary → clean leftovers. A failure before promotion leaves the old generation intact.
## LOAD: candidates in order primary → newest verified staging file (interrupted save) → .bak.
##   Each is parsed, recognised, migrated, sanitised and validated; the first good one replaces
##   GameState.data, then EventBus.state_loaded fires. Nothing half-loads. Recovery is reported
##   through last_warning().

const DEFAULT_DIR: String = "user://saves"
const AUTOSAVE_SLOT: int = 0 ## weekly autosave / rewind point (M07)
const THUMB_SIZE: Vector2i = Vector2i(320, 180)

var save_dir: String = DEFAULT_DIR
## TEST HOOK (fault injection): &"fail_write", &"crash_before_rotate", &"crash_after_rotate".
var fault: StringName = &""
var _last_error: String = ""
var _last_warning: String = ""


func is_ready() -> bool:
	return true


func slot_path(slot: int) -> String:
	return "%s/slot_%d.json" % [save_dir, slot]


func thumbnail_path(slot: int) -> String:
	return "%s/slot_%d.png" % [save_dir, slot]


## Reason for the last failed save/load ("" if it succeeded).
func last_error() -> String:
	return _last_error


## Non-fatal note from the last load, e.g. recovered from a backup ("" if none).
func last_warning() -> String:
	return _last_warning


func save(slot: int, thumbnail: Image = null) -> Error:
	_last_error = ""
	_last_warning = ""
	EventBus.before_save.emit()
	var clean: Dictionary = StateSchema.sanitize(GameState.data)
	if not clean["ok"]:
		return _fail(ERR_INVALID_DATA, "Can't save: " + str(clean["reason"]))
	var problem: String = StateSchema.validate(clean["value"])
	if problem != "":
		return _fail(ERR_INVALID_DATA, "Can't save: " + problem)
	var envelope: Dictionary = {
		"schema_version": SaveMigrations.CURRENT,
		"game_version": str(ProjectSettings.get_setting("application/config/version", "0.0.0")),
		"saved_at": Time.get_datetime_string_from_system(true) + "Z",
		"state": clean["value"],
	}
	var err: Error = DirAccess.make_dir_recursive_absolute(save_dir)
	if err != OK:
		return _fail(err, "Can't create the save folder (%s)" % error_string(err))
	var path: String = slot_path(slot)
	var staged: String = "%s.new.%d" % [path, Time.get_ticks_usec()]
	# 1. Stage.
	err = _write_text(staged, JSON.stringify(envelope, "\t", false, true))
	if err != OK:
		_remove(staged)
		return _fail(err, "Can't write the save file (%s)" % error_string(err))
	# 2. Verify what actually landed on disk.
	if _decode_file(staged)["status"] != "ok":
		_remove(staged)
		return _fail(ERR_FILE_CORRUPT, "The save didn't verify after writing; nothing was changed")
	if fault == &"crash_before_rotate":
		return ERR_BUSY
	# 3. Rotate: keep the last GOOD generation as .bak.
	if FileAccess.file_exists(path):
		if _decode_file(path)["status"] == "ok":
			var bak: String = path + ".bak"
			if FileAccess.file_exists(bak):
				_remove(bak)
			err = DirAccess.rename_absolute(path, bak)
			if err != OK:
				_remove(staged)
				return _fail(err, "Can't keep a backup of the previous save; nothing was changed")
		else:
			_remove(path) # damaged primary: discard it, keep the existing good .bak
	if fault == &"crash_after_rotate":
		return ERR_BUSY
	# 4. Promote.
	err = DirAccess.rename_absolute(staged, path)
	if err != OK:
		return _fail(err, "Can't finish the save (it will be recovered on next load)")
	# 5. Clean leftovers from earlier interrupted saves.
	for leftover: String in _staged_files(slot):
		_remove(leftover)
	_publish_thumbnail(slot, thumbnail)
	return OK


## The state `load(slot)` WOULD apply (same candidates, same order, same checks), without
## touching GameState. {} if no candidate is usable. Used to vet a checkpoint before loading it.
func peek(slot: int) -> Dictionary:
	for c: Dictionary in _load_candidates(slot):
		if FileAccess.file_exists(c["path"]):
			var decoded: Dictionary = _decode_file(c["path"])
			if decoded["status"] == "ok":
				return decoded["state"]
	return {}


func _load_candidates(slot: int) -> Array[Dictionary]:
	var path: String = slot_path(slot)
	var candidates: Array[Dictionary] = [{"path": path, "label": ""}]
	for staged: String in _staged_files(slot):
		candidates.append({"path": staged, "label": "an unfinished save"})
	candidates.append({"path": path + ".bak", "label": "the backup"})
	return candidates


func load(slot: int) -> Error:
	_last_error = ""
	_last_warning = ""
	var candidates: Array[Dictionary] = _load_candidates(slot)
	var found_any: bool = false
	var first_problem: Dictionary = {}
	for c: Dictionary in candidates:
		if not FileAccess.file_exists(c["path"]):
			continue
		found_any = true
		var decoded: Dictionary = _decode_file(c["path"])
		if decoded["status"] == "ok":
			GameState.data = decoded["state"]
			if c["label"] != "":
				_last_warning = "Slot %d was damaged or incomplete; recovered from %s." % [slot, c["label"]]
				push_warning("SaveService: " + _last_warning)
			EventBus.state_loaded.emit()
			return OK
		if first_problem.is_empty():
			first_problem = decoded
	if not found_any:
		return _fail(ERR_FILE_NOT_FOUND, "No save in slot %d" % slot)
	match first_problem.get("status", "damaged"):
		"newer":
			return _fail(ERR_FILE_UNRECOGNIZED, "Save slot %d is from a newer version of the game" % slot)
		"invalid":
			return _fail(ERR_INVALID_DATA, "Save slot %d is invalid: %s" % [slot, first_problem.get("message", "")])
		_:
			return _fail(ERR_FILE_CORRUPT, "Save slot %d is damaged and can't be read" % slot)


## One entry per slot that has any files, sorted by slot. Uses the SAME decode path as load():
## {slot, status ("ok" | "recovered" | "newer" | "invalid" | "damaged"), saved_at, day,
##  game_version, thumbnail}.
func list_slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not DirAccess.dir_exists_absolute(save_dir):
		return out
	var slots: Dictionary = {}
	for file: String in DirAccess.get_files_at(save_dir):
		if not file.begins_with("slot_"):
			continue
		var num: String = file.trim_prefix("slot_").get_slice(".", 0)
		if num.is_valid_int():
			slots[int(num)] = true
	for slot: int in slots:
		var info: Dictionary = {"slot": slot, "status": "damaged", "saved_at": "", "day": 0, "game_version": "",
			"thumbnail": thumbnail_path(slot) if FileAccess.file_exists(thumbnail_path(slot)) else ""}
		var candidates: Array[String] = [slot_path(slot)]
		candidates.append_array(_staged_files(slot))
		candidates.append(slot_path(slot) + ".bak")
		var first: bool = true
		for p: String in candidates:
			if not FileAccess.file_exists(p):
				first = false
				continue
			var d: Dictionary = _decode_file(p)
			if d["status"] == "ok":
				info["status"] = "ok" if first else "recovered"
				info["saved_at"] = d["saved_at"]
				info["game_version"] = d["game_version"]
				info["day"] = int(d["state"]["calendar"]["day"])
				break
			if first:
				info["status"] = d["status"]
			first = false
		out.append(info)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["slot"] < b["slot"])
	return out


## Removes every file belonging to `slot` (primary, backup, staging, thumbnail). OK only if all are gone.
func delete(slot: int) -> Error:
	_last_error = ""
	var files: Array[String] = _slot_files(slot)
	if files.is_empty():
		return ERR_FILE_NOT_FOUND
	var stuck: PackedStringArray = []
	for p: String in files:
		_remove(p)
		if FileAccess.file_exists(p):
			stuck.append(p.get_file())
	if not stuck.is_empty():
		return _fail(ERR_FILE_CANT_WRITE, "Couldn't remove: " + ", ".join(stuck))
	return OK


# --- internals ---

## Decodes one file without touching GameState: parse → recognise → migrate → sanitise → validate.
## {status: "ok"|"damaged"|"newer"|"invalid", state, saved_at, game_version, message}
func _decode_file(path: String) -> Dictionary:
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return {"status": "damaged"}
	var version: int = SaveMigrations.detect_version(json.data)
	if version == SaveMigrations.UNKNOWN:
		return {"status": "damaged"}
	if version > SaveMigrations.CURRENT:
		return {"status": "newer"}
	var env: Dictionary = SaveMigrations.migrate(json.data)
	if env.is_empty():
		return {"status": "damaged"}
	var clean: Dictionary = StateSchema.sanitize(env["state"], true)
	if not clean["ok"]:
		return {"status": "invalid", "message": clean["reason"]}
	var problem: String = StateSchema.validate(clean["value"])
	if problem != "":
		return {"status": "invalid", "message": problem}
	return {"status": "ok", "state": clean["value"], "saved_at": str(env.get("saved_at", "")),
		"game_version": str(env.get("game_version", ""))}


func _write_text(path: String, text: String) -> Error:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	if fault == &"fail_write":
		f.store_string(text.substr(0, text.length() / 2)) # simulate a short write
		f.close()
		return ERR_FILE_CANT_WRITE
	var ok: bool = f.store_string(text)
	var err: Error = f.get_error()
	f.close()
	if not ok or err != OK:
		return err if err != OK else ERR_FILE_CANT_WRITE
	return OK


## Staging files for `slot`, newest first.
func _staged_files(slot: int) -> Array[String]:
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(save_dir):
		return out
	var prefix: String = slot_path(slot).get_file() + ".new."
	var names: PackedStringArray = []
	for file: String in DirAccess.get_files_at(save_dir):
		if file.begins_with(prefix):
			names.append(file)
	names.sort()
	names.reverse()
	for n: String in names:
		out.append(save_dir + "/" + n)
	return out


func _slot_files(slot: int) -> Array[String]:
	var out: Array[String] = []
	if not DirAccess.dir_exists_absolute(save_dir):
		return out
	var base: String = "slot_%d." % slot
	for file: String in DirAccess.get_files_at(save_dir):
		if file.begins_with(base):
			out.append(save_dir + "/" + file)
	return out


func _remove(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


func _fail(err: Error, message: String) -> Error:
	_last_error = message
	push_warning("SaveService: " + message)
	return err


## Writes the thumbnail via a temp file; with no image, removes any stale thumbnail so an old
## picture is never shown for a new save (M04 review #10).
func _publish_thumbnail(slot: int, image: Image) -> void:
	var dest: String = thumbnail_path(slot)
	if image == null or image.is_empty():
		_remove(dest)
		return
	var img: Image = image.duplicate() as Image
	img.resize(THUMB_SIZE.x, THUMB_SIZE.y, Image.INTERPOLATE_BILINEAR)
	var tmp: String = dest + ".tmp"
	if img.save_png(tmp) != OK:
		_remove(tmp)
		_remove(dest)
		return
	_remove(dest)
	if DirAccess.rename_absolute(tmp, dest) != OK:
		_remove(tmp)
