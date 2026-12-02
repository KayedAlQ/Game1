class_name PauseLock
extends RefCounted
## Shared ownership of SceneTree.paused (M06 review #3). Each modal (pause menu, safe-spot menu,
## later dialogue) acquires a token; the tree stays paused until EVERY owner has released.
## Releasing twice or an unknown token is harmless.

static var _owners: Dictionary = {}
static var _next: int = 0


static func acquire(tree: SceneTree) -> int:
	_next += 1
	_owners[_next] = true
	tree.paused = true
	return _next


static func release(tree: SceneTree, token: int) -> void:
	_owners.erase(token)
	if tree:
		tree.paused = not _owners.is_empty()


static func held() -> bool:
	return not _owners.is_empty()


## Tests only: forget every owner and unpause.
static func reset(tree: SceneTree) -> void:
	_owners.clear()
	if tree:
		tree.paused = false
