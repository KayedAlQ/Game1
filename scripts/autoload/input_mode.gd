extends Node
## Which control scheme is active (M03 review #7: per-mode action scoping).
## EXPLORE: move/run/interact/cam_* (Humaid, camera). BATTLE and MENU: ui_* actions only.
## Modes stack: a pause menu over a battle pops back to BATTLE.

signal changed(mode: StringName)

const EXPLORE: StringName = &"explore"
const BATTLE: StringName = &"battle"
const MENU: StringName = &"menu"

var _stack: Array[StringName] = [EXPLORE]


func current() -> StringName:
	return _stack[-1]


func is_explore() -> bool:
	return current() == EXPLORE


func push(mode: StringName) -> void:
	_stack.append(mode)
	changed.emit(mode)


## Pops `mode` only if it is on top (guards against unbalanced push/pop).
func pop(mode: StringName) -> void:
	if _stack.size() <= 1 or _stack[-1] != mode:
		push_warning("InputMode.pop(%s): not on top (%s); ignored" % [mode, _stack])
		return
	_stack.pop_back()
	changed.emit(current())


func reset() -> void:
	_stack = [EXPLORE]
	changed.emit(EXPLORE)
