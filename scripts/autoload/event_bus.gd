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
@warning_ignore("unused_signal")
signal before_save ## scenes write runtime state (e.g. player position) into GameState now
@warning_ignore("unused_signal")
signal state_loaded ## GameState.data was replaced by a loaded save; scenes re-apply it
@warning_ignore("unused_signal")
signal town_changed(plot_id: StringName) ## M10: a plot's plan, crate, build or building changed
@warning_ignore("unused_signal")
signal bond_changed(person: StringName, points: int, tier: int) ## M13: a bond went up (majlis-bonds.md R5.6)
