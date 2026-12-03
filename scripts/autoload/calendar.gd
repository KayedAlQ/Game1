extends Node
## The calendar service (M07). Time lives in GameState.data["calendar"] {day, slot, chapter};
## the rules live in CalendarRules (pure). This node moves time on and reacts to it.
##
## ONE path for every change of time (_move_to), M07 review #5:
##   1. refused while a missed moon is latched (until a rewind or a load);
##   2. state is written; if the day changed the DEADLINE IS DECIDED FIRST — a miss latches,
##      fires moon_missed and the terminal game-over transition, and no gameplay signal is sent;
##   3. otherwise signals, in this order: day_advanced(day) (if the day changed), then
##      slot_changed(slot) (if the slot changed or a new day began);
##   4. a new week (days 1, 8, 15…) writes the weekly checkpoint (slot 0), if it is eligible.
## Rest until evening at home (M13; a stand-in until the M14 day loop's "rest until evening"): the
## rest of the day passes; it's evening. False if it already is evening or night.
func rest_until_evening() -> bool:
	if CalendarRules.slot_index(slot()) < CalendarRules.slot_index(&"evening"):
		return _move_to(day(), &"evening")
	return false


## Montage skips go through the same path one day at a time, so the checkpoint is the week
## boundary itself, and a skip that then misses the moon keeps it (review #4).
##
## Checkpoints (review #2): written only when eligible (moon not missed, chapter known, no scene
## hand-off in flight) and offered only if SaveService.peek(slot 0) — the same candidate the
## load would use, backups included — is valid for the CURRENT chapter and not overdue.

signal moon_missed(chapter_id: StringName)

const GAME_OVER_SCENE: String = "res://scenes/main/game_over.tscn"

## Tests / sandboxes: don't route to the game-over scene on a missed moon (the signal still fires).
var route_game_over: bool = true
var _failed: bool = false ## a missed moon is latched until a rewind or a load
var _reason: StringName = &"" ## why the next game over happens (&"moon" | &"defeat")
var _fresh_run: bool = false ## a new game started: the next ensure_rewind_point() writes its week-1 checkpoint

const RUN_FLAG: StringName = &"run_id" ## which game a checkpoint belongs to (M10 review #6)


func _ready() -> void:
	EventBus.state_loaded.connect(func() -> void: _failed = false)


func day() -> int:
	return int(_cal()["day"])


func slot() -> StringName:
	return StringName(_cal()["slot"])


func chapter_id() -> String:
	var id: String = String(_cal().get("chapter", Chapters.FIRST))
	return id if Chapters.exists(id) else Chapters.FIRST


func chapter() -> ChapterDef:
	return Chapters.def(chapter_id())


## Everything the HUD needs, in one place.
func current() -> Dictionary:
	var d: int = day()
	var ch: ChapterDef = chapter()
	return {
		"day": d, "slot": slot(), "date": CalendarRules.date_label(d),
		"slot_name": CalendarRules.slot_name(slot()), "week": CalendarRules.week_of(d),
		"summer": CalendarRules.is_summer(d), "chapter": StringName(ch.id),
		"days_until_moon": ch.moon_day - d, "moon": CalendarRules.moon_illumination(d, ch.moon_day),
		"moon_waxing": CalendarRules.moon_waxing(d, ch.moon_day), "moon_done": is_moon_done(),
	}


func days_until_moon() -> int:
	return chapter().moon_day - day()


func is_summer() -> bool:
	return CalendarRules.is_summer(day())


func has_failed() -> bool:
	return _failed


## "" if `activity` may happen now, else why not.
func can_do(activity: StringName) -> String:
	if _failed:
		return "The moon has passed."
	return CalendarRules.can_do(activity, day(), slot())


## Does a town activity: checks the rules, then uses its slots. Returns "" or the reason it can't.
func spend(activity: StringName) -> String:
	var why: String = can_do(activity)
	if why != "":
		return why
	for i in CalendarRules.slot_cost(activity):
		advance_slot()
	return ""


func advance_slot() -> bool:
	var next: Dictionary = CalendarRules.next_slot(day(), slot())
	return _move_to(int(next["day"]), next["slot"])


## To the next morning (sleeping: from any slot).
func advance_day() -> bool:
	return _move_to(day() + 1, CalendarRules.SLOTS[0])


func sleep() -> bool:
	return advance_day()


## Back up from the Well: the trip used the day's working slots; it's evening now.
func return_from_dungeon() -> void:
	if CalendarRules.slot_index(slot()) < CalendarRules.slot_index(&"evening"):
		_move_to(day(), &"evening")


## Montage skip ("a week of building passes…"): n days, one at a time through the same path.
func skip_days(n: int, _reason_text: String = "") -> void:
	for i in maxi(n, 0):
		if not advance_day():
			return


## DEBUG (calendar test): jump forward to `target_day` morning, through the normal path.
func debug_jump_to(target_day: int) -> void:
	while day() < target_day and not _failed:
		if not advance_day():
			return


func mark_moon_done() -> void:
	GameState.set_flag(_moon_flag(chapter_id()), true) # EventBus.flag_set refreshes the HUD


func is_moon_done() -> bool:
	return bool(GameState.get_flag(_moon_flag(chapter_id()), false))


# --- game over & checkpoints -------------------------------------------------------------

## Set by the battle on defeat; the moon miss sets it itself.
func set_game_over_reason(reason: StringName) -> void:
	_reason = reason


## Read once by the game-over scene: the reason is consumed on arrival (review #3).
func take_game_over_reason() -> StringName:
	var r: StringName = _reason
	_reason = &""
	return r


## True when the live state may become the weekly checkpoint.
func can_checkpoint() -> String:
	if _failed:
		return "the moon was missed"
	if CalendarRules.deadline_missed(day(), chapter().moon_day, is_moon_done()):
		return "the moon is overdue"
	if SceneRouter.is_transitioning():
		return "a scene change is in flight"
	return ""


## Writes the weekly checkpoint if eligible. OK, ERR_UNAVAILABLE (not eligible) or the save error.
func autosave() -> Error:
	if can_checkpoint() != "":
		return ERR_UNAVAILABLE
	return SaveService.save(SaveService.AUTOSAVE_SLOT)


## The checkpoint state a rewind would load, or {} if there is none usable for this chapter.
func rewind_point() -> Dictionary:
	var st: Dictionary = SaveService.peek(SaveService.AUTOSAVE_SLOT)
	if st.is_empty():
		return {}
	var cal: Dictionary = st["calendar"]
	if String(cal.get("chapter", "")) != chapter_id():
		return {} # from another chapter: not this failure's week
	if String((st["flags"] as Dictionary).get(String(RUN_FLAG), "")) != String(GameState.get_flag(RUN_FLAG, "")):
		return {} # an older game's checkpoint is never this run's week (review #6)
	var ch: ChapterDef = chapter()
	var done: bool = bool((st["flags"] as Dictionary).get(_moon_flag(chapter_id()), false))
	if CalendarRules.deadline_missed(int(cal["day"]), ch.moon_day, done):
		return {} # an overdue snapshot would fail again at once
	return st


func has_rewind_point() -> bool:
	return not rewind_point().is_empty()


## Starts a new game's run: fresh state is the caller's; this gives the run its own id so no older
## game's checkpoint can be rewound into, and makes the next ensure_rewind_point() write week 1.
func start_new_run() -> void:
	clear_failure()
	GameState.set_flag(RUN_FLAG, "%d-%d" % [int(Time.get_unix_time_from_system() * 1000.0), randi()])
	_fresh_run = true


## Makes sure a checkpoint exists. Waits for any scene hand-off to finish first so the scene has
## placed Humaid (review #6). Scenes call this AFTER restoring the player. Returns OK, the save
## error (the scene tells the player), or ERR_UNAVAILABLE when no checkpoint may be written now.
func ensure_rewind_point() -> Error:
	if SceneRouter.is_transitioning():
		await SceneRouter.transition_finished
	if not _fresh_run and has_rewind_point():
		return OK
	var err: Error = autosave()
	if err == OK:
		_fresh_run = false
	return err


## Game over → back to the start of the week. Validates the checkpoint and that the router is free
## BEFORE touching live state; OK only when the load happened and the trip there has started.
## `go_there` = false (the calendar test's sandbox): load only, stay in the current scene.
func rewind(go_there: bool = true) -> Error:
	if SceneRouter.is_transitioning():
		return ERR_BUSY
	if not has_rewind_point():
		return ERR_FILE_NOT_FOUND
	var err: Error = SaveService.load(SaveService.AUTOSAVE_SLOT)
	if err != OK:
		return err
	_failed = false
	_reason = &""
	if go_there and SceneRouter.resume_saved() == &"busy":
		return ERR_BUSY # can't happen: the router was free and nothing ran in between
	return OK


# --- the one path ------------------------------------------------------------------------

func _move_to(new_day: int, new_slot: StringName) -> bool:
	if _failed:
		return false
	var old_day: int = day()
	var old_slot: StringName = slot()
	if new_day == old_day and new_slot == old_slot:
		return true
	_cal()["day"] = new_day
	_cal()["slot"] = String(new_slot)
	if new_day != old_day and CalendarRules.deadline_missed(new_day, chapter().moon_day, is_moon_done()):
		_miss_moon()
		return false
	if new_day != old_day:
		EventBus.day_advanced.emit(new_day)
	EventBus.slot_changed.emit(new_slot)
	if new_day != old_day and CalendarRules.is_week_start(new_day):
		autosave()
	return true


func _miss_moon() -> void:
	_failed = true
	_reason = &"moon"
	moon_missed.emit(StringName(chapter_id()))
	if route_game_over:
		SceneRouter.force_to(GAME_OVER_SCENE)


func _moon_flag(id: String) -> String:
	return "moon_done_" + id


func _cal() -> Dictionary:
	return GameState.data["calendar"]


## Forget a latched failure and any pending reason (tests; leaving the calendar test's sandbox).
func clear_failure() -> void:
	_failed = false
	_reason = &""
	_fresh_run = false
