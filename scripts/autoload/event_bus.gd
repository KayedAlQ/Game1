extends Node
## Global signals. Systems talk through GameState (data) and EventBus (events),
## never by reaching into each other's nodes. See docs/MASTER_PLAN.md §4.

@warning_ignore("unused_signal")
signal day_advanced(day: int)
@warning_ignore("unused_signal")
signal slot_changed(slot: StringName)
@warning_ignore("unused_signal")
signal battle_finished(result: Dictionary)
@warning_ignore("unused_signal")
signal surge_hit(district_id: StringName)
@warning_ignore("unused_signal")
signal flag_set(flag: StringName, value: Variant)
