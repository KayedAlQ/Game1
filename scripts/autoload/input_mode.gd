extends Node
## Which control scheme is active (M03 review #7: per-mode action scoping).
## EXPLORE: move/run/interact/cam_* (Humaid, camera). BATTLE and MENU: ui_* actions only.
##
## Owner tokens (M05 review #7): push(mode) returns a token; the owner releases EXACTLY that
## entry with release(token), wherever it sits in the stack. Out-of-order teardown (a battle freed
## under an open menu) can no longer strand a mode. Releasing twice is harmless.

signal changed(mode: StringName)

const EXPLORE: StringName = &"explore"
const BATTLE: StringName = &"battle"
const MENU: StringName = &"menu"

var _stack: Array[Dictionary] = [] ## [{token, mode}], top = last
var _next_token: int = 1


func current() -> StringName:
	return _stack[-1]["mode"] if not _stack.is_empty() else EXPLORE


func is_explore() -> bool:
	return current() == EXPLORE


func push(mode: StringName) -> int:
	var token: int = _next_token
	_next_token += 1
	_stack.append({"token": token, "mode": mode})
	changed.emit(current())
	return token


## Removes the entry for `token` (no-op if already released).
func release(token: int) -> void:
	for i in range(_stack.size() - 1, -1, -1):
		if _stack[i]["token"] == token:
			_stack.remove_at(i)
			changed.emit(current())
			return


func reset() -> void:
	_stack.clear()
	changed.emit(EXPLORE)
