class_name CalendarRules
extends RefCounted
## Pure calendar rules (M07). Day 1 = 1 September (the morning after the prologue).
## Slots: morning · afternoon · evening · night; night rolls into the next morning.
## Weeks are 7-day blocks from day 1 (week starts: 1, 8, 15…), the weekly autosave points.
## Summer = May–September: afternoons are too hot for outdoor work (GDD §5).

const SLOTS: Array[StringName] = [&"morning", &"afternoon", &"evening", &"night"]
const SLOT_NAMES: Dictionary = {&"morning": "Morning", &"afternoon": "Afternoon",
	&"evening": "Evening", &"night": "Night"}
const START_MONTH: int = 9
const MONTH_DAYS: Array[int] = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
const MONTH_NAMES: Array[String] = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug",
	"Sep", "Oct", "Nov", "Dec"]
const SUMMER_MONTHS: Array[int] = [5, 6, 7, 8, 9]
const SYNODIC: float = 29.53 ## days from full moon to full moon
## activity → slots it may start in. Delves start in the morning only
## (Kayed 2026-12-03, design/gdd/calendar.md R12).
const ALLOWED: Dictionary = {
	&"dungeon": [&"morning"],
	&"town_outdoor": [&"morning", &"afternoon", &"evening"],
	&"town_indoor": [&"morning", &"afternoon", &"evening"],
	&"social": [&"evening"],
	&"sleep": [&"morning", &"afternoon", &"evening", &"night"],
}
const COST: Dictionary = {&"town_outdoor": 1, &"town_indoor": 1, &"social": 1}


static func date_of(day: int) -> Dictionary:
	var month: int = START_MONTH
	var dom: int = maxi(day, 1)
	while dom > MONTH_DAYS[month - 1]:
		dom -= MONTH_DAYS[month - 1]
		month = month % 12 + 1
	return {"month": month, "dom": dom}


static func date_label(day: int) -> String:
	var d: Dictionary = date_of(day)
	return "%d %s" % [d["dom"], MONTH_NAMES[int(d["month"]) - 1]]


static func slot_index(slot: StringName) -> int:
	return maxi(SLOTS.find(slot), 0)


static func slot_name(slot: StringName) -> String:
	return SLOT_NAMES.get(slot, "Morning")


static func next_slot(day: int, slot: StringName) -> Dictionary:
	var i: int = slot_index(slot)
	if i >= SLOTS.size() - 1:
		return {"day": day + 1, "slot": SLOTS[0]}
	return {"day": day, "slot": SLOTS[i + 1]}


static func is_week_start(day: int) -> bool:
	return day >= 1 and (day - 1) % 7 == 0


static func week_of(day: int) -> int:
	return (maxi(day, 1) - 1) / 7 + 1


static func is_summer(day: int) -> bool:
	return int(date_of(day)["month"]) in SUMMER_MONTHS


## "" if `activity` may start now, else a short reason for the player.
static func can_do(activity: StringName, day: int, slot: StringName) -> String:
	if not ALLOWED.has(activity):
		return "You can't do that."
	if not (slot in ALLOWED[activity]):
		match activity:
			&"dungeon":
				return "The Well is entered in the morning."
			&"social":
				return "The majlis gathers in the evening."
			_:
				return "It's night. Time to rest."
	if activity == &"town_outdoor" and slot == &"afternoon" and is_summer(day):
		return "Too hot to work outside on a summer afternoon. Rest, or work indoors."
	return ""


## Slots an activity uses up when done (the dungeon trip ends when you come back up).
static func slot_cost(activity: StringName) -> int:
	return int(COST.get(activity, 0))


## Days since the last new moon (0 … SYNODIC); full (SYNODIC/2) exactly on `moon_day`.
static func moon_age(day: int, moon_day: int) -> float:
	return fposmod(SYNODIC * 0.5 - float(moon_day - day), SYNODIC)


## 0 = new moon … 1 = full; full exactly on `moon_day`.
static func moon_illumination(day: int, moon_day: int) -> float:
	return (1.0 - cos(TAU * moon_age(day, moon_day) / SYNODIC)) * 0.5


## Growing (new → full) or shrinking (full → new): from the SAME age as the illumination
## (M07 review #9: it used "before the deadline" and drew a waning moon as waxing).
static func moon_waxing(day: int, moon_day: int) -> bool:
	return moon_age(day, moon_day) < SYNODIC * 0.5


## True once the night of the full moon has passed without the chapter's task done.
static func deadline_missed(day: int, moon_day: int, done: bool) -> bool:
	return not done and day > moon_day
