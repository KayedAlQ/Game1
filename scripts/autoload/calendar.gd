extends Node
## The calendar service (M07). Time lives in GameState.data["calendar"] {day, slot, chapter};
## the rules live in CalendarRules (pure). This node moves time on and reacts to it:
##   - every slot change → EventBus.slot_changed; every new day → EventBus.day_advanced;
##   - a new week (days 1, 8, 15…) → weekly autosave (SaveService.AUTOSAVE_SLOT) = rewind point;
##   - the night of the chapter's full moon passes without the task done → moon_missed →
##     game over ("the Well takes what it holds") → rewind() to the last weekly autosave.
## Time passes through: town actions (spend), sleeping (sleep), coming back up from the Well
## (return_from_dungeon: the day's trip is spent, it's evening) and montage skips (skip_days).

signal moon_missed(chapter_id: StringName)

const CHAPTER_DIR: String = "res://data/chapters/"
const GAME_OVER_SCENE: String = "res://scenes/main/game_over.tscn"

## Tests: don't route to the game-over scene on a missed moon (the signal still fires).
var route_game_over: bool = true
## Why the last game over happened (&"moon" or &"defeat"); read by the game-over scene.
var game_over_reason: StringName = &""


func day() -> int:
	return int(_cal()["day"])


func slot() -> StringName:
	return StringName(_cal()["slot"])


func chapter() -> ChapterDef:
	var path: String = CHAPTER_DIR + String(_cal().get("chapter", "chapter_1")) + ".tres"
	var c := load(path) as ChapterDef if ResourceLoader.exists(path) else null
	return c if c else load(CHAPTER_DIR + "chapter_1.tres") as ChapterDef


## Everything the HUD needs, in one place.
func current() -> Dictionary:
	var d: int = day()
	var ch: ChapterDef = chapter()
	return {
		"day": d, "slot": slot(), "date": CalendarRules.date_label(d),
		"slot_name": CalendarRules.slot_name(slot()), "week": CalendarRules.week_of(d),
		"summer": CalendarRules.is_summer(d), "chapter": ch.id,
		"days_until_moon": ch.moon_day - d, "moon": CalendarRules.moon_illumination(d, ch.moon_day),
		"moon_done": is_moon_done(),
	}


func days_until_moon() -> int:
	return chapter().moon_day - day()


func is_summer() -> bool:
	return CalendarRules.is_summer(day())


## "" if `activity` may happen now, else why not.
func can_do(activity: StringName) -> String:
	return CalendarRules.can_do(activity, day(), slot())


## Does a town activity: checks the rules, then uses its slots. Returns "" or the reason it can't.
func spend(activity: StringName) -> String:
	var why: String = can_do(activity)
	if why != "":
		return why
	for i in CalendarRules.slot_cost(activity):
		advance_slot()
	return ""


func advance_slot() -> void:
	var next: Dictionary = CalendarRules.next_slot(day(), slot())
	_set_time(int(next["day"]), next["slot"])


## To the next morning (sleeping: from any slot).
func advance_day() -> void:
	_set_time(day() + 1, CalendarRules.SLOTS[0])


func sleep() -> void:
	advance_day()


## Back up from the Well: the trip used the day's working slots; it's evening now.
func return_from_dungeon() -> void:
	if CalendarRules.slot_index(slot()) < CalendarRules.slot_index(&"evening"):
		_set_time(day(), &"evening")


## Montage skip ("a week of building passes…"): n days, one autosave at the end if a week began.
func skip_days(n: int, _reason: String = "") -> void:
	if n <= 0:
		return
	var start: int = day()
	var week_began: bool = false
	for i in n:
		_cal()["day"] = start + i + 1
		_cal()["slot"] = String(CalendarRules.SLOTS[0])
		week_began = week_began or CalendarRules.is_week_start(start + i + 1)
		EventBus.day_advanced.emit(start + i + 1)
		if _check_moon():
			return
	EventBus.slot_changed.emit(slot())
	if week_began:
		autosave()


func mark_moon_done() -> void:
	GameState.set_flag(_moon_flag(), true)


func is_moon_done() -> bool:
	return bool(GameState.get_flag(_moon_flag(), false))


## Writes the weekly rewind point. OK or the save error.
func autosave() -> Error:
	return SaveService.save(SaveService.AUTOSAVE_SLOT)


func has_rewind_point() -> bool:
	return FileAccess.file_exists(SaveService.slot_path(SaveService.AUTOSAVE_SLOT))


## Makes sure a rewind point exists (a new game's first scene calls this).
func ensure_rewind_point() -> void:
	if not has_rewind_point():
		autosave()


## Game over → back to the start of the week: load the weekly autosave and go where it was made.
func rewind() -> Error:
	var err: Error = SaveService.load(SaveService.AUTOSAVE_SLOT)
	if err == OK:
		game_over_reason = &""
		SceneRouter.resume_saved()
	return err


func _set_time(new_day: int, new_slot: StringName) -> void:
	var old_day: int = day()
	_cal()["day"] = new_day
	_cal()["slot"] = String(new_slot)
	EventBus.slot_changed.emit(new_slot)
	if new_day != old_day:
		EventBus.day_advanced.emit(new_day)
		if _check_moon():
			return
		if CalendarRules.is_week_start(new_day):
			autosave()


## True if the moon was just missed (and game over has been triggered).
func _check_moon() -> bool:
	var ch: ChapterDef = chapter()
	if not CalendarRules.deadline_missed(day(), ch.moon_day, is_moon_done()):
		return false
	game_over_reason = &"moon"
	moon_missed.emit(ch.id)
	if route_game_over:
		SceneRouter.clear_handoff()
		SceneRouter.fade_to(GAME_OVER_SCENE)
	return true


func _moon_flag() -> StringName:
	return StringName("moon_done_" + String(_cal().get("chapter", "chapter_1")))


func _cal() -> Dictionary:
	return GameState.data["calendar"]
