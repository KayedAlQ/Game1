class_name ChapterDef
extends Resource
## A chapter on the calendar (M07): its days, its full-moon deadline (dungeon) and its
## Withering surge days (town, M11+). Days are absolute calendar days (day 1 = 1 September).

@export var id: StringName
@export var display_name: String
@export var start_day: int = 1
@export var moon_day: int = 30 ## the full moon: the deadline is the end of this night
@export var surge_days: PackedInt32Array = []
@export var free_days: int = 18 ## playable days budget (quiet days are skipped with a montage)
